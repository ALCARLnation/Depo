# Architectural Decisions

Log tradeoffs and locked choices made during build. Newest first.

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
