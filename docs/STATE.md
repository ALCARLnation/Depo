# Build State

**Current milestone:** 3 — Spreadsheet-Speed Grid Island & Bid Workflow (**complete — PR open**)  
**Branch:** `feat/m3-grid`  
**Last updated:** 2026-12-14 21:45 America/Denver

## Completed

### Milestone 0–2
- [x] M0 scaffold + golden fixtures — merged [#2](https://github.com/ALCARLnation/Depo/pull/2)
- [x] M1 tenancy/auth/kit/DiffSet — merged [#7](https://github.com/ALCARLnation/Depo/pull/7)
- [x] M2 Calc::Engine + bid data model + golden gate — merged [#8](https://github.com/ALCARLnation/Depo/pull/8)

### Milestone 3
- [x] Glide Data Grid Stimulus island (`bid-grid` → React `DataEditor`)
- [x] `Bids::GridController` JSON show + batch-patch + assembly insert
- [x] Hierarchy expand/collapse, inline edit, keyboard nav (Glide), copy/paste, fill-down
- [x] Rate-lineage color indicators (`pinned_kit` / `bid_override` / `activity_override` / `system_default`)
- [x] CSV import (owner BidItems) + CSV export of estimate
- [x] Bid Summary screen
- [x] Immutable `BidRevision` freeze (`frozen_at` + submitted status; blocks calc/patches)
- [x] Money/qty/rates as **strings** in grid JSON/JS — no Float / JS number math

## Test output

```text
$ bundle exec rspec
59 examples, 0 failures

$ yarn test:js
5 tests, 0 failures (grid_ops: collapse, fill-down, paste, lineage)

$ yarn build && yarn build:css
# application.js + glide-data-grid.css + application.css
```

## Next atomic task

**Milestone 4 — Quotes, Branded Proposals & User Workspace Evolution** (after M3 PR merges):

- QuotePackage / Quote UX with PDF attachment + award/replace self-perform
- HTML→PDF proposals from versioned ProposalTemplate
- WorkspaceProfile inheritance + NL command bar → validated JSON Patches

## Blockers / retry log

_(none)_
