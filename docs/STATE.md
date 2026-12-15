# Build State

**Current milestone:** 3 — Spreadsheet-Speed Grid Island & Bid Workflow (**complete — PR ready**)  
**Branch:** `feat/m3-grid`  
**Last updated:** 2026-12-14 22:00 America/Denver

## Completed

### Milestone 0–2
- [x] M0 scaffold + golden fixtures — merged [#2](https://github.com/ALCARLnation/Depo/pull/2)
- [x] M1 tenancy/auth/kit/DiffSet — merged [#7](https://github.com/ALCARLnation/Depo/pull/7)
- [x] M2 Calc::Engine + bid data model + golden gate — merged [#8](https://github.com/ALCARLnation/Depo/pull/8)

### Milestone 3 (+ Architect audit hardening)
- [x] Glide Data Grid Stimulus island (`bid-grid` → React `DataEditor`)
- [x] `Bids::GridController` JSON show + batch-patch + assembly insert
- [x] Hierarchy expand/collapse, inline edit, keyboard nav, copy/paste, fill-down
- [x] Rate-lineage colors; equipment rate columns + rationale in grid payload
- [x] CSV import/export, Bid Summary, immutable `BidRevision` freeze
- [x] **Audit fix:** fail-closed `TenantScoped` (`none` when `Current.tenant` nil)
- [x] **Audit fix:** general N-tier algebraic `Calc::Bond` (empty tiers ⇒ zero bond)
- [x] **Audit fix:** balanced unit price, zero-direct guard, subcontract/trucking/other, lump vs activities, default shift fallback
- [x] **Audit fix:** explicit `permit(:kind,:id,:field,:value)`; rate patches set `activity_override`

## Test output

```text
$ bundle exec rspec
71 examples, 0 failures
# includes golden_estimates bit-for-bit (3 fixtures) + bond N-tier + engine edge cases + fail-closed tenancy

$ yarn test:js
5 tests, 0 failures

$ bin/brakeman --no-pager
0 security warnings
```

**PR #9** (`feat/m3-grid` → `master`): https://github.com/ALCARLnation/Depo/pull/9 — ready to merge after CI on this hardening push.

## Next atomic task

**Milestone 4 — Quotes, Branded Proposals & User Workspace Evolution** (after M3 PR merges).

## Blockers / retry log

_(none)_
