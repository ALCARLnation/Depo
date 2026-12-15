# Architectural Decisions

Log tradeoffs and locked choices made during build. Newest first.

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
