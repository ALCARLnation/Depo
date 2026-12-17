import Author from "./Author"
import React, { useState, useEffect, useRef } from "react"
import { defaults, move, grouped } from "./layout"
import { activityIdFromSelection, hotkeyMapsDuplicate } from "./grid_ops"

const icons = {
  Edit: "M12 4v16M4 12h16",
  Pricing: "M3 4h18v16H3zM3 9h18M9 9v11M15 9v11",
  Assembly: "M12 2 2 7l10 5 10-5zM2 12l10 5 10-5M2 17l10 5 10-5",
  Duplicate: "M9 9h12v12H9zM5 15H3V3h12v2",
  Collapse: "M6 3l6 6 6-6M6 21l6-6 6 6",
  Expand: "M6 9l6-6 6 6M6 15l6 6 6-6",
  Columns: "M3 4h18v16H3zM9 4v16M15 4v16",
  Focus: "M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6",
  Layout: "M2 4h20v16H2zM8 4v16M16 4v16",
  Commands: "M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0M15 15l6 6",
  Close: "M6 6l12 12M6 18L18 6",
  bid_item: "M2 6h8l2 3h10v11H2z",
  activity: "M4 4h16v16H4zM8 9h8M8 14h5",
  activity_resource: "M3 7l9-5 9 5v10l-9 5-9-5zM3 7l9 5 9-5M12 12v10",
  More: "M4 12h1m6 0h1m6 0h1",
}
function Icon({ name }) {
  return (
    <svg
      width="16"
      height="16"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.7"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d={icons[name]} />
    </svg>
  )
}

function Panel({ name, side, layout, update, children, hide }) {
  const width = name === "explorer" ? "left" : "right"
  const resize = (n) => update({ [width]: Math.min(440, Math.max(190, n)) })
  const sign = side === "west" ? 1 : -1
  return (
    <aside className={side} style={{ width: layout[width] }}>
      <div className="panelTitle">
        {name}
        <button title={"Hide " + name} onClick={hide || (() => update({ [name]: false }))}>
          <Icon name="Close" />
        </button>
      </div>
      <div className="panelBody">{children}</div>
      <div
        className="handle"
        role="separator"
        aria-label={"Resize " + name}
        aria-orientation="vertical"
        aria-valuemin={190}
        aria-valuemax={440}
        aria-valuenow={layout[width]}
        tabIndex={0}
        onKeyDown={(e) => {
          if (["ArrowLeft", "ArrowRight"].includes(e.key))
            resize(layout[width] + sign * (e.key === "ArrowLeft" ? -10 : 10))
        }}
        onPointerDown={(e) => e.target.setPointerCapture(e.pointerId)}
        onPointerMove={(e) => {
          if (e.target.hasPointerCapture(e.pointerId)) {
            const rect = e.target.parentElement.getBoundingClientRect()
            resize(Math.round(sign === 1 ? e.clientX - rect.left : rect.right - e.clientX))
          }
        }}
      />
    </aside>
  )
}

