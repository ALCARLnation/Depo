# Build State

**Current milestone:** 4 — Quotes, Branded Proposals & User Workspace (**complete — PR open**)  
**Branch:** `feat/m4-quotes-proposals`  
**Last updated:** 2026-12-15 05:40 America/Denver

## Completed

### Milestone 0–3
- [x] M0 — merged [#2](https://github.com/ALCARLnation/Depo/pull/2)
- [x] M1 — merged [#7](https://github.com/ALCARLnation/Depo/pull/7)
- [x] M2 — merged [#8](https://github.com/ALCARLnation/Depo/pull/8)
- [x] M3 + architect audit — squash-merged [#9](https://github.com/ALCARLnation/Depo/pull/9)

### Milestone 4
- [x] `QuotePackage` + `Quote` UX with Active Storage PDF attachment
- [x] Award / replace-self-perform toggle; `decision_reason` required on reject
- [x] HTML→PDF proposals via Liquid `ProposalTemplate` + frozen `BidRevision` → `ProposalArtifact` (Grover in non-test; stub PDF in test)
- [x] `WorkspaceProfile` company → division → user inheritance
- [x] Natural-language command bar → validated JSON Patches (`CommandBar` + `PatchApplier`)
- [x] Reconciled `docs/ARCHITECTURE.md` M2 Quote-table note with shipped M2 schema + M4 UX

## Test output

```text
$ bundle exec rspec
79 examples, 0 failures
# golden_estimates bit-for-bit still green

$ bin/brakeman --no-pager
0 security warnings
```

## Next atomic task

**Milestone 5 — AI Assist Agents & Hardening** (after M4 PR merges).

## Blockers / retry log

_(none)_
