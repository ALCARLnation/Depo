# Build State

**Current milestone:** 5 — AI Assist Agents & Hardening (**complete — PR pending**)  
**Branch:** `feat/m5-ai-assist`  
**Last updated:** 2026-12-15 16:15 America/Denver

## Completed

### Milestone 0–4 + demo seed
- [x] M0 — merged [#2](https://github.com/ALCARLnation/Depo/pull/2)
- [x] M1 — merged [#7](https://github.com/ALCARLnation/Depo/pull/7)
- [x] M2 — merged [#8](https://github.com/ALCARLnation/Depo/pull/8)
- [x] M3 + architect audit — squash-merged [#9](https://github.com/ALCARLnation/Depo/pull/9)
- [x] M4 — squash-merged [#10](https://github.com/ALCARLnation/Depo/pull/10)
- [x] Demo seed — merged [#11](https://github.com/ALCARLnation/Depo/pull/11)

### Milestone 5
- [x] `EstimateAssistRun` + Solid Queue job (`EstimateAssistRunJob`)
- [x] Analyzers: outlier_scan, draft_from_similar, quote_parse → KitChangeProposal, proposal_prose
- [x] Opt-in Agent Connector MCP JSON-RPC at `POST /api/v1/mcp`
- [x] Admin toggle / AgentToken mint-revoke / Kill Switch UI
- [x] Propose-only tools + cross-tenant security specs
- [x] Postgres RLS policies (`Tenancy::Rls`) + reinstall hook for test schema
- [x] `bin/rails benchmark:grid_10k` synthetic 10k-activity recalculate harness

## Test output

```text
$ bundle exec rspec
86 examples, 0 failures
# golden_estimates bit-for-bit still green

$ bin/brakeman --no-pager
0 security warnings
```

## Next atomic task

Merge M5 PR when CI green.

## Blockers / retry log

_(none)_
