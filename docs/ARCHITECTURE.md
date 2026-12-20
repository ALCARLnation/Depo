# Living Estimate — Master Product, Architecture & Build Specification (v2 — Architect Approved)

**Role of this document:** Single source of truth for Grok Build. Save this file as `docs/ARCHITECTURE.md`, derive `AGENTS.md` from Section 9, and execute sequentially from Milestone 0 without blocking on open questions. All MVP decisions are locked below.

---

## 1. Vision & Non-Negotiable Principles

### Vision
A cloud-native heavy-civil estimating platform rivaling **HCSS HeavyBid** and **B2W Estimate**—bid items, activities, crews, production rates, indirects/spreads, quotes, markups, bonds, summary, and branded proposals—built on an **Omarchy-style living configuration architecture** where both the **company estimating kit** and each **individual estimator’s workspace** evolve continuously through human- and AI-authored, reviewable diffs.

### Non-Negotiable Principles
1. **Estimator-Native UX:** Spreadsheet-density, keyboard-first grids where estimators build bids; standard Rails views everywhere else. Never force estimators into SaaS form modals to detail a bid.
2. **Two-Tier Living Config (Company + User):**
   - **Company Kit (`KitRevision`):** Shared, versioned estimating standards (cost codes, rates, crews, assemblies, formulas, proposal templates).
   - **User Workspace (`WorkspaceProfile`):** Layered personal preferences (`Company Default -> Division -> Estimator`) controlling grid layouts, hotkeys, conditional alerts, and saved views.
3. **AI Proposes; Humans Approve:** AI never silently mutates published kits, active rates, formulas, or submitted bids. Every AI write is a reviewable `DiffSet` or dismissible `EstimateAssistRun` suggestion with provenance.
4. **Deterministic Math Only (No Floats, No Cents-Only Rates):** All rates, quantities, waste factors, and production math use Ruby `BigDecimal` and Postgres `NUMERIC(18,4)`. Rounding to `NUMERIC(18,2)` occurs strictly at declared rollup boundaries.
5. **Single Authoritative Calc Engine:** 100% of cost math runs in Ruby (`Calc::Engine`). No JS/WASM duplicate math engine in MVP.
6. **Estimate Immutability & Lineage:** A submitted `BidRevision` must reproduce its exact numbers years later, independent of future kit changes. Every rate cell exposes its resolved lineage (`Activity Override -> Bid Override -> Pinned KitRevision -> System Default`).
7. **Omarchy Ethos:** One coherent Rails 8 deployable, zero unnecessary infrastructure (no Redis, no microservices, no separate vector DB in MVP), real escape hatches (CSV/JSON import-export, kit forking, local overrides).

---

## 2. User Personas & Locked MVP Wedge

