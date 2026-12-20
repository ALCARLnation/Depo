# Living Estimate

[Personal pilot installer and recovery guide](docs/PILOT.md) · Windows verification pending.

Cloud-native heavy-civil estimating platform (HCSS HeavyBid / B2W Estimate class) built on an Omarchy-style living configuration architecture.

**Spec:** [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) · **Agent protocol:** [`AGENTS.md`](AGENTS.md) · **State:** [`docs/STATE.md`](docs/STATE.md)

## Stack

- Rails 8 / Ruby 3.3+
- PostgreSQL 16+
- Hotwire + Tailwind CSS
- Solid Queue (no Redis)
- esbuild (jsbundling) for the future Glide Data Grid island
- RSpec

## Setup

```bash
bundle install
yarn install
bin/rails db:prepare
bin/dev          # or: bin/rails server
bundle exec rspec
```

## Golden fixtures

Hand-verified estimates live in `spec/fixtures/golden_estimates/`. Regenerate/verify with:

```bash
ruby script/generate_golden_estimates.rb
```

Money, rates, and quantities use Ruby `BigDecimal` / Postgres `NUMERIC` only — never `Float`.

## Development handoff

Start with [AGENTS](AGENTS.md), [roadmap](docs/ROADMAP.md) and [current evidence](docs/STATE.md). Run `node script/check_governance.mjs` from the repository root. Setup above is for development only.
