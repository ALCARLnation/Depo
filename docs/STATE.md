# Build State

**Current milestone:** 2 — Deterministic `Calc::Engine` & Bid Data Model (**complete — PR open**)  
**Branch:** `feat/m2-calc-engine`  
**Last updated:** 2026-12-14 19:20 America/Denver

## Completed

### Milestone 0–1
- [x] M0 scaffold + golden fixtures — merged [#2](https://github.com/ALCARLnation/Depo/pull/2)
- [x] M1 tenancy/auth/kit/DiffSet — merged [#7](https://github.com/ALCARLnation/Depo/pull/7)

### Milestone 2
- [x] `Bid`, `BidRevision`, `BidItem`, `Activity`, `ActivityResource`, `SpreadAllocation`, `BidSummary`
- [x] Rationale columns: `Activity` / `ActivityResource` (`rationale_note`, `rationale_tags`); `BidSummary` (`strategy_notes`, `unbalance_rationale`)
- [x] Minimal `Quote` + required `decision_reason` on reject (schema lock ahead of M4 QuotePackage UX)
- [x] `Calc::Engine` — production duration, ST/OT split, burdened labor, equipment ownership+operating/standby, materials, pro-rata indirect spread, markup, algebraic tiered bond
- [x] **Gate:** golden_estimates bit-for-bit via `GoldenEstimates::Importer` + engine (all 3 fixtures)
- [x] Dentaku available for markup expression evaluation (`Calc::Markup`)
- [x] No UI grid work (M3)

## Test output

```text
$ bundle exec rspec
48 examples, 0 failures

Including:
  Calc::Engine golden_estimates bit-for-bit gate
    recalculates dot_culvert_storm_drain bit-for-bit
    recalculates mass_earthwork_haul_spread bit-for-bit
    recalculates curb_gutter_paving bit-for-bit
```

## Next atomic task

**Milestone 3 — Spreadsheet-Speed Grid Island & Bid Workflow** (after M2 PR merges):

- Glide Data Grid Stimulus island + `Bids::GridController` JSON batch-patch API
- Hierarchical expand/collapse, keyboard nav, assembly insert, rate-lineage indicators
- CSV import/export, Bid Summary screen, immutable `BidRevision` freeze

## Blockers / retry log

_(none)_
