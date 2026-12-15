# Architectural Decisions

Log tradeoffs and locked choices made during build. Newest first.

---

## 2026-12-14 — Future-proofing: rationale capture + opt-in Agent Connector

**Decision:** Adopt the architect addendum (ARCHITECTURE §10): (1) bake decision-rationale columns into M1/M2 domain models; (2) add `Tenant.agent_connector_enabled` (default `false`) and `AgentToken` in M1; (3) ship the MCP `/api/v1/mcp` propose-only plugin in M5 — not earlier.

**Alternatives considered:** Build MCP in M1 (rejected — delays MVP core and trust); silent agent writes to kits/bids (rejected — violates “AI proposes; humans approve”); defer all rationale columns to M5 (rejected — harder to backfill judgment memory).

**Why:** Capture tenant-private “why” alongside numbers from day one of the kit/bid schema, while keeping external agents behind an MFA-gated, disabled-by-default Kill Switch. Connector wraps domain services; never duplicates `Calc::Engine` or kit publish paths.

**Consequence / invariants preserved:**
- Docs-only change on M0 PR; **no schema/code until M1+**.
- M0–M2 math gates unchanged (BigDecimal, golden fixtures, single Ruby calc engine).
- External agents remain propose-only (`KitChangeProposal` / `EstimateAssistRun` / workspace patch preview).
- `Quote.decision_reason` is locked in docs now; physical column ships with `Quote` in M4.

**Source:** `docs/living-estimate-addendum-agent-connector.md` (Project store) → ARCHITECTURE §10.

---

## 2026-12-14 — M0: Bump image_processing for bundler-audit

**Decision:** Raise `image_processing` from `~> 1.2` to `>= 2.0.3`.

**Why:** CI `scan_ruby` / `bin/bundler-audit` failed on GHSA-jm85-wxjw-3vv5 and GHSA-v99p-m5vm-fqqc (critical). Rails scaffold default constraint could not reach the patched 2.x line.

**Consequence:** Active Storage variant helpers still available; verify MiniMagick/Vips usage if/when variants are used in later milestones.

---

## 2026-12-14 — M0: JS bundler for future Glide island

**Decision:** Use **jsbundling-rails + esbuild** (Rails 8 `--javascript=esbuild`) for the Stimulus/JS pipeline in Milestone 0.

**Alternatives:** vite_rails / Vite-only; importmap-only (insufficient for Glide Data Grid).

**Why:** Spec allows “Vite/esbuild”. Esbuild is the Rails-native path, already wired with Tailwind/cssbundling and Solid Queue. Vite can be introduced later if Glide packaging needs it; M0 only requires a real JS bundler ready for the grid island.

**Consequence:** `package.json` scripts `build` / `build:css`; Glide Data Grid is **not** installed until Milestone 3.

---

## 2026-12-14 — M0: RSpec over Minitest

**Decision:** Scaffold with `--skip-test` and add **rspec-rails**.

**Why:** Architecture §7 lists RSpec/Minitest; team preference and golden-fixture readability favor RSpec for domain math specs.

---

## 2026-12-14 — M0: Golden fixture format

**Decision:** Store golden estimates as **YAML** under `spec/fixtures/golden_estimates/`, with all money/qty/rate fields as **decimal strings**, plus nested `expected` rollups. A minimal RSpec suite loads fixtures and asserts arithmetic consistency (no `Calc::Engine` until M2).

**Why:** Human-readable, BigDecimal-safe (no YAML float coercion if quoted), bit-for-bit gate for Milestone 2.
