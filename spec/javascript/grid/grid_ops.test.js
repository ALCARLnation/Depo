import { describe, it } from "node:test"
import assert from "node:assert/strict"
import {
  activityIdFromSelection,
  buildVisibleRows,
  fillDownPatches,
  findFocusRowIndex,
  focusParamsFromSearch,
  formatSummaryBar,
  hotkeyMapsDuplicate,
  lineageColor,
  pastePatches,
  productionHighlightTheme,
  productionOffKit,
  toggleCollapsed
} from "../../../app/javascript/grid/grid_ops.js"

describe("grid_ops", () => {
  const rows = [
    { id: "bid_item:1", parent_id: null, kind: "bid_item", record_id: 1, qty: "10.0000", editable: ["qty"] },
    { id: "activity:1", parent_id: "bid_item:1", kind: "activity", record_id: 1, qty: "10.0000", editable: ["qty"] },
    { id: "activity_resource:1", parent_id: "activity:1", kind: "activity_resource", record_id: 1, qty: "1.0000", editable: ["qty", "base_rate"], base_rate: "28.5000" },
    { id: "bid_item:2", parent_id: null, kind: "bid_item", record_id: 2, qty: "5.0000", editable: ["qty"] }
  ]

  it("collapses children of a bid item", () => {
    const visible = buildVisibleRows(rows, ["bid_item:1"])
    assert.equal(visible.length, 2)
    assert.equal(visible[0].id, "bid_item:1")
    assert.equal(visible[1].id, "bid_item:2")
  })

  it("toggles collapsed ids", () => {
    assert.deepEqual(toggleCollapsed([], "bid_item:1"), ["bid_item:1"])
    assert.deepEqual(toggleCollapsed(["bid_item:1"], "bid_item:1"), [])
  })

  it("fill-down emits string patches only for editable cells", () => {
    const visible = buildVisibleRows(rows, [])
    const patches = fillDownPatches(visible, "qty", 0, [1, 2])
    assert.equal(patches.length, 2)
    assert.equal(patches[0].value, "10.0000")
    assert.equal(typeof patches[0].value, "string")
    assert.equal(patches[0].kind, "activity")
  })

  it("paste builds patches as strings", () => {
    const visible = buildVisibleRows(rows, [])
    const patches = pastePatches(visible, 2, ["qty", "base_rate"], [["2.0000", "30.0000"]])
    assert.equal(patches.length, 2)
    assert.equal(patches[1].field, "base_rate")
    assert.equal(patches[1].value, "30.0000")
  })

  it("lineage colors are distinct", () => {
    assert.notEqual(lineageColor("pinned_kit"), lineageColor("activity_override"))
  })

  it("detects production rates more than threshold percent off kit", () => {
    const row = { kind: "activity", production_rate: "120.0000", kit_production_rate: "100.0000" }
    assert.equal(productionOffKit(row, 15), true)
    assert.equal(productionOffKit(row, 25), false)
    assert.equal(productionOffKit({ kind: "bid_item", production_rate: "120" }, 15), false)
  })

  it("returns amber theme for pct_off_kit production highlights", () => {
    const row = { kind: "activity", production_rate: "130.0000", kit_production_rate: "100.0000" }
    const theme = productionHighlightTheme(
      [{ field: "production_rate", op: "pct_off_kit", threshold: "15" }],
      row,
      "production_rate"
    )
    assert.equal(theme.bgCell, "#FEF3C7")
    assert.equal(
      productionHighlightTheme([], row, "production_rate"),
      undefined
    )
  })

  it("finds Assist focus rows by activity then bid item", () => {
    const visible = buildVisibleRows(rows, [])
    assert.equal(findFocusRowIndex(visible, { activityId: "1" }), 1)
    assert.equal(findFocusRowIndex(visible, { bidItemId: "2" }), 3)
    assert.equal(findFocusRowIndex(visible, { activityId: "99", bidItemId: "1" }), 0)
    assert.equal(findFocusRowIndex(visible, {}), -1)
  })

  it("parses focus_* query params", () => {
    assert.deepEqual(focusParamsFromSearch("?focus_activity_id=12&focus_bid_item_id=3"), {
      activityId: "12",
      bidItemId: "3"
    })
    assert.equal(focusParamsFromSearch(""), null)
  })

  it("includes unbalanced adjustments in the summary bar when present", () => {
    const text = formatSummaryBar({
      direct_cost: "1.00",
      indirect_cost: "2.00",
      markup_total: "3.00",
      bond_cost: "4.00",
      unbalanced_adjustments: "5.00",
      total_bid_price: "10.00"
    })
    assert.match(text, /Unbal 5\.00/)
    assert.match(text, /Total 10\.00/)
  })

  it("resolves activity id from selection and detects duplicate hotkey maps", () => {
    const visible = buildVisibleRows(rows, [])
    assert.equal(
      activityIdFromSelection(visible, { current: { cell: [0, 1] } }),
      1
    )
    assert.equal(
      activityIdFromSelection(visible, { current: { cell: [0, 2] } }),
      1
    )
    assert.equal(activityIdFromSelection(visible, { current: { cell: [0, 0] } }), null)
    assert.equal(hotkeyMapsDuplicate({ "ctrl+d": "duplicate" }), true)
    assert.equal(hotkeyMapsDuplicate({}), false)
  })
})

import { defaults, grouped, loadWorkspace, move, restore, sortedRows } from "../../../app/javascript/grid/layout.js"

describe("workstation", () => {
  it("rejects incompatible preferences without applying payload fields", () => {
    assert.deepEqual(restore({left: -1, tools: ["bad"], tabs: [], rows: [], widths:{qty:9999}}), defaults)
    assert.deepEqual(loadWorkspace("missing"), {current:defaults,saved:[]})
  })
  it("reorders without mutating factory presets", () => {
    assert.equal(move(defaults.tabs, 2, 0)[0], "Resources")
    assert.equal(defaults.tabs[0], "Estimate detail")
  })
  it("preserves decimal precision and parentage", () => {
    const rows = [
      {id:"A", parent_id:null, qty:"99999999999999.1235"},
      {id:"B", parent_id:"A", qty:"1"},
      {id:"C", parent_id:null, qty:"99999999999999.1234"}
    ]
    assert.deepEqual(sortedRows(rows,{key:"qty",direction:1}).map(r=>r.id), ["C","A","B"])
    assert.equal(grouped("-99999999999999.1230"), "-99,999,999,999,999.1230")
  })
  it("keeps all 10000 rows when sorting", () => {
    const rows = Array.from({length:10000},(_,id)=>({id,parent_id:null,label:String(id)}))
    assert.equal(sortedRows(rows,{key:"label",direction:-1}).length, rows.length)
  })
})

import { createWriteQueue } from "../../../app/javascript/grid/write_queue.js"

describe("workstation saves", () => {
  it("sends the preceding successful version even for rapid edits", async () => {
    const seen = []
    const queue = createWriteQueue("v0", async (_, options) => {
      seen.push(options.headers["X-Grid-Version"])
      return { ok: true, json: async () => ({grid_version: "v" + seen.length}) }
    })
    await Promise.all([queue.send("/", {}), queue.send("/", {})])
    assert.deepEqual(seen, ["v0", "v1"])
    assert.equal(queue.busy(), false)
  })

  it("stops after ambiguous network failures without retrying queued writes", async () => {
    let calls = 0
    const queue = createWriteQueue("v0", async () => { calls++; throw new Error("offline") })
    const results = await Promise.allSettled([queue.send("/", {}), queue.send("/", {})])
    assert.equal(calls, 1)
    assert.ok(results.every(result => result.status === "rejected"))
  })
})
