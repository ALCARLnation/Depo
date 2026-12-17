import { createWriteQueue } from "./write_queue"
import Workbench from "./Workbench"
import { loadWorkspace, grouped, sortedRows, move } from "./layout"
import React, { useCallback, useEffect, useMemo, useRef, useState } from "react"
import DataEditor, { GridCellKind, CompactSelection } from "@glideapps/glide-data-grid"
import {
  activityIdFromSelection,
  buildVisibleRows,
  fillDownPatches,
  findFocusRowIndex,
  focusParamsFromSearch,
  hotkeyMapsDuplicate,
  lineageColor,
  parentsWithChildren,
  pastePatches,
  productionHighlightTheme,
  toggleCollapsed,
} from "./grid_ops"

const COLUMN_ORDER = [
  "label",
  "qty",
  "unit",
  "sold_unit_price",
  "balanced_unit_price",
  "production_rate",
  "duration_hours",
  "base_rate",
  "ownership_rate",
  "operating_rate",
  "standby_rate",
  "use_standby",
  "utilization_factor",
  "waste_pct",
  "extended_cost",
  "direct_cost",
  "spread_allocation",
  "lineage",
  "calc_mode",
  "rationale_note",
  "rationale_tags",
]

function indentLabel(row, hasChildren, collapsed) {
  const pad = "  ".repeat(row.depth || 0)
  if (hasChildren) {
    return `${pad}${collapsed ? "▸ " : "▾ "}${row.label}`
  }
  return `${pad}${row.label}`
}

