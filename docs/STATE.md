# Build State

**Current milestone:** 0 — Repo Scaffold, Guardrails & Golden Fixtures (**complete**; awaiting merge of PR #2)  
**Branch:** `feat/m0-scaffold`  
**Last updated:** 2026-12-14 18:45 America/Denver

## Completed

- [x] Copy `docs/ARCHITECTURE.md` from living-estimate-architecture-v2
- [x] Derive `AGENTS.md` from Architecture §9 (+ stack/principles pointer)
- [x] Create `docs/STATE.md` and `docs/DECISIONS.md`
- [x] Rails 8.1 + Postgres 16 + Tailwind + Solid Queue + esbuild (jsbundling) + RSpec scaffold
- [x] Ruby pinned to **3.3.14** (Brakeman CVE gate vs 3.3.6)
- [x] `spec/fixtures/golden_estimates/` ×3 (DOT culvert/storm, mass earthwork/haul, curb/gutter & paving)
- [x] Minimal consistency specs (`spec/golden_estimates_consistency_spec.rb`)
- [x] Independent BigDecimal verification via `ruby script/generate_golden_estimates.rb`
- [x] CI: brakeman + bundler-audit + rubocop + Postgres RSpec/golden job; PR [#2](https://github.com/ALCARLnation/Depo/pull/2) green
- [x] Architect addendum (§10): rationale columns + Agent Connector roadmap folded into ARCHITECTURE / DECISIONS / STATE (**docs only**)

## Test output

```text
$ bundle exec rspec --format documentation
31 examples, 0 failures

$ ruby script/generate_golden_estimates.rb
dot_culvert_storm_drain: direct=73671.92 indirect=15689.9 markup=8936.18 bond=1193.9 total=99491.9
mass_earthwork_haul_spread: direct=290676.82 indirect=26900.0 markup=38109.22 bond=4320.07 total=360006.11
curb_gutter_paving: direct=75926.53 indirect=11700.0 markup=13143.98 bond=1223.93 total=101994.44
All golden estimates generated and verified.
```

## Fixture totals (expected)

| Fixture | Direct | Indirect | Markup | Bond | Total bid |
|---|---|---|---|---|---|
| DOT Culvert & Storm Drain | 73671.92 | 15689.90 | 8936.18 | 1193.90 | 99491.90 |
| Mass Earthwork + Haul | 290676.82 | 26900.00 | 38109.22 | 4320.07 | 360006.11 |
| Curb/Gutter & Paving | 75926.53 | 11700.00 | 13143.98 | 1223.93 | 101994.44 |

## Roadmap delta (architect addendum — columns / tables)

Docs locked in ARCHITECTURE §7 + §10. **No migrations in this PR.**

### Milestone 1 (when started)

| Addition | Notes |
|---|---|
| `tenants.agent_connector_enabled` | boolean, default `false` |
| `agent_tokens` | model/table: `tenant_id`, `created_by_user_id`, scopes, revocable |
| `kit_change_proposals.rationale` | required text |
| `kit_change_proposals.evidence_refs` | optional JSONB |

Plus original M1 scope: `Tenant`, `User`, RBAC, `Current.tenant`, Audit, kit domain, Default Civil Kit seed, `DiffSet` UI.

### Milestone 2

| Addition | Notes |
|---|---|
| `activities.rationale_note`, `activities.rationale_tags` | optional text + JSONB |
| `activity_resources.rationale_note`, `activity_resources.rationale_tags` | optional text + JSONB |
| `bid_summaries.strategy_notes`, `bid_summaries.unbalance_rationale` | text |
| `Quote.decision_reason` | **schema commitment**; physical column with `Quote` in **M4** |

M0–M2 invariants unchanged: BigDecimal-only money, golden fixtures gate, single `Calc::Engine`.

### Milestone 5

| Addition | Notes |
|---|---|
| `/api/v1/mcp` | MCP JSON-RPC 2.0; Read + Propose-Only tools |
| Admin toggle / `AgentToken` UI / Kill Switch | MFA `owner`/`admin` only |
| Cross-tenant + propose-only security tests | with RLS / hardening suite |

## Next atomic task

**Hold.** Do **not** start Milestone 1 until Alex confirms PR [#2](https://github.com/ALCARLnation/Depo/pull/2) is **merged**.

After merge go-ahead: open `feat/m1-tenancy-kit` and implement Tenancy/Auth/Kit core **including** `agent_connector_enabled`, `AgentToken`, and `KitChangeProposal` rationale/`evidence_refs`.

## Blockers / retry log

_(none)_

## Deviations from spec (M0)

1. **Prior repo content:** Replaced the Household Emergency Binder PWA with the Rails Living Estimate scaffold (repo was unrelated static PWA).
2. **Rails patch:** Generated **Rails 8.1.4.1** (still Rails 8 line; spec said Rails 8).
3. **JS bundler:** **esbuild via jsbundling-rails** rather than Vite (allowed by “Vite/esbuild”; see `docs/DECISIONS.md`).
4. **Default branch name:** Remote default is `master` (AGENTS.md says never commit to `main`; same rule applied to `master`).
5. **Ruby:** Spec said 3.3+; pinned **3.3.14** so Brakeman CI passes (CVE on ≤3.3.13).
