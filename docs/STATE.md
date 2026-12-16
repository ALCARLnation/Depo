# Build State

**Current milestone:** Post-M5 polish — Bid Summary spread allocations (**in progress**)  
**Branch:** `cursor/summary-spread-allocations-1eda`  
**Last updated:** 2026-12-15 21:05 America/Denver

## Completed

### On master
- [x] Through DiffSet side-by-side domain diff [#49](https://github.com/ALCARLnation/Depo/pull/49)

### This slice
- [x] Summary: spread method + source indirects + per-direct allocation table
- [x] Read-only grid `spread_allocation` column + JSON export fields
- [x] Specs + DEMO/DECISIONS

## Test output

```text
$ bundle exec rspec
142 examples, 0 failures

$ bundle exec brakeman --no-pager
0 security warnings
```

## Next atomic task

Open PR; watch CI; squash-merge when green. WebAuthn deferred. Next scout alts: sample owner BidItems CSV; Executive viewer seed.

## Blockers / retry log

_(none)_
