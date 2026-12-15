# Build State

**Current milestone:** Post-M5 polish — Offer Kit Upgrade (**complete — PR pending**)  
**Branch:** `feat/kit-upgrade-offer`  
**Last updated:** 2026-12-15 16:35 America/Denver

## Completed

### Milestone 0–5 + demo seed
- [x] M0–M4, demo seed, M5 — merged through [#15](https://github.com/ALCARLnation/Depo/pull/15)

### This slice
- [x] `KitUpgradeOffer` + `Bids::KitUpgrade` (preview / accept / decline)
- [x] Bid revision banner + admin “Offer Kit Upgrade”
- [x] DiffSet rebase warning when proposal base ≠ published HEAD
- [x] Demo seed wires pending upgrade + Assist/upgrade paths in `docs/DEMO.md`

## Test output

```text
$ bundle exec rspec
89 examples, 0 failures

$ bin/brakeman --no-pager
0 security warnings

$ bin/rails demo:seed  # ×2 idempotent, prints kit_upgrade path
```

## Next atomic task

Merge when CI green. Candidates after: apply draft_from_similar suggestions into grid; MFA for agent-connector toggle.

## Blockers / retry log

_(none)_