- **Primary Vertical Wedge (Locked):** Mid-size Heavy Civil, Sitework, Underground Utilities, and DOT Highway contractors (5–40 estimators).
- **Seed Default Civil Kit (Locked):** Synthetic heavy-civil assemblies (mass excavation, 18"/24" RCP storm drain, 6" concrete curb & gutter, asphalt paving, aggregate base, traffic control/mobilization).
- **Personas:**
  - **Lead Estimator:** Owns bid strategy, indirects/spreads, markups, bonds, closeout summary, proposal freeze.
  - **Detail Estimator:** Builds activities, crews, production rates, assemblies, sub/supplier quote comparisons.
  - **Estimating Admin:** Governs `KitRevision`s, approves/rolls back AI and human `KitChangeProposal`s.
  - **Executive / Auditor:** Read-only bid list, margin summaries, immutable revision & approval audit trails.
  - **Ops / PM (Phase 2):** Receives frozen winning budget CSV/JSON export stub in MVP.

---

## 3. Domain Model (Heavy-Civil Complete)

```text
Tenant (Company)
  |-- WorkspaceProfile (scope: company | division | user; JSONB validated schema; personal grid views, hotkeys, conditional highlights)
  |-- KitRevision (immutable once published; monotonic version int + snapshot JSONB + domain ops log)
  |     |-- CostCode (code, description, cost_class: labor|equipment|material|subcontract|trucking|other)
  |     |-- Resource (code, class, unit, base_rate NUMERIC(18,4), operating_rate, ownership_rate, standby_rate, burden_group_id)
  |     |-- BurdenTable (payroll_tax_pct, workers_comp_pct, union_fringe_per_hr, ot_multiplier: 1.5, dt_multiplier: 2.0)
  |     |-- ShiftCalendar (default_shift_hrs: 8 or 10, st_hrs_per_shift, ot_hrs_per_shift, days_per_week)
  |     |-- Crew (code, description, default_shift_calendar_id, CrewMembers[resource_id, qty, utilization_factor])
  |     |-- Assembly (tree of ActivityTemplates + ResourceTemplates + parametric qty formulas)
  |     |-- FormulaRule (safe AST expression for Markups, Escalation, Bond tiers, Sales Tax)
  |     `-- ProposalTemplate (versioned HTML/Liquid template for branded PDF output)
  |
  |-- Bid
  |     `-- BidRevision (status: draft | submitted | awarded | archived; pinned to kit_revision_id)
  |           |-- BidItem (owner_item_no, description, qty NUMERIC(18,4), unit, item_type: direct | indirect | alternate)
  |           |     `-- Activity (description, qty, unit, calc_mode: production | fixed_hours | direct_qty,
  |           |                   production_rate, production_unit: units_per_hr | units_per_day | hrs_per_unit,
  |           |                   shift_calendar_id, crew_id, assembled_from_id)
  |           |           `-- ActivityResource (resource_id, qty_or_hrs, rate_override, waste_pct, rate_source_lineage)
  |           |-- SpreadAllocation (distributes indirect/general-condition BidItems across direct BidItems: pro_rata_cost | pro_rata_labor | custom_pct | lump)
  |           |-- QuotePackage / Quote (vendor_name, scope_links, amount, status: invited|received|awarded|rejected, attachment, replaces_self_perform: bool)
  |           |-- BidSummary (direct_cost, indirect_cost, markup_total, bond_cost, tax_cost, unbalanced_adjustments, total_bid_price, margin_pct; proposal_inclusions/exclusions/clarifications from Assist)
  |           `-- ProposalArtifact (frozen PDF + data snapshot)
  |
  |-- KitChangeProposal (author: user | ai_agent, status: open|approved|rejected|reverted, base_kit_revision_id)
  |     `-- DiffSet (ordered list of typed Domain Ops + before/after human-readable preview)
  `-- EstimateAssistRun (bound to bid_revision_id; type: draft_from_similar | outlier_scan | quote_parse | proposal_prose; outputs structured suggestions)
```

### Core Math & Domain Invariants
1. **Production-Driven Costing:**
   - Given `Activity.qty`, `production_rate`, and `ShiftCalendar`, compute exact `duration_hours` (split into Straight Time and Overtime hours automatically when shift > 8 hrs).
   - Crew resources multiply `duration_hours * member_qty * utilization_factor * burdened_rate`.
   - Equipment supports `ownership_rate + operating_rate` (or `standby_rate` when flagged).
2. **Rate Resolution Lineage:** Every `ActivityResource` resolves rate via `activity_override -> bid_rate_override -> pinned KitRevision rate -> system_default` and returns its source badge to the grid.
3. **Assemblies Copy on Insert:** Expanding an assembly creates independent `Activity` and `ActivityResource` records with `assembled_from_id` retained for optional future diff-upgrades.
4. **Indirects, Markups, Bonds, Unbalancing:**
   - **Direct Cost** rolls up from `ActivityResource` -> `Activity` -> `BidItem`.
   - **Indirects** (mob, supervision, field office) can be priced as explicit BidItems OR spread proportionally across direct BidItems via `SpreadAllocation`.
   - **Markup & Bond Formulas** execute via a sandboxed math/AST evaluator (e.g., `Dentaku`) supporting tiered sliding-scale bond schedules (e.g., first $500k @ 1.2%, next $2M @ 0.85%) and circular bond-on-total-price convergence (deterministic algebraic solve, not brute-force loop).
   - **Bid Balancing:** Estimators can manually adjust `sold_unit_price` on any BidItem (unbalancing); the system tracks the variance against balanced price and enforces total bid integrity.

---

## 4. The Two-Tier AI & Omarchy Customization Layer

### Tier A: Company Kit Evolution (`KitChangeProposal` + `DiffSet`)
- **Domain Ops (not raw JSON patches):** `upsert_cost_code`, `update_resource_rate`, `upsert_crew`, `upsert_assembly`, `update_formula_rule`, `update_proposal_template`.
- **Governance (Locked for MVP):**
  - Human Admins may commit directly or open a proposal.
  - **AI Agents may ONLY open a `KitChangeProposal`**. Never auto-publish.
- **Review UX:** Domain-language side-by-side diff (e.g., *"EX-336 Excavator: operating rate $185.0000 -> $192.5000/hr — Source: AI scan of Q3 equipment invoices"*), partial op approval, rebase warning if `HEAD` moved, and one-click Revert (creates a new child `KitRevision` applying inverse ops).
- **Bid Pinning:** Open bids stay pinned to their `kit_revision_id`. Admins can trigger "Offer Kit Upgrade"; estimators preview the exact dollar impact per BidItem before accepting or declining.

### Tier B: Personal Workspace Evolution (`WorkspaceProfile`)
- Estimators can type natural-language workspace preferences into a command bar (e.g., *"Hide standby rate columns, group storm items by pipe size, highlight any activity where production is >15% off company kit default, and map Ctrl+D to duplicate activity"*).
- The AI outputs a validated **JSON Patch** against the user's `WorkspaceProfile` schema, previews the UI change, and applies it with instant rollback—zero source code modification, zero impact on other users.

### Tier C: Estimate Assist Runs (`EstimateAssistRun`)
- **Draft from Similar Jobs:** Tenant-scoped structured SQL + Postgres full-text search over past `BidRevision`s to propose activity/crew structures for new BidItems.
- **Pre-Bid Risk & Outlier Auditor:** Flags zero-dollar items, missing mob/demob, abnormal production rates vs. historical tenant averages, expired sub quotes, and extreme unbalanced spreads, linking directly to the offending rows.
- **Proposal Prose Generator:** Drafts tailored inclusions, exclusions, and clarifications from the frozen `BidRevision` scope.

---

## 5. Locked Tech Stack & Architecture

| Layer | Locked Choice | Notes |
|---|---|---|
| **Framework** | **Rails 8** (Ruby 3.3+, Kamal-ready) | Batteries included for auth, tenancy, audit, CRUD, and Turbo views. |
| **Database** | **PostgreSQL 16+** | `NUMERIC(18,4)` for rates/qty, `JSONB` for snapshots/profiles/diffs, full-text search (`pg_search` / `tsvector`). |
| **Background Jobs** | **Solid Queue** (Rails 8 default) | Database-backed jobs + recurring tasks via `config/recurring.yml`. Zero Redis. |
| **App UI** | **Hotwire (Turbo + Stimulus) + Tailwind CSS** | All navigation, kit management, diff reviews, quote logs, summary screens. |
| **Estimate Grid Island** | **Glide Data Grid (MIT)** wrapped in a single Stimulus controller | Canvas-rendered 60fps grid supporting 10k+ rows, keyboard navigation, copy/paste ranges, fill-down, frozen columns, and custom tree-indent rows (`BidItem -> Activity -> Resource`). |
| **Calc Engine** | **Pure Ruby `Calc::Engine` + `BigDecimal` + `Dentaku`** | Server-authoritative. Zero floating-point math. Zero `eval`. Batch-patch JSON API returns recalculated parent rollups in <50ms. |
| **PDF Proposals** | **HTML/CSS -> PDF via Grover/Ferrum (headless Chromium)** | Versioned Liquid/HTML templates in `KitRevision` for crisp, branded executive proposals. |
| **Auth & Security** | **Rails 8 Auth + MFA (ROTP/WebAuthn) for Admins** | RBAC: `owner`, `admin`, `estimator`, `viewer`. |
| **AI Layer** | **Pluggable Ruby LLM Client** (OpenAI/xAI/Anthropic compatible) | Strict tenant-scoped retrieval, structured JSON schema outputs, prompt/tool trace IDs logged (no secrets). |
| **File Storage** | **Active Storage** (local disk in dev, S3-compatible in prod) | Signed URLs only; never public buckets. |

---

## 6. Multi-Tenancy & Security (MVP Bar)

- **Row-Level Tenancy:** Every business table has a non-null `tenant_id` indexed as the leading key on composite indexes.
- **Enforcement:** Mandatory `Current.tenant` scoping in application models + automated tenancy isolation tests on every controller, background job, and AI retrieval query. See [company isolation and recovery](TENANCY.md) for transaction-bound PostgreSQL policies, runtime grants, and the future Project and WorkScope boundary.
- **Audit Log:** Immutable `AuditEvent` records for kit publishes, diff approvals/reverts, bid freezes/submissions, and exports.

---

## 7. Phased Build Milestones (Sequential Execution Plan)

### Milestone 0 — Repo Scaffold, Guardrails & Golden Fixtures
- Initialize Rails 8 + Postgres 16 + Tailwind + Solid Queue + Vite/esbuild (for the Glide Data Grid island) + RSpec/Minitest.
- Create `AGENTS.md` (from Section 9), `docs/STATE.md`, and `docs/DECISIONS.md`.
- Build `spec/fixtures/golden_estimates/` containing 3 hand-verified heavy-civil estimates (e.g., DOT Culvert & Storm Drain, Mass Earthwork with Haul Spread, Curb/Gutter & Paving) with exact expected `BigDecimal` direct costs, OT burdens, indirect spreads, tiered bond, and total bid prices.

### Milestone 1 — Tenancy, Auth & The Living Kit Core
- Implement `Tenant`, `User`, RBAC, `Current.tenant`, and Audit logging.
- Add `Tenant.agent_connector_enabled` (boolean, default `false`) and the `AgentToken` model/migration (scoped, revocable tokens tied to `tenant_id`, `created_by_user_id`, and permission scopes) so the security spine exists from day one — connector remains off; no MCP endpoint until Milestone 5.
- Implement `KitRevision`, `CostCode`, `Resource`, `BurdenTable`, `ShiftCalendar`, `Crew`, `Assembly`, `FormulaRule`, `ProposalTemplate`.
- Seed the **Default Civil Kit** (synthetic heavy-civil assemblies).
- Implement `KitChangeProposal`, typed `DiffSet` domain ops, domain-language diff UI, approval, and inverse-op Revert.
- On `KitChangeProposal`: require `rationale` (text) and optional `evidence_refs` (JSONB linking past bid IDs, vendor quotes, or field notes). All rationale data is tenant-scoped.

### Milestone 2 — Deterministic `Calc::Engine` & Bid Data Model
- Implement `Bid`, `BidRevision`, `BidItem`, `Activity`, `ActivityResource`, `SpreadAllocation`, `BidSummary`.
- Decision-rationale columns (tenant-scoped; non-blocking capture UX when rates are overridden >10%):
  - `Activity` & `ActivityResource`: optional `rationale_note` (text), `rationale_tags` (JSONB array).
  - `BidSummary`: `strategy_notes` (text), `unbalance_rationale` (text) for executive pins / unbalanced adjustments; `proposal_inclusions` / `proposal_exclusions` / `proposal_clarifications` (text) draft fields from EstimateAssist ApplyProse (survive recalc; prefill Generate Proposal).
  - Lock `Quote.decision_reason` (text; required when rejecting a lower quote). **Shipped:** a minimal `quotes` table landed in M2 for the schema lock; **QuotePackage UX, PDF attachments, and award/replace-self-perform** ship in Milestone 4 (this does not defer the `decision_reason` column).
- Implement `Calc::Engine` (production math, ST/OT shift splits, equipment ownership+operating, rate lineage resolution, indirect spreads, Dentaku markup formulas, algebraic tiered bond solver, unbalanced bid tracking).
- **Gate:** 100% pass rate on all `golden_estimates` fixtures bit-for-bit before touching the UI grid.

### Milestone 3 — The Spreadsheet-Speed Grid Island & Bid Workflow
- Build the **Glide Data Grid** Stimulus island connected to `Bids::GridController` (JSON batch-patch API).
- Support hierarchical expand/collapse (`BidItem -> Activity -> Resource`), inline editing, keyboard navigation (Arrows, Tab, Enter, Esc), copy/paste, fill-down, assembly insertion, and rate-lineage visual indicators.
- Implement CSV import for owner BidItems, CSV export of estimate, Bid Summary screen, and immutable `BidRevision` freeze.

### Milestone 4 — Quotes, Branded Proposals & User Workspace Evolution
- Implement `QuotePackage` and `Quote` entry with PDF attachment and "award quote / replace self-perform" toggle; include `Quote.decision_reason` (required when rejecting a lower quote — locked in §10).
- Implement HTML->PDF Proposal generation from versioned `ProposalTemplate` + frozen `BidRevision`.
- Implement `WorkspaceProfile` (`Company -> Division -> User` inheritance) + natural-language command bar that outputs validated JSON Patches to customize grid columns, conditional highlights, and saved views.

### Milestone 5 — AI Assist Agents & Hardening
- Implement `EstimateAssistRun` via Solid Queue:
  1. **Outlier & Risk Auditor** (flags missing mob, zero-dollar items, production deviations vs. tenant history).
  2. **Draft from Similar Jobs** (tenant-scoped retrieval + suggested activity/crew insertion).
  3. **AI Kit Proposal Generator** (analyzes rate updates/CSV price sheets and opens reviewable `KitChangeProposal`s).
  4. **Proposal Prose Drafter** (generates inclusions/exclusions from bid scope).
- Ship the **opt-in Agent Connector** (`engines/agent_connector` or `app/services/agent_connector/`): MCP JSON-RPC 2.0 endpoint at `/api/v1/mcp`, Admin toggle for `Tenant.agent_connector_enabled`, `AgentToken` mint/revoke UI, one-click Kill Switch, Read + Propose-Only tools only (never silent writes to published kits, submitted bids, or live rates), and automated cross-tenant + propose-only security tests.
- Add Postgres RLS policies, cross-tenant security test suite, and performance benchmark on a 10,000-line synthetic bid.

---

## 8. Out of Scope for MVP (Do Not Build Yet)
- Digital PDF/CAD takeoff viewer (Phase 1)
- ERP / accounting integrations (Vista, Spectrum, QuickBooks) (Phase 2)
- Post-award job cost actuals / change orders / field productivity sync (Phase 2)
- Mobile native apps & offline mode (Phase 3)
- Kit marketplace (Phase 3)

---

## 9. Grok Build Autonomous Execution Protocol (`AGENTS.md` Rules)

1. **State Continuity:** At the start of every session, read `docs/ARCHITECTURE.md` and `docs/STATE.md`. At the end of every milestone or PR, update `docs/STATE.md` with completed items, test output, and the next atomic task. Log any architectural tradeoffs in `docs/DECISIONS.md`.
2. **Branch & Worktree Discipline:** Never commit directly to `main`. Use feature branches (`feat/m<n>-<slug>`). Parallel subagents working in worktrees must never modify `Calc::Engine` and `db/schema.rb` concurrently without sequential rebase.
3. **Math & Security Gates (Hard Fail):**
   - Reject any PR using Ruby `Float` or JS `number` for money, rates, or quantities.
   - Reject any PR using `eval` or `instance_eval` for user/AI formulas.
   - Reject any query on a tenant-scoped model that bypasses `Current.tenant`.
4. **Testing Requirement:** Every milestone must ship with passing automated tests (`bundle exec rspec` / `bin/rails test` + JS grid unit tests). `golden_estimates` must pass on every single commit.
5. **Retry Cap:** If a test or build error persists after **3 targeted fix attempts**, stop, document the exact failure trace and root-cause hypothesis in `docs/STATE.md`, and flag for human/Architect review.
6. **Start Now:** Create `docs/ARCHITECTURE.md`, `AGENTS.md`, `docs/STATE.md`, and `docs/DECISIONS.md`, then begin **Milestone 0**.

---

## 10. Addendum — Future-Proofing Layer (Opt-In Agent Connector & Decision Rationale)

**Source:** Architect addendum `living-estimate-addendum-agent-connector.md` (2026-12-14).  
**Constraint:** Do not break any existing Milestone 0–2 invariants (BigDecimal-only math, single `Calc::Engine`, AI proposes / humans approve, tenancy, golden fixtures).

### 10.1 Strategic Context

Because AI models and external autonomous agents are evolving rapidly—while construction contractors remain cautious about trust and security—**Living Estimate** must be built as a **future-ready System of Action** that:

1. Captures the **"why" (estimator judgment & rationale)** alongside the numbers, creating a compounding, tenant-private memory no foundation model can replicate.
2. Exposes an **opt-in, plugin-style Agent Connector (MCP / Agent API)** that is **disabled by default** per tenant. Contractors can turn it on whenever they are ready to connect external agents (Claude, Grok, Gemini, voice agents, or in-house bots) without any core rewrite.

### 10.2 Feature Addition A: Decision-Rationale & Context Capture ("The Why")

Bake lightweight, structured rationale capture into the Milestone 1 & 2 schema so every judgment call is preserved for future AI learning and bid-day audits:

- **Schema additions:**
  - `Activity` & `ActivityResource`: optional `rationale_note` (text) and `rationale_tags` (JSONB array, e.g. `["wet_soil", "tight_access", "night_work", "union_rule"]`) — triggered automatically when a user overrides a production rate or kit rate by >10% (non-blocking inline prompt).
  - `Quote`: `decision_reason` (text, e.g. *"Excluded low bidder — missing traffic control & bonding"*) required when rejecting a lower quote in favor of a higher one.
  - `BidSummary`: `strategy_notes` (text) and `unbalance_rationale` (text) on manual executive pins / unbalanced adjustments; Assist prose draft fields (`proposal_*`) prefill branded proposals.
  - `KitChangeProposal`: require `rationale` (text) and optional `evidence_refs` (JSONB linking to past bid IDs, vendor quotes, or field notes).
- **Privacy & tenancy:** All rationale data is strictly tenant-scoped (`tenant_id`) and never leaves the tenant boundary.

### 10.3 Feature Addition B: Opt-In External Agent Connector (MCP Plugin Architecture)

Design the external agent interface as a **modular, feature-flagged Rails Engine / Plugin** (`engines/agent_connector` or `app/services/agent_connector/`) that wraps existing domain services—never duplicating business logic or math.

**Core design rules (non-negotiable):**

1. **Disabled by default (trust-first):**
   - `Tenant.agent_connector_enabled` (boolean, default: `false`).
   - Only `owner` or `admin` roles (with MFA) can toggle it on, generate scoped API/MCP tokens, or revoke access instantly with a single Kill Switch.
2. **Propose-only sandbox (zero silent writes):**
   - External agents connecting via MCP/JSON-RPC **never** write directly to published `KitRevision`s, submitted `BidRevision`s, or live rates.
   - **Read tools:** `get_kit_summary`, `search_past_bids`, `get_bid_structure`, `run_calc_preview` (dry-run via `Calc::Engine`).
   - **Write tools (propose-only):** `propose_kit_diff` (creates an `open` `KitChangeProposal`), `create_estimate_assist_suggestions` (creates a reviewable `EstimateAssistRun`), `propose_workspace_patch` (creates a previewable `WorkspaceProfile` JSON Patch).
3. **Full accountability & audit trail:**
   - Every external agent request authenticates with a scoped, revocable `AgentToken` (tied to `tenant_id`, `created_by_user_id`, and explicit permission scopes such as `read:bids`, `propose:kit`).
   - Every tool call logs an immutable `AuditEvent` recording `agent_token_id`, `tool_name`, `payload_summary`, and `resulting_proposal_id`.
4. **Protocol:** Clean **Model Context Protocol (MCP)** JSON-RPC 2.0 endpoint (`/api/v1/mcp`) backed by existing `DiffSet` domain ops and `Calc::Engine`. Keep the transport thin so new protocols can be added later without touching core services.

### 10.4 Milestone Integration (Do Not Delay MVP Core)

- **Milestones 1 & 2:** Rationale columns + `Tenant.agent_connector_enabled` + `AgentToken` model (security spine). No MCP HTTP surface yet.
- **Milestone 5:** Ship `/api/v1/mcp`, Admin toggle/token UI, Kill Switch, and automated cross-tenant + propose-only security tests.