function Inspector({ row, payload, readOnly, persistPatches }) {
  if (!row) return <p>Select a row to inspect its properties.</p>
  const fields = [
    { id: "owner_item_no", title: "Item number" },
    { id: "item_type", title: "Cost type" },
    { id: "description", title: "Description" },
    { id: "lump_amount", title: "Lump sum $" },
    ...payload.columns.slice(1),
  ]
  return (
    <>
      <div className="object">
        <small>
          <Icon name={row.kind} />
          {row.kind.replaceAll("_", " ")} · {row.record_id}
        </small>
        <strong>{row.label}</strong>
      </div>
      <h3>Properties</h3>
      <form
        key={row.id}
        onSubmit={(e) => {
          e.preventDefault()
          const patches = []
          for (const [field, value] of new FormData(e.currentTarget)) {
            if (value !== String(row[field] ?? ""))
              patches.push({ kind: row.kind, id: row.record_id, field, value })
          }
          if (patches.length) persistPatches(patches)
        }}
      >
        {fields.map(({ id, title }) => {
          const edit = !readOnly && row.editable.includes(id)
          const value = String(row[id] ?? "")
          if (
            row.kind === "activity_resource" &&
            row.calc_mode !== "equipment" &&
            ["ownership_rate", "operating_rate", "standby_rate", "use_standby"].includes(id)
          )
            return null
          if (id === "calc_mode" && row.kind === "bid_item") return null
          if (!value && !edit) return null
          return (
            <label key={id}>
              {title}
              {edit ? (
                id === "item_type" || id === "calc_mode" ? (
                  <select name={id} key={value} defaultValue={value}>
                    {(id === "item_type"
                      ? ["direct", "indirect", "alternate"]
                      : ["production", "fixed_hours", "direct_qty"]
                    ).map((option) => (
                      <option key={option}>{option}</option>
                    ))}
                  </select>
                ) : id === "use_standby" ? (
                  <select name={id} key={value} defaultValue={value}>
                    <option>true</option>
                    <option>false</option>
                  </select>
                ) : (
                  <input title={value} name={id} defaultValue={value} key={value} />
                )
              ) : (
                <b>{grouped(value)}</b>
              )}
            </label>
          )
        })}
        {!readOnly && <button className="primary">Apply changes</button>}
      </form>
    </>
  )
}

