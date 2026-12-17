export const defaults = {
  left: 222,
  right: 264,
  explorer: true,
  inspector: true,
  swap: false,
  vertical: false,
  labels: true,
  comfortable: false,
  hidden: [],
  widths: {},
  order: ["label", "qty", "unit", "direct_cost", "extended_cost", "sold_unit_price"],
  tools: ["Edit", "Assembly", "Pricing", "Duplicate", "Collapse", "Expand", "Columns", "Focus"],
  tabs: ["Estimate detail", "Bid items", "Resources"],
}

export function move(list, from, to) {
  const next = [...list]
  next.splice(to, 0, ...next.splice(from, 1))
  return next
}

export function restore(input) {
  const result = { ...defaults }
  for (const [key, value] of Object.entries(defaults)) {
    const entry = input?.[key]
    if (typeof value === "boolean" && typeof entry === "boolean") result[key] = entry
    if (typeof value === "number" && Number.isInteger(entry) && entry >= 190 && entry <= 440)
      result[key] = entry
    if (
      Array.isArray(value) &&
      Array.isArray(entry) &&
      entry.length <= 64 &&
      entry.every((id) => typeof id === "string") &&
      new Set(entry).size === entry.length
    ) {
      if (key === "tools" || key === "tabs") {
        if (
          !entry.every((id) => value.includes(id)) ||
          (key === "tabs" && entry.length !== value.length)
        )
          continue
      }
      result[key] = entry
    }
  }
  result.widths = Object.fromEntries(
    Object.entries(input?.widths || {}).filter(([, w]) => Number.isInteger(w) && w >= 60 && w <= 700),
  )
  return result
}

export function loadWorkspace(key) {
  try {
    const data = JSON.parse(localStorage.getItem(key))
    if (data?.version === 1 && Array.isArray(data.saved))
      return {
        current: restore(data.current),
        saved: data.saved
          .filter((x) => typeof x?.name === "string")
          .map((x) => ({ name: x.name, layout: restore(x.layout) })),
      }
  } catch {
    /* Storage unavailable or invalid JSON */
  }
  return { current: defaults, saved: [] }
}

export function grouped(value) {
  return String(value).replace(
    /^(-?)(\d+)(\.\d+)?$/,
    (_, sign, whole, decimal) => sign + whole.replace(/\B(?=(\d{3})+(?!\d))/g, ",") + (decimal || ""),
  )
}

// Sort siblings without detaching resources from activities. Compare decimal strings exactly.
function compare(a, b) {
  const parts = (x) => String(x).match(/^(-?)(\d+)(?:\.(\d+))?$/)
  const x = parts(a),
    y = parts(b)
  if (!x || !y) return String(a ?? "").localeCompare(String(b ?? ""))
  if (x[1] !== y[1]) return x[1] ? -1 : 1
  const size = Math.max(x[2].length, y[2].length)
  const digits = (v) => v[2].padStart(size, "0") + (v[3] || "").replace(/0+$/, "")
  return digits(x).localeCompare(digits(y)) * (x[1] ? -1 : 1)
}

export function sortedRows(rows, sort) {
  if (!sort) return rows
  const children = new Map()
  for (const row of rows) {
    if (!children.has(row.parent_id)) children.set(row.parent_id, [])
    children.get(row.parent_id).push(row)
  }
  const out = []
  function visit(id) {
    const group = children.get(id)
    if (!group) return
    group.sort((a, b) => compare(a[sort.key], b[sort.key]) * sort.direction)
    for (const row of group) {
      out.push(row)
      visit(row.id)
    }
  }
  visit(null)
  return out
}
