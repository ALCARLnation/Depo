import React, { useState } from "react"

const titles = {
  item: "New bid item",
  activity: "New activity",
  resource: "New resource",
  crew: "Add crew",
  pricing: "Pricing assumptions",
  copy: "Paste copy",
  up: "Move up",
  down: "Move down",
  delete: "Delete row",
}

function Field({ name, label, value = "", optional = false, choices }) {
  return (
    <label>
      {label}
      {choices ? (
        <select name={name} defaultValue={value} required>
          {choices.map(([v, text]) => (
            <option key={v} value={v}>
              {text}
            </option>
          ))}
        </select>
      ) : (
        <input name={name} defaultValue={value ?? ""} required={!optional} maxLength={180} />
      )}
    </label>
  )
}

export default function Author({ row, rows, payload, submit, close, clipboard, setClipboard, initial }) {
  const [op, choose] = useState(initial)
  React.useEffect(() => {
    const dialog = document.querySelector(".bench dialog[open] .author")
    dialog?.querySelector("input, select, button:not([disabled])")?.focus()
  }, [op])
  const [type, setType] = useState("direct")
  const [mode, setMode] = useState("production")
  const [kind, setKind] = useState("labor")
  const [award, setAward] = useState("")
  const [bond, setBond] = useState("keep")
  const [error, setError] = useState("")
  const [busy, setBusy] = useState(false)
  const [source, setSource] = useState(row)
  const parent = rows.find((r) => r.id === row?.parent_id)
  const activity = row?.kind === "activity" ? row : row?.kind === "activity_resource" ? parent : null
  const item = row?.kind === "bid_item" ? row : rows.find((r) => r.id === activity?.parent_id)
  const pricing = payload.pricing
  const heading = titles[op]
  const canPaste =
    clipboard &&
    rows.some((r) => r.id === clipboard.id) &&
    (clipboard.kind === "bid_item" ||
      (clipboard.kind === "activity" ? item && !item.lump_amount : activity))
  const target =
    op === "activity" || (op === "copy" && source?.kind === "activity")
      ? item
      : ["resource", "crew"].includes(op) || (op === "copy" && source?.kind === "activity_resource")
        ? activity
        : null
  const action = (key, enabled = true) => (
    <button disabled={!enabled} type="button" onClick={() => choose(key)}>
      {titles[key]}
    </button>
  )
  if (!op)
    return (
      <div className="author">
        {row && <p>{row.label}</p>}
        <div className="choices">
          {action("item")}
          {action("activity", !!item && !item.lump_amount)}
          {action("resource", !!activity)}
          {action("crew", !!activity && payload.crews.length > 0)}
        </div>
        {!activity && <p>Select an activity to add resources or a crew.</p>}
        {row && (
          <>
            <h3>Selection</h3>
            <div className="choices">
              <button
                onClick={() => {
                  setClipboard(row)
                  close()
                }}
              >
                Copy tree
              </button>
              <button
                disabled={!canPaste}
                onClick={() => {
                  setSource(clipboard)
                  choose("copy")
                }}
              >
                Paste tree
              </button>
              <button onClick={() => choose("copy")}>Duplicate tree</button>
            </div>
            {clipboard && <p>Copied · {clipboard.label}</p>}
            <div className="choices">
              {action("up")}
              {action("down")}
              {action("delete")}
            </div>
          </>
        )}
        {action("pricing")}
      </div>
    )
  async function save(e) {
    e.preventDefault()
    const edit = {
      ...Object.fromEntries(new FormData(e.currentTarget)),
      operation: op,
      kind: source?.kind,
      id: source?.record_id,
      parent_id: target?.record_id,
    }
    if (op === "delete") edit.confirm = String(source.record_id)
    setBusy(true)
    try {
      await submit(edit)
      close()
    } catch (e) {
      setError(e.message)
      setBusy(false)
    }
  }
  return (
    <form className="author" onSubmit={save}>
      <h3>{heading}</h3>
      {target && <p>Under · {target.label}</p>}
      {op === "item" && (
        <>
          <Field name="owner_item_no" label="Item number" />
          <label>
            Cost type
            <select name="item_type" value={type} onChange={(e) => setType(e.target.value)}>
              <option value="direct">Direct</option>
              <option value="indirect">Indirect</option>
              <option value="alternate">Alternate · excluded</option>
            </select>
          </label>
          {type === "indirect" && <Field name="lump_amount" label="Lump sum $ (optional)" optional />}
        </>
      )}
      {["item", "activity"].includes(op) && (
        <>
          <Field name="description" label="Description" />
          <Field name="qty" label="Quantity" value={op === "activity" ? item.qty : "1"} />
          <Field name="unit" label="Unit" value={op === "activity" ? item.unit : "LS"} />
        </>
      )}
      {op === "activity" && (
        <>
          <label>
            Costing
            <select name="calc_mode" value={mode} onChange={(e) => setMode(e.target.value)}>
              <option value="production">Production</option>
              <option value="fixed_hours">Fixed hours</option>
              <option value="direct_qty">Quantity as hours</option>
            </select>
          </label>
          {mode === "production" && <Field name="production_rate" label="Units per hour" />}
          {mode === "fixed_hours" && <Field name="duration_hours" label="Duration (hours)" />}
        </>
      )}
      {op === "resource" && (
        <>
          <label>
            Resource class
            <select
              name="resource_class"
              value={kind}
              onChange={(e) => {
                setKind(e.target.value)
                setAward("")
              }}
            >
              {["labor", "equipment", "material", "trucking", "subcontract", "other"].map((k) => (
                <option key={k}>{k}</option>
              ))}
            </select>
          </label>
          {kind === "subcontract" && payload.awards.length > 0 && (
            <label>
              Awarded quote
              <select name="quote_id" value={award} onChange={(e) => setAward(e.target.value)}>
                <option value="">Manual rate</option>
                {payload.awards.map((q) => (
                  <option key={q.id} value={q.id}>
                    {q.vendor} · ${q.amount}
                  </option>
                ))}
              </select>
            </label>
          )}
          {award ? (
            <p>Copies the awarded amount once. Remove any replaced self-perform costs separately.</p>
          ) : (
            <>
              <Field name="resource_code" label="Name or code" />
              <Field
                name="qty"
                label={kind === "material" ? "Per activity unit" : "Quantity"}
                value="1"
              />
              <Field
                name="rate"
                label={
                  kind === "equipment"
                    ? "Operating $/hr"
                    : kind === "labor"
                      ? "Base $/hr"
                      : "Rate $/unit"
                }
              />
              {["trucking", "subcontract", "other"].includes(kind) && (
                <p>Enter total units. Duration does not multiply this rate.</p>
              )}
            </>
          )}
        </>
      )}
      {op === "crew" && (
        <>
          <Field
            name="crew_id"
            label="Pinned crew"
            choices={payload.crews.map((c) => [c.id, c.code + " · " + c.description])}
          />
          <p>Appends editable members at pinned rates. Existing resources stay in place.</p>
        </>
      )}
      {op === "pricing" && (
        <>
          <p>
            Enter decimal rates (0.05 = 5%). Markup and profit apply to cost. Tax applies to their
            combined subtotal before bond.
          </p>
          <Field name="markup_pct" label="Markup" value={pricing.markup_pct} />
          <Field name="profit_pct" label="Profit on cost" value={pricing.profit_pct} />
          <Field name="tax_pct" label="Tax" value={pricing.tax_pct} />
          <Field
            name="spread_method"
            label="Spread indirects"
            value={pricing.spread_method}
            choices={[
              ["pro_rata_cost", "By direct cost"],
              ["pro_rata_labor", "By labor cost"],
            ]}
          />
          <label>
            Bond
            <select name="bond_mode" value={bond} onChange={(e) => setBond(e.target.value)}>
              <option value="keep">Keep current schedule</option>
              <option value="flat">Flat rate</option>
              <option value="default">Restore standard tiers</option>
            </select>
          </label>
          {bond === "flat" ? (
            <Field name="bond_rate" label="Bond on total" value="0" />
          ) : (
            bond === "keep" && (
              <p>
                {pricing.bond_tiers
                  .map((t) => (t.up_to ? "Through $" + t.up_to : "Remaining") + " × " + t.rate)
                  .join(" · ") || "No bond"}
              </p>
            )
          )}
        </>
      )}
      {["copy", "up", "down", "delete"].includes(op) && <p>{source.label}</p>}
      {op === "copy" && source.kind === "bid_item" && (
        <Field name="owner_item_no" label="New item number" />
      )}
      {op === "delete" && (
        <p role="alert">
          This permanently removes the selected row and all its children. This cannot be undone.
        </p>
      )}
      {error && <p role="alert">{error}</p>}
      <div className="choices">
        <button type="button" onClick={close} disabled={busy}>
          Cancel
        </button>
        <button type="submit" className="primary" disabled={busy}>
          {busy
            ? "Saving…"
            : op === "delete"
              ? "Confirm deletion"
              : op === "pricing"
                ? "Apply pricing"
                : heading}
        </button>
      </div>
    </form>
  )
}