export default function Workbench({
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
  children,
}) {
  const l = workspace.current
  const [compact, setCompact] = useState(window.innerWidth <= 900)
  const [drawer, setDrawer] = useState("")
  useEffect(() => {
    const resize = () => setCompact(window.innerWidth <= 900)
    window.addEventListener("resize", resize)
    return () => window.removeEventListener("resize", resize)
  }, [])
  const [focus, setFocus] = useState(false)
  const [clipboard, setClipboard] = useState(null)
  const [menu, setMenu] = useState("")
  const [query, search] = useState("")
  const [start, setStart] = useState(0)
  const dialog = useRef()
  const tree = useRef()
  const drag = useRef()
  const current = selection.current?.cell[1] ?? selection.rows.first() ?? 0
  const row = visible[current]
  useEffect(() => {
    if (contextRow && !readOnly) {
      setMenu("Edit")
      setContextRow(null)
    }
  }, [contextRow, readOnly])
  useEffect(() => {
    function insert(event) {
      if (
        readOnly ||
        event.target.closest("input,textarea,select") ||
        document.querySelector("dialog[open]")
      )
        return
      if (
        event.key === "Insert" ||
        (event.shiftKey && event.key === "F10") ||
        (event.altKey && event.key.toLowerCase() === "i")
      ) {
        event.preventDefault()
        setMenu("Edit")
      }
    }
    window.addEventListener("keydown", insert)
    return () => window.removeEventListener("keydown", insert)
  }, [readOnly])
  useEffect(() => {
    if (menu) {
      dialog.current.showModal()
      dialog.current.querySelector("input[type=search]")?.focus()
    } else dialog.current.close()
    search("")
  }, [menu])
  useEffect(() => {
    const key = (e) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
        e.preventDefault()
        setMenu("Commands")
      }
      if (e.key === "Escape" && !document.querySelector("dialog[open]")) setFocus(false)
    }
    window.addEventListener("keydown", key)
    return () => window.removeEventListener("keydown", key)
  }, [])
  useEffect(() => {
    const el = tree.current
    if (el && (current * 30 < el.scrollTop || current * 30 + 30 > el.scrollTop + el.clientHeight))
      el.scrollTop = current * 30
  }, [current, visible, focus, l.explorer])
  const locations = useRef({})
  const switchTab = (name) => {
    locations.current[tab] = row?.id
    clear()
    setTab(name)
  }
  useEffect(() => {
    const index = visible.findIndex((r) => r.id === locations.current[tab])
    if (index >= 0) select(index)
  }, [tab])
  const resetView = () => {
    clear()
    setFilter("")
    setTab(defaults.tabs[0])
  }
  const actions = {
    Edit: () => setMenu("Edit"),
    Pricing: () => setMenu("Pricing"),
    Assembly: () => document.querySelector("#assembly").showModal(),
    Duplicate: () =>
      duplicateSelectedActivity().catch(() => onStatus("Duplicate could not be confirmed")),
    Collapse: () => {
      resetView()
      setCollapsed([...parentSet])
    },
    Expand: () => {
      resetView()
      setCollapsed([])
    },
    Columns: () => setMenu("Columns"),
    Focus: () => setFocus(!focus),
    Layout: () => setMenu("Layout"),
    Commands: () => setMenu("Commands"),
    More: () => setMenu("More"),
  }
  const disabled = (name) =>
    ["Edit", "Pricing"].includes(name)
      ? readOnly
      : name === "Assembly"
        ? readOnly || !rows.length || !payload.assemblies.length
        : name === "Duplicate" &&
          (readOnly ||
            !hotkeyMapsDuplicate(payload.hotkeys) ||
            !activityIdFromSelection(visible, selection))
  function draggable(key, i) {
    return {
      draggable: true,
      onDragStart: () => (drag.current = { key, i }),
      onDragOver: (e) => e.preventDefault(),
      onDragEnd: () => (drag.current = null),
      onDrop: (e) => {
        e.preventDefault()
        if (drag.current?.key === key) update({ [key]: move(l[key], drag.current.i, i) })
      },
    }
  }
  function tool(name, i, full = false) {
    const title =
      {
        Edit: "Edit estimate · Insert or Alt+I",
        Assembly: "Insert assembly",
        Duplicate: "Duplicate activity · Ctrl+D when mapped",
        Commands: "Search commands · Ctrl+K",
        More: "More tools",
      }[name] || name
    return (
      <button
        key={name}
        {...(i != null ? draggable("tools", i) : {})}
        title={title}
        aria-label={title}
        disabled={disabled(name)}
        className={name === "Edit" ? "primary" : ""}
        onClick={() => {
          setMenu("")
          actions[name]()
        }}
      >
        <Icon name={name} />
        {(full || (l.labels && !l.vertical && name !== "More")) && (
          <span>{name === "Focus" && focus ? "Exit focus" : name}</span>
        )}
      </button>
    )
  }
  function toggle(key, id) {
    const list = l[key]
    clear()
    update({ [key]: list.includes(id) ? list.filter((v) => v !== id) : [...list, id] })
  }
  const apply = (current) => {
    clear()
    update(current)
    setFocus(false)
    setMenu("")
  }
  const matches = (text) => text.toLowerCase().includes(query.toLowerCase())
  const summary = payload.summary
  return (
    <div className={"bench" + (l.vertical ? " vertical" : "") + (focus ? " focused" : "")}>
      <div className="tools">
        {l.tools.map((name, i) => tool(name, i))}
        {!readOnly && !rows.length && !l.tools.includes("Edit") && tool("Edit")}
        {focus && !l.tools.includes("Focus") && tool("Focus")}
        {tool("More")}
        <div className="spacer" />
        {tool("Commands")}
        {tool("Layout")}
      </div>
      {!focus && (compact ? drawer === "explorer" : l.explorer) && (
        <Panel
          hide={compact ? () => setDrawer("") : null}
          name="explorer"
          side={l.swap ? "east" : "west"}
          layout={l}
          update={update}
        >
          <input
            type="search"
            aria-label="Filter rows"
            placeholder="Filter estimate…"
            value={filter}
            onChange={(e) => {
              clear()
              setFilter(e.target.value)
            }}
          />
          <div
            className="tree"
            ref={tree}
            onScroll={(e) => setStart(Math.max(0, Math.floor(e.target.scrollTop / 30) - 8))}
          >
            <div style={{ height: visible.length * 30, position: "relative" }}>
              {visible.slice(start, start + 100).map((r, j) => {
                const idx = start + j
                const branch = parentSet.has(r.id) && !filter && tab === defaults.tabs[0]
                return (
                  <div
                    className="node"
                    key={r.id}
                    style={{ top: idx * 30, paddingLeft: 8 + r.depth * 13 }}
                    aria-current={current === idx}
                  >
                    {branch ? (
                      <button
                        aria-expanded={!collapsed.includes(r.id)}
                        aria-label={"Toggle " + r.label}
                        onClick={() => {
                          clear()
                          setCollapsed(
                            collapsed.includes(r.id)
                              ? collapsed.filter((x) => x !== r.id)
                              : [...collapsed, r.id],
                          )
                        }}
                      >
                        {collapsed.includes(r.id) ? "▸" : "▾"}
                      </button>
                    ) : (
                      <i />
                    )}
                    <button
                      title={r.label}
                      onContextMenu={(e) => {
                        if (readOnly) return
                        e.preventDefault()
                        select(idx)
                        setMenu("Edit")
                      }}
                      onClick={() => {
                        select(idx)
                        setDrawer("")
                      }}
                    >
                      <Icon name={r.kind} />
                      <span>{r.label}</span>
                    </button>
                  </div>
                )
              })}
            </div>
          </div>
          <div className="count">
            {visible.length} / {rows.length} rows
          </div>
        </Panel>
      )}
      <section className="center">
        <div className="tabs">
          {l.tabs.map((name, i) => (
            <button
              key={name}
              {...draggable("tabs", i)}
              aria-pressed={name === tab}
              onClick={() => switchTab(name)}
            >
              {name}
            </button>
          ))}
        </div>
        <div className="sheet">{children}</div>
        {summary && (
          <div className="totals">
            {[
              ["Direct", "direct_cost"],
              ["Indirect", "indirect_cost"],
              ["Markup", "markup_total"],
              ...(summary.profit_total !== "0.00" ? [["Profit", "profit_total"]] : []),
              ...(summary.tax_cost !== "0.00" ? [["Tax", "tax_cost"]] : []),
              ["Bond", "bond_cost"],
              ["Total bid", "total_bid_price"],
            ].map(([title, key]) => (
              <div key={key}>
                <small>{title}</small>${grouped(summary[key])}
              </div>
            ))}
          </div>
        )}
      </section>
      {!focus && (compact ? drawer === "inspector" : l.inspector) && (
        <Panel
          hide={compact ? () => setDrawer("") : null}
          name="inspector"
          side={l.swap ? "west" : "east"}
          layout={l}
          update={update}
        >
          <Inspector {...{ row, payload, readOnly, persistPatches }} />
        </Panel>
      )}
      <dialog aria-label={menu} ref={dialog} onClose={() => setMenu("")}>
        <div className="panelTitle">
          {menu}
          <button aria-label="Close" title="Close" onClick={() => setMenu("")}>
            <Icon name="Close" />
          </button>
        </div>
        {["Edit", "Pricing"].includes(menu) && !readOnly && (
          <Author
            key={menu}
            row={row}
            rows={rows}
            payload={payload}
            submit={author}
            clipboard={clipboard}
            setClipboard={setClipboard}
            initial={menu === "Pricing" ? "pricing" : ""}
            close={() => setMenu("")}
          />
        )}
        {menu === "Layout" && (
          <>
            <div className="choices">
              <button onClick={() => apply(defaults)}>Factory defaults</button>
              <button
                onClick={() =>
                  apply({
                    ...defaults,
                    explorer: false,
                    order: [
                      "label",
                      "direct_cost",
                      "spread_allocation",
                      "extended_cost",
                      "sold_unit_price",
                      "balanced_unit_price",
                    ],
                  })
                }
              >
                Cost review
              </button>
            </div>
            {Object.entries({
              explorer: "Explorer",
              inspector: "Inspector",
              swap: "Swap panel sides",
              comfortable: "Comfortable rows",
              vertical: "Vertical toolbar",
              labels: "Horizontal tool labels",
            }).map(([key, text]) => (
              <label key={key}>
                <input type="checkbox" checked={l[key]} onChange={() => update({ [key]: !l[key] })} />
                {text}
              </label>
            ))}
            <h3>Toolbar · drag to reorder</h3>
            {[...l.tools, ...defaults.tools.filter((t) => !l.tools.includes(t))].map((t, i) => (
              <label key={t} {...(l.tools.includes(t) ? draggable("tools", i) : {})}>
                <input
                  type="checkbox"
                  checked={l.tools.includes(t)}
                  onChange={() => toggle("tools", t)}
                />
                {t}
              </label>
            ))}
            <form
              className="choices"
              onSubmit={(e) => {
                e.preventDefault()
                const name = e.target.elements.layoutName.value.trim()
                if (name)
                  setWorkspace({
                    ...workspace,
                    saved: [...workspace.saved.filter((x) => x.name !== name), { name, layout: l }],
                  })
              }}
            >
              <input
                name="layoutName"
                placeholder="Layout name"
                aria-label="Layout name"
                required
                maxLength={42}
              />
              <button className="primary">Save layout</button>
            </form>
            {workspace.saved.map((x) => (
              <div className="choices" key={x.name}>
                <button onClick={() => apply(x.layout)}>{x.name}</button>
                <button
                  onClick={() =>
                    setWorkspace({ ...workspace, saved: workspace.saved.filter((y) => y !== x) })
                  }
                >
                  Remove
                </button>
              </div>
            ))}
          </>
        )}
        {menu === "Columns" &&
          payload.columns.slice(1).map((c) => (
            <label key={c.id}>
              <input
                type="checkbox"
                checked={!l.hidden.includes(c.id)}
                onChange={() => toggle("hidden", c.id)}
              />
              {c.title}
            </label>
          ))}
        {menu === "Commands" && (
          <>
            <input
              type="search"
              autoFocus
              aria-label="Search commands"
              placeholder="Find a tool, page or row…"
              value={query}
              onChange={(e) => search(e.target.value)}
              onKeyDown={(e) => {
                if (e.key === "Enter")
                  dialog.current.querySelector(".results :enabled,.results a")?.click()
              }}
            />
            <div className="results">
              {!readOnly &&
                [
                  "Edit estimate · New bid item, activity, resource or crew",
                  "Edit selection · Copy, paste, move or delete",
                ]
                  .filter(matches)
                  .map((label) => (
                    <button key={label} onClick={() => setMenu("Edit")}>
                      {label}
                    </button>
                  ))}
              {[...defaults.tools, "Layout"].filter(matches).map((t) => tool(t, null, true))}
              {Array.from(document.querySelectorAll(".account a,.modes>a"))
                .filter((a) => matches(a.textContent))
                .map((a) => (
                  <a key={a.href} href={a.href}>
                    {a.textContent}
                  </a>
                ))}
              {visible
                .map((r, i) => (matches(r.label) ? i : null))
                .filter((i) => i !== null)
                .slice(0, 40)
                .map((i) => (
                  <button
                    key={i}
                    onClick={() => {
                      setMenu("")
                      select(i)
                    }}
                  >
                    {visible[i].label}
                  </button>
                ))}
            </div>
          </>
        )}
        {menu === "More" && (
          <>
            {compact &&
              ["explorer", "inspector"].map((name) => (
                <button
                  key={name}
                  onClick={() => {
                    setFocus(false)
                    setDrawer(name)
                    setMenu("")
                  }}
                >
                  Show {name}
                </button>
              ))}
            {defaults.tools.map((t) => tool(t, null, true))}
          </>
        )}
      </dialog>
    </div>
  )
}
