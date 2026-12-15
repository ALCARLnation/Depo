# Living Estimate — Agent Execution Protocol

This repository implements the **Living Estimate** heavy-civil estimating platform.  
**Single source of truth:** [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).  
**Session state:** [`docs/STATE.md`](docs/STATE.md). **Tradeoffs:** [`docs/DECISIONS.md`](docs/DECISIONS.md).

## Stack (locked)

| Layer | Choice |
|---|---|
| Framework | Rails 8 (Ruby 3.3+), Kamal-ready |
| Database | PostgreSQL 16+, `NUMERIC(18,4)` rates/qty; rollup to `NUMERIC(18,2)` only at declared boundaries |
| Jobs | Solid Queue (no Redis) |
| App UI | Hotwire (Turbo + Stimulus) + Tailwind CSS |
| Estimate grid | Glide Data Grid island (esbuild/jsbundling; Vite optional later) |
| Calc | Pure Ruby `Calc::Engine` + `BigDecimal` + Dentaku — no JS math, no `Float` for money |
| PDF | Grover/Ferrum (Milestone 4+) |
| Auth | Rails 8 Auth + MFA for admins; RBAC |

## Non-negotiable principles (summary)

1. Estimator-native spreadsheet UX for bids; Rails views elsewhere.
2. Two-tier living config: company `KitRevision` + user `WorkspaceProfile`.
3. AI proposes; humans approve — never silent mutation of kits/rates/submitted bids.
4. Deterministic math only: Ruby `BigDecimal` / Postgres `NUMERIC`. No floats for money, rates, or quantities.
5. Single authoritative calc engine in Ruby.
6. Submitted `BidRevision` immutability and rate lineage.
7. Omarchy ethos: one coherent Rails deployable; zero unnecessary infra in MVP.

## Execution protocol (from Architecture §9)

1. **State continuity:** At the start of every session, read `docs/ARCHITECTURE.md` and `docs/STATE.md`. At the end of every milestone or PR, update `docs/STATE.md` with completed items, test output, and the next atomic task. Log architectural tradeoffs in `docs/DECISIONS.md`.
2. **Branch & worktree discipline:** Never commit directly to `main` / `master`. Use feature branches (`feat/m<n>-<slug>`). Parallel subagents in worktrees must never modify `Calc::Engine` and `db/schema.rb` concurrently without sequential rebase.
3. **Math & security gates (hard fail):**
   - Reject any PR using Ruby `Float` or JS `number` for money, rates, or quantities.
   - Reject any PR using `eval` or `instance_eval` for user/AI formulas.
   - Reject any query on a tenant-scoped model that bypasses `Current.tenant`.
4. **Testing:** Every milestone ships with passing automated tests (`bundle exec rspec` + JS grid unit tests when applicable). `golden_estimates` must pass on every commit.
5. **Retry cap:** If a test or build error persists after **3 targeted fix attempts**, stop, document the exact failure trace and root-cause hypothesis in `docs/STATE.md`, and flag for human/Architect review.
6. **Sequential milestones:** Execute Milestone 0 → 1 → 2 → … without blocking on open questions. MVP decisions in `docs/ARCHITECTURE.md` are locked. Do not start the next milestone until the current one is complete and PR’d.

## Out of scope for MVP

Digital takeoff, ERP integrations, post-award job cost, mobile/offline, kit marketplace — see Architecture §8.
