// Pure grid helpers — no money math; values remain strings.
// Used by the BidGrid Stimulus island and node:test unit specs.

export function buildVisibleRows(rows, collapsedIds) {
  const collapsed = new Set(collapsedIds || [])
  const hidden = new Set()

  for (const row of rows) {
    if (row.parent_id && hidden.has(row.parent_id)) {
      hidden.add(row.id)
      continue
    }
    if (row.parent_id && collapsed.has(row.parent_id)) {
      hidden.add(row.id)
    }
  }

  return rows.filter((row) => !hidden.has(row.id))
}

export function toggleCollapsed(collapsedIds, rowId) {
  const set = new Set(collapsedIds || [])
  if (set.has(rowId)) set.delete(rowId)
  else set.add(rowId)
  return Array.from(set)
}

export function parentsWithChildren(rows) {
  const parents = new Set()
  for (const row of rows) {
    if (row.parent_id) parents.add(row.parent_id)
  }
  return parents
}

/** Fill-down: copy source cell string into a contiguous column range (exclusive of source). */
export function fillDownPatches(visibleRows, columnId, sourceRowIndex, targetRowIndexes) {
  const source = visibleRows[sourceRowIndex]
  if (!source) return []

  const value = source[columnId]
  const patches = []

  for (const idx of targetRowIndexes) {
    const row = visibleRows[idx]
    if (!row) continue
    if (!Array.isArray(row.editable) || !row.editable.includes(columnId)) continue
    patches.push({
      kind: row.kind,
      id: row.record_id,
      field: columnId,
      value: value == null ? "" : String(value)
    })
  }
  return patches
}

/** Paste a rectangular string matrix starting at (rowIndex, colIds[0]). */
export function pastePatches(visibleRows, startRowIndex, columnIds, matrix) {
  const patches = []
  for (let r = 0; r < matrix.length; r++) {
    const row = visibleRows[startRowIndex + r]
    if (!row) break
    const cells = matrix[r]
    for (let c = 0; c < columnIds.length && c < cells.length; c++) {
      const field = columnIds[c]
      if (field === "label" || field === "lineage" || field === "extended_cost" || field === "direct_cost") continue
      if (!Array.isArray(row.editable) || !row.editable.includes(field)) continue
      patches.push({
        kind: row.kind,
        id: row.record_id,
        field,
        value: String(cells[c] ?? "")
      })
    }
  }
  return patches
}

export function lineageColor(lineage) {
  switch (lineage) {
    case "pinned_kit":
      return "#047857"
    case "bid_override":
      return "#0369a1"
    case "activity_override":
      return "#6d28d9"
    case "system_default":
      return "#64748b"
    default:
      return "#334155"
  }
}

/** True when activity production_rate is more than threshold% off kit_production_rate. */
export function productionOffKit(row, thresholdPct) {
  if (!row || row.kind !== "activity") return false
  const rate = Number(row.production_rate)
  const kit = Number(row.kit_production_rate)
  const threshold = Number(thresholdPct)
  if (!Number.isFinite(rate) || !Number.isFinite(kit) || kit === 0) return false
  if (!Number.isFinite(threshold)) return false
  return Math.abs(rate - kit) / Math.abs(kit) > threshold / 100
}

export function productionHighlightTheme(highlights, row, colId) {
  if (colId !== "production_rate" || !Array.isArray(highlights)) return undefined
  const rule = highlights.find(
    (h) => h && h.field === "production_rate" && h.op === "pct_off_kit"
  )
  if (!rule || !productionOffKit(row, rule.threshold)) return undefined
  return { bgCell: "#FEF3C7", textDark: "#92400E" }
}

export function formatSummaryBar(summary) {
  if (!summary) return "No summary yet"
  const parts = [
    `Direct ${summary.direct_cost}`,
    `Indirect ${summary.indirect_cost}`,
    `Markup ${summary.markup_total}`,
    `Bond ${summary.bond_cost}`
  ]
  if (summary.unbalanced_adjustments != null && summary.unbalanced_adjustments !== "") {
    parts.push(`Unbal ${summary.unbalanced_adjustments}`)
  }
  parts.push(`Total ${summary.total_bid_price}`)
  return parts.join(" · ")
}

/** Index in visible rows for Assist deep-links (activity preferred over bid item). */
export function findFocusRowIndex(visibleRows, { activityId, bidItemId } = {}) {
  if (!Array.isArray(visibleRows) || !visibleRows.length) return -1
  const activityKey = activityId == null || activityId === "" ? null : String(activityId)
  const itemKey = bidItemId == null || bidItemId === "" ? null : String(bidItemId)

  if (activityKey) {
    const idx = visibleRows.findIndex(
      (row) => row.kind === "activity" && String(row.record_id) === activityKey
    )
    if (idx >= 0) return idx
  }

  if (itemKey) {
    return visibleRows.findIndex(
      (row) => row.kind === "bid_item" && String(row.record_id) === itemKey
    )
  }

  return -1
}

/** Read focus_* query params from a location search string. */
export function focusParamsFromSearch(search) {
  const params = new URLSearchParams(search || "")
  const activityId = params.get("focus_activity_id")
  const bidItemId = params.get("focus_bid_item_id")
  if (!activityId && !bidItemId) return null
  return { activityId, bidItemId }
}

/** Activity id for hotkey duplicate from the primary selected visible row. */
export function activityIdFromSelection(visibleRows, selection) {
  if (!Array.isArray(visibleRows) || !selection) return null
  let rowIdx = -1
  if (selection.current && Number.isFinite(selection.current.cell?.[1])) {
    rowIdx = selection.current.cell[1]
  } else if (selection.rows && typeof selection.rows.first === "function") {
    rowIdx = selection.rows.first()
  }
  if (rowIdx == null || rowIdx < 0) return null
  const row = visibleRows[rowIdx]
  if (!row) return null
  if (row.kind === "activity") return row.record_id
  if (row.kind === "activity_resource" && typeof row.parent_id === "string") {
    const m = row.parent_id.match(/^activity:(\d+)$/)
    return m ? Number(m[1]) : null
  }
  return null
}

/** True when workspace hotkeys map ctrl+d (or cmd+d) to duplicate. */
export function hotkeyMapsDuplicate(hotkeys) {
  if (!hotkeys || typeof hotkeys !== "object") return false
  const action = hotkeys["ctrl+d"] || hotkeys["cmd+d"] || hotkeys["meta+d"]
  return String(action || "").toLowerCase() === "duplicate"
}
