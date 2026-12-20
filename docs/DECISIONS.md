# Architectural Decisions

## M6.4 — Single-user source installation

Choose WSL2 with a dedicated Debian 13 user environment for the Windows 11 x64 pilot. Native packaging needs Windows Ruby extensions, PostgreSQL service lifecycle management and a separate browser build path. Compose gives repeatable isolation but adds a daemon, volume management and desktop runtime licensing checks. The existing Kamal image lacks Chromium and removes the Node runtime used by Grover. Leave that deployment path separate. WSL2 lets us use Linux packages and run the existing Rails process with Solid Queue under Puma. No required paid API, Docker, hosted component, analytics or AI service. Network access is required for installation and updates.

Use a licensed Windows installation with WSL permitted under the applicable Microsoft terms. WSL2 and Debian require no additional subscription. Debian packages retain their individual licenses including GPL tools. PostgreSQL uses the PostgreSQL License, Ruby the Ruby or BSD terms, Rails and Node MIT terms with bundled notices, Chromium BSD-style and third-party terms, and Puppeteer Core Apache-2.0. Install from upstream repositories. Retain notices and review source distribution obligations before redistributing binaries. This release provides scripts and source only.

Separate immutable release folders from private pilot state. Use PostgreSQL 17 over a user-only Unix socket with SCRAM and generated credentials. Separate the cluster administrator, primary migration owner, secondary database login, short-lived setup login and restricted web login. The setup login gets explicit inserts and sequences for company and owner creation, runs with the same bound tenant transaction and production role verifier, then is dropped. The normal runtime cannot create either record. Reapply db/runtime.sql after preparation and restore. Active Storage touches proposal_artifacts.updated_at when attaching the PDF, so grant only that column for updates and test that rendered_html remains protected. Keep demonstration tasks disabled in production.

Stop Puma and its workers before snapshotting all four databases, uploads and the signing secret. Read back each dump and hash the files before publishing the directory. Restore with new database passwords and original signing key into a new private cluster. Archives are sensitive and must be trusted. A single OS user owns the entire installation. Neither the database grants nor checksums protect against compromise of that user. The console setup avoids an unauthenticated bootstrap route. The browser uses the existing grid and compiled CSS, omitting raw Tailwind imports that caused production asset 404s.


Log tradeoffs and locked choices made during build. Newest first.

---

## M6.3 — Bind company access to a database transaction

Use primary PostgreSQL structure dumps, forced row policies and paired tenant foreign keys alongside Rails scopes. Preserve Ruby schema files for Solid Queue, Cache and Cable. Record the historical policy migration independently of mutable application code so a clean migration replay works. Never silently remove policies on rollback. Apply explicit runtime privileges separately since structure dumps omit deployment-specific grants. The container cannot migrate on web startup. No production demo seeds.

Resolve a single routing ID through exact owner functions, then authenticate within a transaction bound to both company and PostgreSQL transaction ID. This adds an assigned transaction ID to reads and holds a connection through rendering. Measure pool occupancy, long requests and transaction churn before scaling. Scope a background job before fetching records and recheck permissions. Savepoints roll back failed tools, partial approvals and analyzer writes. File metadata has explicit ownership, with generated foreign keys for the two supported attachment parents. Unknown file ownership stops migration.

Validate raw numbers before Active Record coercion. Retain the existing numeric scales, BigDecimal math and financial rounding boundaries. Approval indices must be canonical and an empty form selection cannot authorize all operations. Pin transitive minimatch 11.0.17 after Yarn reported denial-of-service advisories on 9.0.9. Linaria requests major 9 so Yarn issues a resolution warning. Builds, browser tests and audit passed on Node 22. Revisit the override when Linaria supports the patched range.

Defer lifecycle changes and canonical identities. Separate immutable snapshots, submission and owner award in the next contract. Use stable tenant-keyed Project and WorkScope records with explicit historical mappings later. See [recovery and lifecycle design](TENANCY.md).

## 2026-12-16 — Post-M5: Hub Assist direct links

**Decision:** Keep the Assist index as step 3 and add steps 3a–3d for the four completed Assist run types. For each type, select the newest completed run on the selected demo revision with the corresponding walkthrough suggestion; omit unavailable links.

**Why:** Removes demo navigation guesswork without changing run creation, suggestion application, permissions, calculation or golden fixtures.

**Consequence:** Dashboard links are read-only navigation, scoped to the demo tenant and revision; the index remains available after dismissal or when a run is missing. WebAuthn remains deferred.

---

## 2026-12-15 — Post-M5: Duplicate activity toolbar button

**Decision:** Next slice after company/division WorkspaceProfile seed is a **Duplicate activity** toolbar button next to Insert assembly. Calls the existing duplicate API / selection helper (same path as Ctrl+D); still gated on workspace hotkey mapping + selection + non-frozen.