export default function BidGridApp({
  initialPayload,
  authorUrl,
  gridUrl,
  insertUrl,
  duplicateUrl,
  csrfToken,
  frozen,
  assemblySelect,
  itemSelect,
  statusEl,
  summaryBarEl,
  onStatus,
}) {
  const [writes] = useState(() => createWriteQueue(initialPayload.grid_version))
  useEffect(() => {
    const guard = (event) => {
      if (!writes.busy()) return
      event.preventDefault()
      if (event.type === "beforeunload") event.returnValue = true
      else onStatus("Saving… Wait before leaving this estimate.")
    }
    window.addEventListener("beforeunload", guard)
    document.addEventListener("turbo:before-visit", guard)
    return () => {
      window.removeEventListener("beforeunload", guard)
      document.removeEventListener("turbo:before-visit", guard)
    }
  }, [writes, onStatus])
  const [payload, setPayload] = useState(initialPayload)
  const [collapsed, setCollapsed] = useState([])
  const [selection, setSelection] = useState({
    columns: CompactSelection.empty(),
    rows: CompactSelection.empty(),
  })
  const editorRef = useRef(null)
  const focusApplied = useRef(false)

  const rows = payload?.rows || []
  const storageKey = "le:studio:1:" + document.body.dataset.profile
  const [workspace, setWorkspace] = useState(() => loadWorkspace(storageKey))
  const layout = workspace.current
  const update = (changes) =>
    setWorkspace((prev) => ({ ...prev, current: { ...prev.current, ...changes } }))
  useEffect(() => {
    try {
      localStorage.setItem(storageKey, JSON.stringify({ ...workspace, version: 1 }))
    } catch {
      onStatus("Layout storage unavailable")
    }
  }, [workspace])
  const positionKey = storageKey + ":revision:" + payload.revision_id
  const position = useMemo(() => {
    if (focusParamsFromSearch(location.search)) return {}
    try {
      return JSON.parse(sessionStorage.getItem(positionKey)) || {}
    } catch {
      return {}
    }
  }, [positionKey])
  const [tab, setTab] = useState(layout.tabs.includes(position.tab) ? position.tab : "Estimate detail")
  const [filter, setFilter] = useState("")
  const [sort, setSort] = useState(null)
  const visible = useMemo(() => {
    const ordered = sortedRows(rows, sort)
    const scope =
      tab === "Estimate detail"
        ? filter
          ? ordered
          : buildVisibleRows(ordered, collapsed)
        : ordered.filter((r) => r.kind === (tab === "Resources" ? "activity_resource" : "bid_item"))
    return filter ? scope.filter((r) => r.label.toLowerCase().includes(filter.toLowerCase())) : scope
  }, [rows, collapsed, tab, filter, sort])
  const clear = () => setSelection({ columns: CompactSelection.empty(), rows: CompactSelection.empty() })
  const select = (idx) => {
    setSelection({
      columns: CompactSelection.empty(),
      rows: CompactSelection.empty(),
      current: { cell: [0, idx], range: { x: 0, y: idx, width: 1, height: 1 }, rangeStack: [] },
    })
    requestAnimationFrame(() => editorRef.current?.scrollTo(0, idx))
  }
  const parentSet = useMemo(() => parentsWithChildren(rows), [rows])
  const readOnly = frozen || payload?.frozen

  useEffect(() => {
    const selected = visible[selection.current?.cell[1] ?? selection.rows.first() ?? 0]
    const label = selected ? selected.id.replaceAll("_", " ") : "No matching rows"
    if (summaryBarEl)
      summaryBarEl.textContent = [
        readOnly ? "Read only" : "Blue cells editable",
        label,
        filter && "Filtered",
        visible.length + " rows",
        payload.summary?.unbalanced_adjustments &&
          "Unbalanced $" + grouped(payload.summary.unbalanced_adjustments),
      ]
        .filter(Boolean)
        .join("    ·    ")
    try {
      sessionStorage.setItem(positionKey, JSON.stringify({ tab, id: selected?.id }))
    } catch {
      /* Session restoration is optional */
    }
  }, [visible, selection, tab, filter, readOnly, summaryBarEl, positionKey, payload])

  useEffect(() => {
    const index = visible.findIndex((r) => r.id === position.id)
    if (index >= 0) select(index)
  }, [position])

  // Assist deep-link: ?focus_activity_id= / ?focus_bid_item_id= selects + scrolls that row once.
  useEffect(() => {
    if (focusApplied.current || typeof window === "undefined") return
    const focus = focusParamsFromSearch(window.location.search)
    if (!focus) return
    const idx = findFocusRowIndex(visible, focus)
    if (idx < 0) return
    focusApplied.current = true
    setSelection({
      columns: CompactSelection.empty(),
      rows: CompactSelection.fromSingleSelection(idx),
      current: {
        cell: [0, idx],
        range: { x: 0, y: idx, width: 1, height: 1 },
        rangeStack: [],
      },
    })
    const scroll = () => editorRef.current?.scrollTo?.(0, idx)
    requestAnimationFrame(scroll)
    onStatus?.(
      focus.activityId
        ? `Focused activity #${focus.activityId} from Assist`
        : `Focused bid item #${focus.bidItemId} from Assist`,
    )
  }, [visible, onStatus])

  useEffect(() => {
    if (!assemblySelect) return
    const current = assemblySelect.value
    assemblySelect.innerHTML = '<option value="">Select…</option>'
    for (const asm of payload?.assemblies || []) {
      const opt = document.createElement("option")
      opt.value = String(asm.id)
      opt.textContent = `${asm.code} — ${asm.description}`
      assemblySelect.appendChild(opt)
    }
    assemblySelect.value = current
  }, [payload, assemblySelect])

  useEffect(() => {
    if (!itemSelect) return
    const current = itemSelect.value
    itemSelect.innerHTML = '<option value="">Select…</option>'
    for (const row of rows.filter((r) => r.kind === "bid_item")) {
      const opt = document.createElement("option")
      opt.value = String(row.record_id)
      opt.textContent = row.label
      itemSelect.appendChild(opt)
    }
    itemSelect.value = current
  }, [rows, itemSelect])

  const [screenWidth, setScreenWidth] = useState(window.innerWidth)
  useEffect(() => {
    const resize = () => setScreenWidth(window.innerWidth)
    window.addEventListener("resize", resize)
    return () => window.removeEventListener("resize", resize)
  }, [])

  const orderedIds = useMemo(() => {
    const ids = payload.columns.map((c) => c.id)
    return [...new Set(["label", ...layout.order.filter((id) => ids.includes(id)), ...ids])]
  }, [payload, layout.order])
  const columns = useMemo(
    () =>
      orderedIds
        .filter((id) => id === "label" || !layout.hidden.includes(id))
        .map((id) => {
          const c = payload.columns.find((column) => column.id === id)
          return {
            ...c,
            width:
              id === "label"
                ? Math.min(layout.widths[id] || 286, Math.round(screenWidth * 0.42))
                : layout.widths[id] || c.width,
            title: c.title + (sort?.key === id ? (sort.direction === 1 ? " ↑" : " ↓") : ""),
          }
        }),
    [orderedIds, layout, payload, sort, screenWidth],
  )

  const highlights = payload?.conditional_highlights || []

  const getCellContent = useCallback(
    ([col, rowIdx]) => {
      const row = visible[rowIdx]
      const colId = columns[col]?.id
      if (!row || !colId) {
        return { kind: GridCellKind.Text, data: "", displayData: "", allowOverlay: false }
      }

      if (colId === "label") {
        const hasChildren = parentSet.has(row.id)
        const isCollapsed = collapsed.includes(row.id)
        return {
          kind: GridCellKind.Text,
          data: row.label,
          displayData: indentLabel(row, hasChildren, isCollapsed),
          allowOverlay: false,
          readonly: true,
        }
      }

      if (colId === "lineage") {
        const text = row.lineage || ""
        return {
          kind: GridCellKind.Text,
          data: text,
          displayData: text,
          allowOverlay: false,
          readonly: true,
          themeOverride: text ? { textDark: lineageColor(text) } : undefined,
        }
      }

      const editable = !readOnly && Array.isArray(row.editable) && row.editable.includes(colId)
      const highlight = productionHighlightTheme(highlights, row, colId)

      if (colId === "use_standby") {
        if (row.use_standby == null) {
          return {
            kind: GridCellKind.Text,
            data: "",
            displayData: "",
            allowOverlay: false,
            readonly: true,
          }
        }
        return {
          kind: GridCellKind.Boolean,
          data: Boolean(row.use_standby),
          allowOverlay: false,
          readonly: !editable,
        }
      }

      const raw = row[colId]
      const display = raw == null ? "" : Array.isArray(raw) ? raw.join(", ") : String(raw)

      return {
        kind: GridCellKind.Text,
        data: display,
        displayData: ["unit", "rationale_note", "rationale_tags", "calc_mode"].includes(colId)
          ? display
          : grouped(display),
        contentAlign: /^-?\d/.test(display) ? "right" : "left",
        allowOverlay: editable,
        readonly: !editable,
        themeOverride: highlight || (editable ? { textDark: "#b6dafe", bgCell: "#202d3b" } : undefined),
      }
    },
    [visible, columns, parentSet, collapsed, readOnly, highlights],
  )

  const collectRationalePrompts = useCallback(
    async (prompts) => {
      if (!Array.isArray(prompts) || !prompts.length || readOnly) return
      const followUps = []
      for (const prompt of prompts) {
        const note = window.prompt(prompt.message || "Optional rationale for this rate override?", "")
        if (note == null) continue
        const trimmed = String(note).trim()
        if (trimmed) {
          const field =
            prompt.kind === "bid_summary" ? prompt.field || "unbalance_rationale" : "rationale_note"
          followUps.push({
            kind: prompt.kind,
            id: prompt.id,
            field,
            value: trimmed,
          })
        }
        if (prompt.capture_tags && prompt.kind !== "bid_summary") {
          const suggested = Array.isArray(prompt.suggested_tags)
            ? prompt.suggested_tags.join(", ")
            : "wet_soil, tight_access, night_work, union_rule"
          const tags = window.prompt(`Optional tags (comma-separated). Examples: ${suggested}`, "")
          if (tags != null && String(tags).trim()) {
            followUps.push({
              kind: prompt.kind,
              id: prompt.id,
              field: "rationale_tags",
              value: String(tags).trim(),
            })
          }
        }
      }
      if (!followUps.length) {
        onStatus?.("Saved · recalculated (rationale skipped)")
        return
      }
      onStatus?.("Saving rationale…")
      const { ok, json } = await writes.send(gridUrl, {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": csrfToken,
        },
        body: JSON.stringify({ patches: followUps }),
      })
      if (!ok) {
        onStatus?.(json.error || "Rationale save failed")
        return
      }
      setPayload(json)
      onStatus?.("Saved · rationale captured")
    },
    [gridUrl, csrfToken, readOnly, onStatus],
  )

  const sendPatches = useCallback(
    async (patches) => {
      if (!patches.length || readOnly) return
      onStatus?.("Saving…")
      const { ok, json } = await writes.send(gridUrl, {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": csrfToken,
        },
        body: JSON.stringify({ patches }),
      })
      if (!ok) {
        onStatus?.(json.error || "Save failed")
        return
      }
      setPayload(json)
      onStatus?.("Saved · recalculated")
      await collectRationalePrompts(json.rationale_prompts)
    },
    [gridUrl, csrfToken, readOnly, onStatus, collectRationalePrompts],
  )

  const persistPatches = useCallback(
    (patches) =>
      sendPatches(patches).catch(() => onStatus("Save could not be confirmed. Reload to verify.")),
    [sendPatches, onStatus],
  )

  const onCellEdited = useCallback(
    (cell, newValue) => {
      const [col, rowIdx] = cell
      const row = visible[rowIdx]
      const colId = columns[col]?.id
      if (!row || !colId || readOnly) return
      if (!row.editable?.includes(colId)) return

      let value
      if (colId === "use_standby") {
        value = newValue.data ? "true" : "false"
      } else {
        value = newValue.data == null ? "" : String(newValue.data)
      }
      persistPatches([{ kind: row.kind, id: row.record_id, field: colId, value }])
    },
    [visible, columns, readOnly, persistPatches],
  )

  const onCellClicked = useCallback(
    (cell) => {
      const [col, rowIdx] = cell
      if (tab !== "Estimate detail" || filter || col !== 0) return
      const row = visible[rowIdx]
      if (!row || !parentSet.has(row.id)) return
      setCollapsed((prev) => toggleCollapsed(prev, row.id))
    },
    [visible, parentSet, tab, filter],
  )

  const onPaste = useCallback(
    (target, values) => {
      if (readOnly) return false
      const [col, rowIdx] = target
      const colIds = COLUMN_ORDER.slice(col, col + (values[0]?.length || 0))
      const mappedCols = colIds.map((_, i) => columns[col + i]?.id).filter(Boolean)
      const patches = pastePatches(visible, rowIdx, mappedCols, values)
      persistPatches(patches)
      return false
    },
    [visible, columns, readOnly, persistPatches],
  )

  const onFillPattern = useCallback(
    (event) => {
      if (readOnly) return
      const { patternSource, fillDestination } = event
      if (!patternSource || !fillDestination) return

      const srcCol = patternSource.x
      const srcRow = patternSource.y
      const colId = columns[srcCol]?.id
      if (!colId) return

      const dest = fillDestination
      const targets = []
      for (let r = dest.y; r < dest.y + dest.height; r++) {
        if (r === srcRow) continue
        targets.push(r)
      }
      const patches = fillDownPatches(visible, colId, srcRow, targets)
      persistPatches(patches)
    },
    [visible, columns, readOnly, persistPatches],
  )

  const duplicateSelectedActivity = useCallback(async () => {
    if (readOnly) {
      onStatus?.("Frozen — cannot duplicate")
      return
    }
    if (!duplicateUrl) {
      onStatus?.("Duplicate unavailable")
      return
    }
    if (!hotkeyMapsDuplicate(payload?.hotkeys)) {
      onStatus?.("Map Ctrl+D to duplicate in Workspace to enable")
      return
    }
    const activityId = activityIdFromSelection(visible, selection)
    if (!activityId) {
      onStatus?.("Select an activity (or resource) row to duplicate")
      return
    }
    onStatus?.("Duplicating activity…")
    const { ok, json } = await writes.send(duplicateUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
        "X-CSRF-Token": csrfToken,
      },
      body: JSON.stringify({ activity_id: activityId }),
    })
    if (!ok) {
      onStatus?.(json.error || "Duplicate failed")
      return
    }
    setPayload(json)
    onStatus?.(`Duplicated activity #${activityId}`)
  }, [readOnly, duplicateUrl, payload?.hotkeys, visible, selection, csrfToken, onStatus])

  // Workspace hotkey: Ctrl/Cmd+D → duplicate when mapped
  useEffect(() => {
    const onKeyDown = (event) => {
      const chord = event.ctrlKey || event.metaKey
      if (!chord || String(event.key).toLowerCase() !== "d") return
      if (!hotkeyMapsDuplicate(payload?.hotkeys)) return
      if (document.querySelector("dialog[open]") || event.target.closest("input,textarea,select")) return
      event.preventDefault()
      duplicateSelectedActivity().catch(() => onStatus("Duplicate could not be confirmed"))
    }
    window.addEventListener("keydown", onKeyDown)
    return () => window.removeEventListener("keydown", onKeyDown)
  }, [payload?.hotkeys, duplicateSelectedActivity])

  // Expose duplicate + insert for Stimulus toolbar buttons
  useEffect(() => {
    window.__bidGridDuplicateActivity = () => {
      duplicateSelectedActivity().catch(() => onStatus("Duplicate could not be confirmed"))
    }
    return () => {
      delete window.__bidGridDuplicateActivity
    }
  }, [duplicateSelectedActivity])

  useEffect(() => {
    window.__bidGridInsertAssembly = async (assemblyId, bidItemId) => {
      if (readOnly) {
        onStatus?.("Frozen — cannot insert")
        return
      }
      onStatus?.("Inserting assembly…")
      const { ok, json } = await writes.send(insertUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": csrfToken,
        },
        body: JSON.stringify({ assembly_id: assemblyId, bid_item_id: bidItemId }),
      })
      if (!ok) {
        onStatus?.(json.error || "Insert failed")
        return
      }
      setPayload(json)
      document.getElementById("assembly")?.close()
      onStatus?.("Assembly inserted")
    }
    return () => {
      delete window.__bidGridInsertAssembly
    }
  }, [insertUrl, csrfToken, readOnly, onStatus])

  const [contextRow, setContextRow] = useState(null)
  const author = async (edit) => {
    if (readOnly) throw new Error("Read only")
    onStatus("Saving…")
    try {
      const { ok, json } = await writes.send(authorUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": csrfToken,
        },
        body: JSON.stringify({ edit }),
      })
      if (!ok) throw new Error(json.error || "Could not save edit")
      setPayload(json)
      if (edit.operation !== "pricing") {
        setTab("Estimate detail")
        setSort(null)
        setFilter("")
        setCollapsed([])
        const idx = json.rows.findIndex((r) => r.id === json.focus_id)
        if (idx < 0) clear()
        else select(idx)
      }
      onStatus("Saved · recalculated")
    } catch (error) {
      onStatus(error.message)
      throw error
    }
  }

  if (!payload) {
    return <div style={{ padding: 16 }}>Loading grid…</div>
  }

  return (
    <Workbench
      {...{
        workspace,
        setWorkspace,
        update,
        tab,
        setTab,
        filter,
        setFilter,
        clear,
        select,
        visible,
        rows,
        payload,
        readOnly,
        persistPatches,
        parentSet,
        setCollapsed,
        collapsed,
        selection,
        onStatus,
        duplicateSelectedActivity,
        author,
        contextRow,
        setContextRow,
      }}
    >
      <DataEditor
        theme={{
          bgCell: "#14181e",
          bgCellMedium: "#20262e",
          bgHeader: "#262c34",
          bgHeaderHovered: "#333b46",
          bgHeaderHasFocus: "#373e48",
          textDark: "#e2e7ec",
          textMedium: "#b9c3ce",
          textLight: "#98a4b3",
          textHeader: "#ccd3dc",
          borderColor: "#30363e",
          accentColor: "#ff8000",
          accentLight: "rgba(255,128,0,.12)",
          accentFg: "#101215",
          fontFamily: "Arial, sans-serif",
          baseFontStyle: "13px",
          headerFontStyle: "600 12px",
        }}
        rowHeight={layout.comfortable ? 39 : 31}
        headerHeight={34}
        getRowThemeOverride={(i) =>
          visible[i]?.depth === 0
            ? { bgCell: "#282f38", baseFontStyle: "600 13px" }
            : visible[i]?.depth === 1
              ? { bgCell: "#1d232b" }
              : undefined
        }
        onColumnResize={(c, width) => update({ widths: { ...layout.widths, [c.id]: width } })}
        minColumnWidth={60}
        maxColumnWidth={700}
        onColumnMoved={(from, to) => {
          if (!from || !to) return
          clear()
          update({
            order: move(
              orderedIds,
              orderedIds.indexOf(columns[from].id),
              orderedIds.indexOf(columns[to].id),
            ),
          })
        }}
        onHeaderClicked={(i) => {
          if (!columns[i]) return
          clear()
          const key = columns[i].id
          setSort(
            sort?.key !== key
              ? { key, direction: 1 }
              : sort.direction === 1
                ? { key, direction: -1 }
                : null,
          )
        }}
        ref={editorRef}
        getCellContent={getCellContent}
        columns={columns}
        rows={visible.length}
        onCellEdited={onCellEdited}
        onCellClicked={onCellClicked}
        onCellContextMenu={([, idx], event) => {
          if (readOnly || !visible[idx]) return
          event.preventDefault()
          select(idx)
          setContextRow(visible[idx].id)
        }}
        onPaste={onPaste}
        onFillPattern={onFillPattern}
        rowMarkers="number"
        getCellsForSelection={true}
        smoothScrollX
        smoothScrollY
        width="100%"
        height="100%"
        freezeColumns={1}
        gridSelection={selection}
        onGridSelectionChange={setSelection}
        keybindings={{ search: true }}
      />
    </Workbench>
  )
}
