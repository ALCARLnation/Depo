# Build State

**Current milestone:** Post-M5 polish — Sold / balanced unit price on grid (**in progress**)  
**Branch:** `cursor/grid-sold-unit-price-1eda`  
**Last updated:** 2026-12-15 20:16 America/Denver

## Completed

### On master
- [x] Through Assist outlier Open-in-grid [#37](https://github.com/ALCARLnation/Depo/pull/37)

### This slice
- [x] Grid columns + row payload for sold / balanced unit price
- [x] Summary bar unbalanced_adjustments
- [x] Demo seed one sold override (blanks only)
- [x] Specs + DEMO/DECISIONS

## Test output

```text
$ bundle exec rspec
118 examples, 0 failures

$ yarn test:js
10 pass

$ bundle exec brakeman --no-pager
0 security warnings
```

## Next atomic task

Open/merge PR. Candidates after: WebAuthn deferred; prefer further demo polish.

## Blockers / retry log

_(none)_