**Why:** DEMO step 0b led with Ctrl+D, but the toolbar only exposed Insert assembly — demos had to discover a hotkey. Highest remaining grid walkthrough reliability polish after Workspace layers (#64); ranks above Hub Assist multi-link (estimator UX vs meta links). No Calc/golden/WebAuthn.

**Consequence:** DEMO step 0b; Stimulus `duplicateActivity` → `__bidGridDuplicateActivity`.

---

## 2026-12-15 — Post-M5: Seed Company/Division WorkspaceProfile layers

**Decision:** Next slice after duration_hours is seed **company** + **highway division** WorkspaceProfiles alongside the estimator user layer — company owns `hidden_columns` (standby), division owns `conditional_highlights` (prod >10% off kit), user keeps `hotkeys` (Ctrl+D). Workspace show lists active layers and links `?division_key=highway`.

**Why:** Architecture already defines Company → Division → User; demo only seeded user, so inheritance was invisible. Highest demo polish after Duration hrs without Calc/golden/WebAuthn. Division highlights stay off the default grid until the highway link is used.

**Consequence:** DEMO step 0; re-seed fills blank keys only (estimator edits survive). Legacy user profiles that still hold hide/highlight keys remain valid overlays.

---

## 2026-12-15 — Post-M5: Editable duration_hours grid column

**Decision:** Next slice after hub DiffSet dual-link is expose **`duration_hours` (Duration hrs)** as an editable activity column. Calc `fixed_hours` already reads it; BatchPatch/COLUMNS/grid did not.

**Why:** Same backend-ready / UI dead-end class as Util/Waste / use_standby. DEMO-Z$ and fuel-standby rows are `fixed_hours` — estimators could not demo duration scaling from the grid. No Calc formula or golden expected-value changes; WebAuthn deferred.

**Consequence:** DEMO step 0b; doubling Duration hrs doubles equipment extended cost on fixed_hours activities.

---

## 2026-12-15 — Post-M5: Hub DiffSet dual-link (rebase + partial approve)

**Decision:** Next slice after rationale_tags is split Dashboard DiffSet hub into **2** (EX-336 rebase banner) and **2b** (quote_parse multi-op DZ-01/TRK-01 → Approve selected).

**Why:** Hub step 2 previously linked only EX-336 while DEMO also demos partial approve on the multi-op proposal — demos still hunted Assist → Open KitChangeProposal. Pure demo polish; no Calc/golden/WebAuthn.

**Consequence:** `Demo::WalkthroughHub` resolves both open proposals by title; DEMO steps 2 / 2b.

---

## 2026-12-15 — Post-M5: Rate-override rationale_tags capture

**Decision:** Next slice after DiffSet rebase seed is complete Architecture §10.2 **rationale_tags** on rate overrides — BatchPatch/EDITABLE/COLUMNS + grid Tags column; >10% override prompt offers optional note then optional comma-separated tags (`wet_soil`, `tight_access`, …). Skip prompt when note **or** tags already present.

**Why:** Schema + ApplySimilar already wrote tags; grid only captured `rationale_note`. Ranks above hub quote_parse dual-link (domain “why” vs meta links). No Calc/golden/WebAuthn.

**Consequence:** DEMO step 0b; tags normalize to lowercase snake tokens.

---

## 2026-12-15 — Post-M5: Seed DiffSet rebase warning (EX-336 behind HEAD)

**Decision:** Next slice after sign-in personas is seed the open EX-336 DiffSet **behind published HEAD** so the amber rebase banner demos one-click. Open proposal is created before the kit-upgrade EX-336 HEAD bump; legacy seeds that opened after the bump get a lasting **DZ-01** HEAD bump (`REBASE_BUMP_TITLE`) so EX-336 DiffSet content stays intact.

**Why:** Architecture Tier A + DEMO step 2 already advertise the banner; UI existed but seed always based the open proposal on current HEAD. No Calc/golden/WebAuthn.

**Consequence:** DEMO step 2 + hub DiffSet hint; re-seed is idempotent (approved rebase bump, open count unchanged).

---

## 2026-12-15 — Post-M5: Demo sign-in persona quick-fills

**Decision:** Next slice after Dashboard walkthrough hub is **persona quick-fill links** on `/session/new` when `demo-civil` exists — Estimator / Admin / Viewer prefill `tenant_slug` + email; shared password shown for paste.

**Why:** Hub removes post-login hunting; first-mile still required typing slug/email/password from DEMO.md. Highest remaining demo friction without Calc/golden or WebAuthn risk. Hidden when demo tenant absent.

**Consequence:** `Demo::SignInPersonas` + session form strip; DEMO Sign-in section updated.

---

## 2026-12-15 — Post-M5: Dashboard demo walkthrough hub

**Decision:** Next slice after zero_dollar Assist seed is a **Demo walkthrough** section on the Dashboard for `demo-civil` — numbered deep-links matching `docs/DEMO.md` (workspace, grid, kit upgrade, DiffSet, Assist, quotes, summary, Audit for admins, viewer hint).

**Why:** Seed prints URLs to stdout; demos still hunted paths after sign-in. Hub ranks above WebAuthn as pure demo polish with no Calc/golden risk. Hidden for non-demo tenants.

**Consequence:** `Demo::WalkthroughHub` + root Dashboard; `demo:seed` prints `dashboard: /`.

---

## 2026-12-15 — Post-M5: Demo seed zero_dollar Assist item

**Decision:** Next slice after Util/Waste grid columns is seed a **$0 direct BidItem** (`DEMO-Z$`) with an activity (no resources) so OutlierAuditor flags `zero_dollar_item` and Open-in-grid is one-click. Position first so pro_rata spread remainder stays on haul directs.

**Why:** Auditor + Open-in-grid already work; demo outlier seed never produced a $0 direct. Ranks above Dashboard hub (domain Assist gap vs meta links). No Calc formula / golden fixture edits; WebAuthn deferred.

**Consequence:** DEMO step 3; re-seed recreates outlier_scan when the suggestion was missing.

---

## 2026-12-15 — Post-M5: Editable utilization_factor + waste_pct grid columns

**Decision:** Next slice after winning-budget CSV enrichment is expose **`utilization_factor` (Util) and `waste_pct` (Waste %)** as editable grid columns on resource rows. BatchPatch + Calc already consume them; COLUMNS / BidGridApp did not.

**Why:** Same backend-ready / UI dead-end class as use_standby (#53). Estimators could not demo crew utilization or material waste from the grid. No Calc formula or golden expected-value changes.

**Consequence:** DEMO step 0b; halving Util halves equipment extended cost via existing Calc path.

---

## 2026-12-15 — Post-M5: Winning-budget CSV enrichment

**Decision:** Next slice after Assist rate-sheet sample is enrich **`Bids::CsvExporter`** to Ops/PM parity with JSON (#46): `export_kind` / `winning_budget` meta, summary totals, and per-item `spread_allocation` / sold / balanced columns; rename frozen download to “Export winning budget CSV”.

**Why:** Architecture §2 asks for frozen winning-budget CSV/**JSON**; JSON landed, CSV stayed a thin hierarchy dump. Completes the Ops escape hatch without Calc/golden or WebAuthn risk.

**Consequence:** DEMO step 5 exports both formats; draft filenames stay `*-estimate.csv`.

---

## 2026-12-15 — Post-M5: Assist sample rate-sheet CSV download

**Decision:** Next slice after use_standby grid column is **Download sample rate sheet** on the Assist quote_parse form — serve existing `demo_rate_sheet.csv` (DZ-01/TRK-01) via `GET …/estimate_assist_runs/sample_rate_sheet`.

**Why:** Same dead end as owner BidItems before #51: fixture + seed exist, but live CSV upload still required hand-crafting headers. Completes the quote_parse walkthrough without Calc/golden or WebAuthn risk.

**Consequence:** DEMO step 3; demos can re-run Parse without hunting the fixture path.

---

## 2026-12-15 — Post-M5: Editable use_standby grid column

**Decision:** Next slice after Executive viewer seed is expose **`use_standby` as an editable boolean column** on equipment resource rows (Architecture §3 standby path). BatchPatch + serializer already supported it; COLUMNS / BidGridApp did not.

**Why:** Haul_spread demo seeds fuel-truck standby with `use_standby: true`, but the grid could not show or toggle the flag — same backend-ready / UI dead-end class as sold prices / spreads. No Calc formula or golden expected-value changes.

**Consequence:** DEMO step 0b; Glide Boolean cell; effective Rate column follows standby when checked.

---

## 2026-12-15 — Post-M5: Seed Executive viewer login

**Decision:** Next slice after sample owner BidItems CSV is seed **`viewer@demo-civil.local`** (role `viewer`) in `Seeds::DemoWorkspace` so the Architecture Executive/Auditor persona can walk read-only bids + margin summaries without an estimator account.

**Why:** Roles already included `viewer`; writers gate mutations; DEMO only listed admin + estimator. Completes the Executive wedge after #48 margins / #47 Audit (Audit remains admin-only). No Calc/golden or WebAuthn risk.

**Consequence:** DEMO credentials + step 7; re-seed is idempotent.

---

## 2026-12-15 — Post-M5: Sample owner BidItems CSV download

**Decision:** Next slice after Bid Summary spreads is a **Download sample CSV** next to Import owner BidItems — static fixture `demo_owner_bid_items.csv` (alternate curb/striping rows) served via `GET …/sample_owner_items`.

**Why:** Architecture M3 CSV import was live but demos still had to hand-craft headers; only rate-sheet/PDF fixtures existed. Alternates keep import from mutating the haul_spread direct totals. No Calc/golden or WebAuthn risk.

**Consequence:** DEMO step 0b; import of the sample adds two `alternate` BidItems.

---

## 2026-12-15 — Post-M5: Bid Summary spread allocations

**Decision:** Next slice after DiffSet side-by-side is **surface indirect → direct spread allocations** on Bid Summary (method + source indirects + per-direct Direct / Spread / Rolled base), with matching read-only grid **Spread** column and JSON export fields. Display existing Calc decimals as strings — do not change `allocate_spreads!` or goldens.

**Why:** Demo golden `mass_earthwork_haul_spread` and Architecture §3/§7 center on spreads; Summary only showed lump Indirect. Same “backend ready, UI dead end” class as sold prices. Highest remaining demo polish without Calc/golden or WebAuthn risk.

**Consequence:** Summary walkthrough step 5 shows haul/traffic/fuel absorption; grid Spread column + winning-budget JSON carry the same strings.

---

## 2026-12-15 — Post-M5: DiffSet side-by-side domain diff

**Decision:** Next slice after bid list margins is **domain-language side-by-side Before/After** on `KitChangeProposal` show via `Kits::DiffSet.side_by_side` (Architecture Tier A Review UX). Keep string `preview` for audits.

**Why:** Partial approve (#45) + quote_parse multi-op seed made DiffSet demos live, but review was still a single-line list. Side-by-side matches Architecture copy without Calc/golden or WebAuthn risk.

**Consequence:** Proposal show renders Field / Before / After tables; multi-op checkboxes wrap each op card.

---

## 2026-12-15 — Post-M5: Bid list margin summaries

**Decision:** Next slice after AuditEvent viewer is **total + margin on the Bids index** from each bid’s latest `BidSummary` (Architecture Executive “read-only bid list, margin summaries”).

**Why:** Audit trails landed; bid list still showed only name/status. Closes the Executive persona MVP wedge without Calc/golden or WebAuthn risk.

**Consequence:** `/bids` table shows Total and Margin %; DEMO step 7.

---

## 2026-12-15 — Post-M5: Admin AuditEvent viewer

**Decision:** Next slice after winning-budget JSON export is a **read-only admin Audit trail** (`/audit_events`) listing recent immutable `AuditEvent`s with action filter + detail payload view.

**Why:** Architecture Executive/Auditor persona needs revision & approval audit trails; events were write-only. Highest remaining demo polish without Calc/golden or WebAuthn risk. Admin-only (owner/admin).

**Consequence:** Admin nav **Audit** → filter freezes / DiffSet / exports; demo walkthrough step 6.

---

## 2026-12-15 — Post-M5: Frozen winning-budget JSON export stub

**Decision:** Next slice after DiffSet partial approve is **`Bids::JsonExporter`** + `GET …/export_json` — Architecture Ops/PM “frozen winning budget CSV/JSON export stub.” Draft exports as `estimate_snapshot`; frozen exports as `winning_budget`. String decimals only.

**Why:** CSV export already existed; JSON was the missing half of the escape hatch. Clean demo after freeze→proposal without Calc/golden or WebAuthn risk.

**Consequence:** Revision show links “Export JSON snapshot” / “Export winning budget JSON”; audit `bid_revision.json_exported`.

---

## 2026-12-15 — Post-M5: DiffSet partial op approval

**Decision:** Next slice after command-bar rollback is **partial DiffSet approval** — multi-op proposals show per-op checkboxes; approving a subset publishes only those ops, records skipped ops in `evidence_refs`, and narrows `diff_set` so Revert matches what published.

**Why:** Architecture Tier A lists partial op approval; quote_parse seed (#43) opened a multi-op DZ-01/TRK-01 proposal so the UX is demoable. No Calc/golden or WebAuthn risk.

**Consequence:** Admin opens multi-op proposal → uncheck ops → Approve selected. Single-op proposals keep one-click Approve.

---

## 2026-12-15 — Post-M5: Command-bar preview + instant rollback

**Decision:** Next slice after quote_parse seed is **true command-bar preview** (stash validated patches in session) → **Apply** / **Discard**, plus **Undo last apply** restoring a session snapshot of prior user `WorkspaceProfile.settings`.

**Why:** Architecture Tier B promises preview + instant rollback; the button said “Preview & apply” but applied immediately with no undo. After prefs are seeded (#41), live command-bar demos still felt broken vs Architecture copy. No Calc/golden or WebAuthn risk.

**Consequence:** Workspace → Preview → Apply (or Discard); Undo restores prior prefs for the last apply in-session.

---

## 2026-12-15 — Post-M5: Demo seed quote_parse Assist (multi-op KitChangeProposal)

**Decision:** Next slice after unbalance rationale prompt is **seed a completed `quote_parse` Assist run** from `demo_rate_sheet.csv` (DZ-01 + TRK-01 operating rates) that opens a **multi-op** `KitChangeProposal` and leaves it `open` (do not approve).

**Why:** Last Assist `run_type` with working UI/service but no demo seed or specs; CSV upload was a demo dead end. Non-EX-336 codes keep the single-op DiffSet proposal distinct and soft-unlock a later partial-approve slice. No Calc/golden or WebAuthn risk.

**Consequence:** `demo:seed` prints Assist + multi-op proposal links; re-seed is idempotent when the proposal stays open.

---

## 2026-12-15 — Post-M5: Unbalance rationale prompt on sold >10% off balanced

**Decision:** Next slice after workspace prefs seed is **non-blocking `BidSummary.unbalance_rationale` capture** when grid patches set `sold_unit_price` more than **10%** off `balanced_unit_price` (same bar as rate overrides / extreme_unbalanced), if summary rationale is blank. BatchPatch accepts `bid_summary` / `unbalance_rationale` follow-up patches.

**Why:** Architecture §10.2 pins unbalance rationale on BidSummary for unbalanced adjustments; sold edits were silent while rate overrides already prompted. Closes the sold → rationale loop without Calc/golden or WebAuthn risk.

**Consequence:** Editing Sold $/u >10% off balanced queues one optional prompt per batch; Cancel keeps the sold price. Demo seed still pre-fills summary notes so the summary walkthrough stays one-click.

---

## 2026-12-15 — Post-M5: Demo seed estimator hide-standby + production highlights

**Decision:** Next slice after Ctrl+D hotkeys is **seed estimator `hidden_columns` / `conditional_highlights`** (standby hidden; production >15% off kit) alongside the existing ctrl+d mapping so DEMO step 0 is visible without typing.

**Why:** Grid already honors those prefs (#30/#34); demos still required the command bar. Fill blanks only. WebAuthn still deferred.

**Consequence:** Sign in as estimator → open grid with standby hidden and production highlights active out of the box.

---

## 2026-12-15 — Post-M5: Grid hotkeys Ctrl+D → duplicate activity

**Decision:** Next slice after extreme_unbalanced is **honor workspace `hotkeys`** — expose them on grid JSON, wire Ctrl/Cmd+D when mapped to `duplicate`, and add `Bids::ActivityDuplicator` (+ grid POST). Demo seeds estimator `ctrl+d → duplicate`.

**Why:** Command bar already persisted hotkeys; Architecture Tier B example advertises Ctrl+D. Same prefs-not-honored pattern as hidden_columns/highlights. No Calc/golden changes. WebAuthn still deferred.

**Consequence:** Select an activity (or resource) row → Ctrl+D duplicates it under the same BidItem and recalculates. Unmapped hotkeys are ignored (status hint).

---

## 2026-12-15 — Post-M5: OutlierAuditor extreme_unbalanced flag

**Decision:** Next slice after sold/balanced grid columns is **`extreme_unbalanced`** on OutlierAuditor when `|sold − balanced| / balanced > 10%` (same bar as rate-override rationale), with `bid_item_id` for Open-in-grid. Demo sold seed bumps to ~15% and runs before the outlier Assist seed.

**Why:** Architecture Tier C lists extreme unbalanced spreads; sold prices are now editable/seeded so the flag is demoable. No Calc/golden changes. WebAuthn still deferred.

**Consequence:** Assist outlier review shows extreme_unbalanced + Open in grid; re-seed refreshes the outlier run when the flag is missing.

---

## 2026-12-15 — Post-M5: Sold / balanced unit price on bid grid

**Decision:** Next slice after Assist Open-in-grid is **expose `sold_unit_price` (editable) and `balanced_unit_price` (read-only)** on the Glide bid grid, surface `unbalanced_adjustments` on the summary bar, and seed one demo sold override so unbalance is visible without typing.

**Why:** BatchPatch/Calc already track sold vs balanced; grid omitted the columns — same “backend ready, UI dead end” class as hidden_columns. Unlocks Architecture bid-balancing demos next to seeded strategy/unbalance notes. No Calc formula or golden expected-value changes.

**Consequence:** Estimators can unbalance from the grid; demo seed sets one `sold_unit_price` when blank. WebAuthn still deferred.

---

## 2026-12-15 — Post-M5: Assist outlier Open-in-grid deep-link

**Decision:** Next slice after summary notes seed is **link `zero_dollar_item` / `production_outlier` Assist suggestions** to the bid grid via `focus_activity_id` / `focus_bid_item_id` query params (select + scroll).

**Why:** Architecture Tier C asks for “linking directly to the offending rows.” Expired quotes already deep-link; demo outlier seed already surfaces production outliers with ids. Closes the Assist → grid jump without Calc/golden risk. WebAuthn still deferred.

**Consequence:** Assist show renders “Open in grid”; BidGridApp focuses the matching visible row once on load.

---

## 2026-12-15 — Post-M5: Demo seed BidSummary strategy / unbalance notes

**Decision:** Next slice after Assist expired_quote deep-link is **seed `strategy_notes` / `unbalance_rationale`** on the demo BidSummary so the summary walkthrough shows executive pins without typing.

**Why:** Editing UI already landed; demos still opened a blank notes form. Highest remaining demo polish without Calc/golden or WebAuthn risk. Fill blanks only so estimator edits survive re-seed.

**Consequence:** `demo:seed` prints when notes are seeded; summary page shows strategy + unbalance copy out of the box. WebAuthn still deferred.

---

## 2026-12-15 — Post-M5: Assist expired_quote deep-link to quote package

**Decision:** Next slice after production highlights is **link `expired_quote` Assist suggestions** to the QuotePackage (and quote show when `quote_id` present).

**Why:** Outlier seed already flags expired Peak Range, but Assist review still required hunting the package URL. Closes Architecture “linking directly to the offending rows” for expired subs without Calc risk. WebAuthn still deferred.

**Consequence:** Assist show renders “Open quote package” / “Open quote” for `expired_quote` codes.

---

## 2026-12-15 — Post-M5: Honor workspace production_rate highlights in grid

**Decision:** Next slice after expired outlier seed is **wire `conditional_highlights` (`pct_off_kit`)** into the bid grid so command-bar “highlight production >N% off company kit” is visible.

**Why:** Command bar already persisted highlights; grid ignored them (same gap as hidden_columns before #30). Kit baseline comes from the activity’s `assembled_from` assembly template production_rate. No Calc/golden changes.

**Consequence:** Grid JSON includes `conditional_highlights` + per-activity `kit_production_rate`; Glide tints Prod rate cells that exceed the threshold. Activities without assembly lineage are not highlighted for `pct_off_kit`.

---

## 2026-12-15 — Post-M5: Demo outlier seed includes expired_quote

**Decision:** After `valid_until` landed, refresh **demo `outlier_scan` seed** so a completed run includes `expired_quote` when Peak Range is expired (not only missing_mob/demob).

**Why:** #32 added expiry + auditor flag, but idempotent outlier seed returned the pre-#32 run without `expired_quote`. Demos of Assist risk would miss the new story until a manual re-run.

**Consequence:** Seed treats a completed outlier run as sufficient only when it has mob/demob **and** (if expired quotes exist) `expired_quote`. May create a second run once for existing demo tenants; still does not auto-apply.

---

## 2026-12-15 — Post-M5: Quote valid_until + expired outlier flag

**Decision:** Next slice after rate-override rationale is **`Quote.valid_until`** (date) plus OutlierAuditor **`expired_quote`** suggestions for received/invited quotes past that date — Architecture §4 Tier C / Pre-Bid Risk.

**Why:** Auditor already mentioned expired sub quotes but had no column. Demo Peak Range seeds as expired so award-above-low + risk scan share one story. No Calc/golden changes. WebAuthn still deferred.

**Consequence:** Package UI shows Valid until / Expired; form accepts optional date; seed sets Peak Range expired and Rocky Mountain future.

---

## 2026-12-15 — Post-M5: Non-blocking >10% rate override rationale prompt

**Decision:** Next slice after workspace grid columns is **non-blocking rationale capture** when grid patches change `production_rate` or resource rate fields by **>10%** vs the prior value — Architecture §10.2 lock.

**Why:** Columns/`rationale_note` already exist; demos and audits had no prompt when estimators overrode rates. Server emits `rationale_prompts` on BatchPatch; client optionally collects a note. Edit always persists (non-blocking). No Calc/golden changes.

**Consequence:** Empty cancel leaves the override saved without a note. Prompt skipped when prior value is zero/blank or rationale already present.

---

## 2026-12-15 — Post-M5: Honor workspace hidden_columns in bid grid

**Decision:** Next slice after Assist demo seeds is **wire `WorkspaceProfiles::Resolver` `hidden_columns` into `Bids::GridSerializer`** so command-bar prefs (e.g. Hide standby) actually change the Glide grid.

**Why:** Command bar already persisted `hidden_columns`, but the grid ignored them — DEMO workspace step was a dead end. Highest remaining demo polish without schema/WebAuthn/calc risk. `label` is never hidden.

**Consequence:** Grid JSON columns filter per Current.user resolved workspace; payload includes `hidden_columns` for transparency. No Current.user → all columns (seeds/specs).

---

## 2026-12-15 — Post-M5: Demo seed completed outlier_scan Assist run

**Decision:** Next slice after draft_from_similar seed is **seed a completed `outlier_scan` Assist run** with `missing_mob` / `missing_demob` suggestions ready (**do not** auto-apply — that would mutate the golden revision).

**Why:** Golden mass-earthwork demo has no mob/demob text, so ApplyOutlier is demoable after one click once a run exists. Same seed pattern as similar/prose without calc risk. WebAuthn still deferred.

**Consequence:** Seed prints the outlier Assist URL; Apply mob/demob stays estimator-driven. Idempotent by completed outlier run containing those codes.

---

## 2026-12-15 — Post-M5: Demo seed completed draft_from_similar Assist run

**Decision:** Next slice after quote PDF seed is **seed a completed `draft_from_similar` Assist run** (suggestions ready; **do not** auto-apply structure onto the golden revision).

**Why:** DEMO walkthrough step 3 still required a manual Assist click; prose is already pre-applied. Past I-70 bid exists for matches. Highest demo value among remaining in-scope options without touching Calc/goldens. Auto-apply would mutate golden totals — intentionally skipped.

**Consequence:** Seed prints the Assist run URL with Apply structure ready. Idempotent by completed `draft_from_similar` run on the demo revision. WebAuthn still deferred.

---

## 2026-12-15 — Post-M5: Demo seed quote PDF attachments + download

**Decision:** Next slice after second demo quote is **attach stub PDFs** to seeded Demo Haul Subquotes and add a **quote PDF download** action (mirroring proposal artifacts).

**Why:** Package table already shows a PDF column that stayed "—" after two-quote seed; demos of subcontractor comparison felt incomplete. Fixture attach is zero calc risk. Download closes the M4 attach→open loop that quote show only named.

**Consequence:** Re-seed attaches PDFs when missing (including awarded/rejected). `GET …/quotes/:id/download` serves the attachment. WebAuthn still deferred.

---

## 2026-12-15 — Post-M5: Demo seed second quote for award-above-low

**Decision:** Next slice after award `decision_reason` is **demo seed a second lower received quote** in “Demo Haul Subquotes” so award-above-low is walkthrough-ready without manual quote entry.

**Why:** #25 shipped the award-above-low gate, but the seed only had one received quote — demos could not show “why not the low bidder” without setup. Same pattern as seeding applied Assist prose after ApplyProse. WebAuthn stays deferred (heavier; TOTP already covers connector MFA). No Calc/golden changes.

**Consequence:** Package seeds two received quotes (low + high); awarding the high one in the UI requires a reason and auto-rejects the low. Idempotent by vendor name.

---

## 2026-12-15 — Post-M5: Award-above-low requires decision_reason

**Decision:** Next slice after freeze→proposal is **Quotes::Award** requiring `decision_reason` when awarding a quote above lower received/invited siblings, auto-rejecting those lowers with the same reason.

**Why:** Architecture locks `decision_reason` for skipping lower quotes; reject UI already existed but award-above-low did not enforce the narrative. High demo value for “why not the low bidder.” No Calc/golden changes.

**Consequence:** Lowest received award stays one-click; non-lowest award forms require a reason field.

---

## 2026-12-15 — Post-M5: Freeze & generate proposal one-click

**Decision:** Next slice after summary notes is **`freeze?then=proposal`** — one action freezes the revision and opens Generate Proposal (summary, Assist applied-prose, and proposal#new when draft).

**Why:** Closes the Assist prose → freeze → PDF demo gap; estimators were bounced between pages. No Calc/golden changes.

**Consequence:** Proposal form is visually disabled until frozen; freeze CTA on draft redirects back with prefills intact.

---

## 2026-12-15 — Post-M5: Editable BidSummary strategy / unbalance notes

**Decision:** Next slice after ApplyOutlier is **summary note editing** — estimators save `strategy_notes` / `unbalance_rationale` on BidSummary from the summary page (read-only when frozen).

**Why:** Architecture locks executive pins on BidSummary; fields existed but were display-only. High demo value for “why this bid” without Calc/golden risk. Notes survive recalculate (cost-only `update!`).

**Consequence:** `PATCH …/update_summary`; Generate Proposal link surfaced on summary when Assist prose is present.

---

## 2026-12-15 — Post-M5: Apply outlier missing_mob / missing_demob

**Decision:** Next slice after demo-seed ApplyProse is **EstimateAssist::ApplyOutlier** — insert lump-sum MOB/DEMOB BidItems from `outlier_scan` suggestions (not production_outlier / zero_dollar auto-fixes).

**Why:** Closes another Assist → estimate loop with clear demo UX; safer than inventing production rates. No Calc::Engine / golden changes.

**Consequence:** Apply marks `applied_at` + `applied_to_bid_item_id`; frozen revisions blocked via `Bids::FrozenError`.

---

## 2026-12-15 — Post-M5: Demo seed applies Assist proposal prose

**Decision:** After MFA landed, next slice is **demo seed ApplyProse** — seed a completed `proposal_prose` Assist run and apply it onto the demo bid summary so Generate Proposal prefills out of the box.

**Why:** Highest demo value among remaining in-scope options: the prose→PDF loop was shipped but required manual Assist clicks. Seed keeps goldens untouched and stays idempotent.

**Consequence:** `Seeds::DemoWorkspace` prints the applied Assist run URL; re-seed does not duplicate prose runs.

---

## 2026-12-15 — Post-M5: TOTP MFA for Agent Connector admin actions

**Decision:** Ship **ROTP TOTP MFA** for admin Agent Connector enable + token mint (session re-confirm, 10-minute TTL). Kill Switch and token revoke stay MFA-free for emergency cutover. WebAuthn deferred.

**Why:** Architecture §4/§10 requires MFA before connector toggle/token mint; Assist apply-prose already shipped. Closes the security-spine gap without touching `Calc::Engine` / goldens.

**Consequence:** Admins enroll via `/mfa_enrollment`; sensitive POSTs redirect to `/mfa_challenge` until verified. Demo can still Kill Switch without a phone.

---

## 2026-12-15 — Post-M5: Apply proposal_prose into BidSummary / proposal form

**Decision:** Next slice after ApplySimilar is **EstimateAssist::ApplyProse** — persist `proposal_inclusions` / `proposal_exclusions` / `proposal_clarifications` on `BidSummary`, prefill Generate Proposal, rather than MFA for the agent connector.

**Why:** Closes the Assist prose → branded PDF demo loop without touching `Calc::Engine` formulas or golden expected values. `summary.update!` in calc only writes cost columns, so prose fields survive recalculate.

**Consequence:** Apply marks the `prose_draft` suggestion `applied_at` in run JSON; clarifications append under inclusions at generate time. Freeze still required for `Proposals::Generator`.

---

## 2026-12-15 — Post-M5: Apply draft_from_similar into the grid

**Decision:** Next slice after kit upgrade is **EstimateAssist apply** — insert a `draft_from_similar` suggestion onto a new or existing direct BidItem (copy activities/resources, recalculate), rather than MFA for the agent connector or prose-only polish.

**Why:** Assist suggestions were review-only; demos could not close the “AI proposes → estimator accepts into estimate” loop. Highest demo/product surface among remaining in-scope options; no Calc::Engine / golden changes.

**Consequence:** `EstimateAssist::ApplySimilar` prefers the live source BidItem when still in-tenant; marks the suggestion `applied_at` in the run JSON. Demo seed adds a past mass-ex bid so similarity search has history.

---

## 2026-12-15 — Post-M5: Offer Kit Upgrade over other polish slices

**Decision:** After M0–M5 merged, ship **Offer Kit Upgrade** (preview $/BidItem impact vs published kit HEAD → accept/decline) as the next slice instead of MFA, deeper EstimateAssist apply-actions, or further RLS role hardening.

**Why:** Architecture §4 Tier A already locks bid pinning + “Offer Kit Upgrade”; the demo seed could show DiffSet/quotes but not the living-kit upgrade loop. Highest demo/product value among equal in-scope polish options without touching `Calc::Engine` formulas or golden expected values.

**Consequence:** `Bids::KitUpgrade` rematerializes only `pinned_kit` lineage rates from the target kit; activity/bid overrides stay. Demo seed tags golden-matched resources as `pinned_kit` and leaves a pending offer after a published HEAD rate bump.

---

## 2026-12-15 — M5: Deterministic EstimateAssist + thin MCP connector; RLS via GUC

**Decision:** (1) Ship `EstimateAssistRun` analyzers as deterministic Ruby services (outlier / similar / CSV→`KitChangeProposal` / prose) behind Solid Queue — LLM client remains pluggable later without changing the review UX. (2) MCP at `POST /api/v1/mcp` is a thin JSON-RPC wrapper over existing domain services; writes are propose-only. (3) Postgres RLS policies use `app.current_tenant_id` session GUC with allow-all when unset (so boots/seeds/login work); `Tenancy::Rls.install_policies!` re-runs after test `schema.rb` load because schema dumps omit policies.

**Why:** Architecture locks propose-only + Solid Queue + RLS in M5; a full LLM dependency would block CI and muddy the human-approval contract.

**Consequence:** External agents never publish kits or mutate submitted bids; Kill Switch disables the tenant flag and revokes all `AgentToken`s.

---

## 2026-12-15 — M4: Grover PDF with test stub; deterministic workspace command bar

**Decision:** (1) Generate branded proposals with Liquid templates + Grover/Ferrum HTML→PDF; in `test` (and when `PROPOSALS_PDF_STUB` is set) attach a deterministic minimal PDF so CI does not require Chromium. (2) Ship a rule-based `WorkspaceProfiles::CommandBar` that emits validated JSON Patches now; LLM-backed assist remains Milestone 5.

**Why:** Architecture locks Grover for PDF; CI runners may lack Chrome. Workspace command bar contract (validated patches + inheritance) is the M4 deliverable; full NL LLM is M5.

**Consequence:** `ProposalArtifact` always stores `rendered_html` + `data_snapshot` as the durable source; PDF is a derived attachment. Command bar phrases are intentionally finite and documented in the UI.

---

## 2026-12-15 — M4: Quote table already in M2; QuotePackage UX in M4

**Decision:** Keep the M2 minimal `quotes` table; add `QuotePackage`, Active Storage PDF, and award/replace-self-perform UX in M4. Update ARCHITECTURE §7 M2 wording so it no longer says “no Quote table until M4.”

**Why:** M2 locked `decision_reason` with a physical table; docs were stale relative to master.

---

## 2026-12-14 — Audit: fail-closed TenantScoped + general N-tier bond


**Decision:** (1) `TenantScoped` `default_scope` returns `none` when `Current.tenant` is nil (fail closed). (2) `Calc::Bond` uses a general closed-form piecewise solver for any ordered N-tier schedule; empty tiers return subtotal with zero bond.

**Why:** Architect audit on M2 packet — open-tenant `all` was an isolation hazard; hardcoded three-tier bond blocked empty/custom schedules for new bids.

**Consequence:** Specs/jobs must set `Current.tenant` or use `unscoped_for_tenant`. Golden three-tier fixtures remain bit-for-bit via the same algebra.

---

## 2026-12-14 — M3: Glide Data Grid as React island inside Stimulus

**Decision:** Mount `@glideapps/glide-data-grid` via a single Stimulus controller (`bid-grid`) that creates a React 18 root. Server owns all calc; grid JSON uses fixed-scale **decimal strings** only. Batch edits go to `Bids::GridController#update` → `Bids::BatchPatch` → `Calc::Engine`.

**Alternatives:** Pure canvas without React; AG Grid; duplicate calc in JS (rejected — Architecture §1.5).

**Why:** Spec locks Glide + Stimulus island. React peer deps are required by Glide; isolating them to one mount keeps Hotwire for the rest of the app.

**Consequence:** `yarn build` bundles JSX through esbuild; Glide CSS is concatenated by `script/bundle_glide_css.js` into `app/assets/builds/glide-data-grid.css`. Freeze blocks patches/recalc via `Bids::FrozenError`.

---

## 2026-12-14 — M2: Calc::Engine as pure Ruby BigDecimal service

**Decision:** Implement `Calc::Engine` as an in-process Ruby service operating on `BidRevision` graphs (not a JS/WASM duplicate). Golden fixtures import into AR via `GoldenEstimates::Importer` and must match expected rollups bit-for-bit.

**Why:** Architecture §1 principle 5 + M2 gate. Fixtures already encode ST/OT, burden, spread remainder, and tiered bond algebra.

**Consequence:** Rate lineage stored on `ActivityResource.rate_source_lineage`; burden/bond/shift calendars snapshotted on `BidRevision` so submitted revisions stay reproducible. UI grid deferred to M3 until gate is green.

---

## 2026-12-14 — M2: Early minimal Quote table for decision_reason

**Decision:** Ship a minimal `quotes` table in M2 with `decision_reason` required on `rejected`, even though QuotePackage UX is M4.

**Why:** User/addendum asked for Quote rationale column in M2; locking the column now avoids a later backfill.

---

## 2026-12-14 — M1: TenantScoped default_scope + login via tenant slug

**Decision:** Enforce tenancy with an ActiveRecord `default_scope` on `TenantScoped` models keyed by `Current.tenant`, and require `tenant_slug` on sign-in (email unique per tenant).

**Alternatives:** Postgres RLS only (deferred to M5); global unique emails; apartment gem.

**Why:** Matches Architecture §6 “mandatory Current.tenant scoping” for M1 without waiting on RLS. Slug + email keeps multi-tenant login unambiguous.

**Consequence:** Background jobs and seeds must set `Current.tenant` (or use `unscoped` / `unscoped_for_tenant`). Auth models (`User`, `Session`) are intentionally not default-scoped.

---

## 2026-12-14 — M1: DiffSet as JSONB ops on KitChangeProposal

**Decision:** Store ordered typed domain ops in `kit_change_proposals.diff_set` (JSONB) and apply via `Kits::DiffSet::Applier`, cloning the base published kit into a new `KitRevision` on approve.

**Why:** Matches “Domain Ops (not raw JSON patches)” and keeps published kits immutable. Inverse-op revert creates a child proposal/revision rather than mutating history.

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

## Post-M5 | Estimate workstation

Keep the existing server-authoritative Rails revision workflows and Glide island. Use Turbo links across workflows and React views within a revision. Persist presentation preferences in validated, user-scoped browser storage to keep them independent of WorkspaceProfile patches and company policies. This gives up cross-device synchronization. The inspector shares the existing batch patch path. Documented constraints and screenshots are in [workstation](workstation/README.md).

## M6.1 | Authorization and revision writes

A writer is an owner, admin or estimator. Only admins offer kit upgrades or decide company proposals. Writers can resolve offers, review Assist output and open proposals. Viewer access excludes business writes, including indirect writes on summary/export reads. Personal workspace settings and audit events remain independent. Connector authentication checks the issuer's current tenant and management role.

Lock the revision before each draft mutation and freeze. Lock the reviewed run or offer second, then recheck its state. Preview rollbacks require their own savepoint. Grid recalculation advances the revision timestamp inside the transaction. The workstation queues writes and sends X-Grid-Version so outdated edits receive HTTP 409. Reload after a conflict or ambiguous save. Legacy requests without a version still use row locks but cannot detect stale intent. These guards cover application paths, not raw database updates. A frozen revision can produce proposal artifacts without rewriting the source summary.

Reject awarded status at quote creation so the lower-bid decision rule cannot be skipped. Keep the approved visual system, hide unavailable actions and name dialogs for keyboard and assistive technology users.

## M6.2 | Native hierarchy editing and bid assumptions

Use the existing Stimulus-mounted Glide workspace, a revision-scoped authoring service and the M6.1 save queue. Structural mutations require a grid version. Load parent, source, crew and quote records through the current tenant and revision or pinned kit. Save each change, recalculation and audit entry together. Tree copies use saved source records within one revision. Crew members and awarded amounts become editable estimate data with pinned lineage or a quote reference. Award decisions alone never add costs.

The previous engine counted activity-priced alternates in indirects and retained allocations after removing the last indirect. Exclude alternates from the base on recalculation and clear old allocations before early returns. Frozen snapshots stay intact. Allocate overhead by direct cost or direct labor dollars, with cent rounding and a deterministic remainder. Labor spreading rejects a positive cost base with indirects and no labor basis.

Profit is an additive rate on cost, independent of markup. The optional blanket tax applies to cost plus both additions before bond. This is an estimating assumption, not a jurisdiction-specific tax engine. Flat bond rates must be less than one. Standard tiers and existing schedules still use Calc::Bond. Zero-default decimal columns preserve prior assumptions. Shift splitting uses decimal division and remainder to avoid iteration proportional to duration. See [authoring](workstation/AUTHORING.md) for the independent calculation.
