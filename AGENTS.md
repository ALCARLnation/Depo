# Living Estimate — Agent Execution Protocol

This repository implements the **Living Estimate** heavy-civil estimating platform.  
Applies to human developers, Codex, Grok Build and future agents. Start every session from the repository, independent of chat history.

1. Read this file, then [vision](docs/VISION.md) for direction, [architecture](docs/ARCHITECTURE.md) for technical invariants, [roadmap](docs/ROADMAP.md) for scope and sequence and [state](docs/STATE.md) for actual progress, in order.
2. Review relevant [approved technical decisions](docs/DECISIONS.md), [debt](docs/TECHNICAL_DEBT.md), [security requirements](docs/SECURITY.md) and [completion gates](docs/ACCEPTANCE.md). Treat historical next steps as archival.
3. Fetch and verify default branch and SHA, working changes, relevant branch ancestry, open PR bases, reviews and CI on exact heads. Record unavailable evidence as unknown. Identify current owner authorization, dependencies and blockers. Select the first eligible task in STATE within that authorization. Resolve conflicts by document ownership, escalate unresolved scope or safety conflicts before dependent work.
4. Use feature branches and reviewable PRs only. Never push directly to the default branch. Preserve data, reproducible migrations, documented restore and compatibility. No paid dependency, stack replacement or unnecessary architectural change. Any paid service requires prior explicit owner approval. Architectural exceptions require a justified decision record and prior owner approval.
5. Require company isolation, server authorization on every path, source and approval audit history, immutable submissions and authorized human review of consequential AI proposals. Add regression tests for fixes. Require green applicable CI. Never weaken controls, tests or fixtures for a pass.
6. End each meaningful session by refreshing STATE with evidence, blockers (exact redacted trace, attempts, hypothesis and recommended action), pending human checks and next task. Update roadmap status, debt, decisions and [user changelog](docs/CHANGELOG.md) as applicable. Run `node script/check_governance.mjs`. At retry cap stop the failing work, continue independent authorized tasks.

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
6. **Sequence:** Follow ROADMAP. Require completion evidence, reviewed merge and applicable acceptance before advancing. Pre-existing stacked work must be reconciled in dependency order. An agent statement cannot confer acceptance. Serialize primary SQL structure changes like schema changes.

## Out of scope for MVP

Digital takeoff, ERP integrations, post-award job cost, mobile/offline, kit marketplace — see Architecture §8.
