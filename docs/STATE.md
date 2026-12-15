# Build State

**Current milestone:** 1 — Tenancy, Auth & The Living Kit Core (**complete — PR open**)  
**Branch:** `feat/m1-tenancy-kit`  
**Last updated:** 2026-12-14 19:05 America/Denver

## Completed

### Milestone 0
- [x] Rails 8 scaffold, golden fixtures, guardrails; PR [#2](https://github.com/ALCARLnation/Depo/pull/2) **merged** to `master` (merge commit `6f98d7e`)

### Milestone 1
- [x] `Tenant` (+ `agent_connector_enabled` default `false`)
- [x] `User` RBAC (`owner`/`admin`/`estimator`/`viewer`) + Rails 8 session auth
- [x] `Current.tenant` / `Current.user` + `TenantScoped` default scope
- [x] `AuditEvent` immutable logging
- [x] `AgentToken` mint/authenticate/revoke (security spine; no MCP yet)
- [x] Kit domain: `KitRevision`, `CostCode`, `Resource`, `BurdenTable`, `ShiftCalendar`, `Crew`/`CrewMember`, `Assembly`, `FormulaRule`, `ProposalTemplate`
- [x] Default Civil Kit seed (`Seeds::DefaultCivilKit`)
- [x] `KitChangeProposal` with required `rationale` + optional `evidence_refs`
- [x] Typed `DiffSet` ops + domain-language preview + approve / reject / inverse-op revert
- [x] Hotwire UI: dashboard, kit revisions, proposal review
- [x] Specs: tenancy isolation, DiffSet apply/revert, request authz, AgentToken, golden fixtures still green

## Test output

```text
$ bundle exec rspec
43 examples, 0 failures

$ bin/brakeman --no-pager   # 0 warnings
$ bin/bundler-audit         # No vulnerabilities found
$ bundle exec rubocop       # no offenses
```

## Next atomic task

**Milestone 2 — Deterministic `Calc::Engine` & Bid Data Model** (after M1 PR merges):

- `Bid`, `BidRevision`, `BidItem`, `Activity`, `ActivityResource`, `SpreadAllocation`, `BidSummary`
- Rationale columns on Activity/ActivityResource/BidSummary; lock `Quote.decision_reason` for M4
- `Calc::Engine` + 100% golden_estimates bit-for-bit gate

## Blockers / retry log

_(none)_
