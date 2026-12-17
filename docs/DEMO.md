# Living Estimate — Local Demo

Idempotent demo tenant for walkthroughs of the bid grid, DiffSet review, kit upgrade, quotes, assist, and proposals.

## Prerequisites

```bash
bin/rails db:prepare
yarn install
yarn build && yarn build:css
```

Optional PDF (Grover/Ferrum): Google Chrome / Chromium must be installed for real PDFs.
This cloud image already has `/usr/bin/google-chrome-stable` (also `/usr/local/bin/google-chrome`).
Locally, install Chrome/Chromium or set `CHROME_PATH` / `GROVER_EXECUTABLE_PATH`.
Without Chrome, proposal HTML still generates; PDF falls back to the stub when `PROPOSALS_PDF_STUB=1` or in `RAILS_ENV=test`.

## Seed (safe to re-run)

```bash
bin/rails demo:seed
bin/rails demo:seed   # second run proves idempotency
```

## Start the app

```bash
bin/dev
```

Local URL: [http://127.0.0.1:3000](http://127.0.0.1:3000)  
(`bin/rails server` also works if JS/CSS were built already.)

## Sign in

| Field | Value |
|---|---|
| Company slug | `demo-civil` |
| Admin | `admin@demo-civil.local` / `DemoPass123!` (role `owner`) |
| Estimator | `estimator@demo-civil.local` / `DemoPass123!` (role `estimator`) |
| Executive (viewer) | `viewer@demo-civil.local` / `DemoPass123!` (role `viewer`, read-only) |

Sign-in form: `/session/new`. When `demo-civil` exists, the page shows **Demo walkthrough** persona links (Estimator / Admin / Viewer) that prefill slug + email — paste the shared password and sign in. Dashboard then shows the numbered hub.

## What gets seeded

- Tenant **Front Range Heavy Civil** (`demo-civil`) with **owner**, **estimator**, and **viewer** (Executive) logins
- Published Default Civil Kit (skipped if already published)
- Draft bid from golden fixture `mass_earthwork_haul_spread` (10-hr OT shifts, indirect spreads) with `Calc::Engine.recalculate!`
- Kit-matched activity resources tagged `pinned_kit` for upgrade rematerialization
- Open `KitChangeProposal` for EX-336 (DiffSet review) + approve→revert history + a lasting published HEAD bump
- Pending **Offer Kit Upgrade** with per-item dollar impact vs published HEAD
- Past similar bid **I-70 Frontage Mass Excavate** plus completed (not applied) Assist runs: **Draft from similar**, **Outlier scan** (missing mob/demob + **zero_dollar** DEMO-Z$ Open-in-grid + expired Peak Range quote), and **Quote parse** (sample DZ-01/TRK-01 rate CSV → open multi-op KitChangeProposal) so Apply / risk / DiffSet review is one click away
- Layered **WorkspaceProfile**: company hides standby; estimator Ctrl+D → duplicate; highway division highlights production >10% off kit (`?division_key=highway`)
- Bid summary prefilled with **strategy notes** and **unbalance rationale** (executive pins; survive recalculate); one bid item has a seeded **sold $/u** override (~15% above balanced) so unbalanced adjustments + Assist **extreme_unbalanced** show without typing
- `QuotePackage` “Demo Haul Subquotes” with **two** received subcontractor quotes linked to a direct bid item (low/expired: Peak Range Trucking; high/current: Rocky Mountain Haul) so award-above-low + `decision_reason` + expired-quote outlier is demoable; each has a stub PDF download

Exact URL paths (grid, summary, assist, DiffSet proposal, quotes, proposal PDF, kit upgrade) print at the end of `demo:seed`.

## Suggested walkthrough

After seed + sign-in, the Dashboard (`/`) shows a **Demo walkthrough** hub with deep-links for every step below (admin also sees Audit; kit upgrade is tagged admin).

0. Sign in as **estimator** → open the grid (standby already hidden via **company** prefs; **Ctrl+D → duplicate** via user prefs). Workspace → **Active layers** lists company + user; **View as Highway division** adds prod >10% off kit highlights. Optional: type a command → **Preview** → **Apply** (or Discard); **Undo last apply** restores prior prefs.
0b. On the grid, select an activity → **Duplicate activity** (toolbar) or **Ctrl+D** duplicates it. Bump an equipment Op rate by >10% — optional rationale **note** prompt, then optional **tags** (e.g. `wet_soil`, `tight_access`; Cancel still keeps the override; Tags column is editable). Edit **Sold $/u** vs read-only **Balanced $/u** to change unbalance (demo already seeds one override). Clearing summary unbalance notes then selling >10% off balanced prompts for **unbalance rationale** (writes BidSummary; Cancel keeps the sold price). Toggle **Use standby** on an equipment resource (haul fuel-truck standby is already on) to switch effective rate to the standby column. Edit resource **Util** / **Waste %** to scale crew hours or material waste (Calc already applied these; columns were missing). On a **fixed_hours** activity (DEMO-Z$ or fuel standby), edit **Duration hrs** to scale crew/equipment cost. Optional: **Download sample CSV** under Import owner BidItems → Import (adds curb/striping **alternate** rows without rewriting the haul golden directs).
1. Sign in as admin → open the pending kit upgrade → review Δ → Accept or Decline.
2. Dashboard hub → **DiffSet — EX-336 rebase** → amber **HEAD moved since open** banner → side-by-side Before/After → Approve / Reject / Revert.
2b. Dashboard hub → **DiffSet — quote parse multi-op** (DZ-01 + TRK-01) → uncheck one op → **Approve selected** (partial approve).
3. Dashboard hub → **Assist runs** for the complete run list and live forms. Completed runs with relevant suggestions for this revision also have direct links (missing/dismissed runs are omitted; use the index or re-seed).
3a. **Assist — Draft from similar** → review and Apply structure.
3b. **Assist — Outlier scan** → Apply mob/demob; **Open in grid** on zero-dollar DEMO-Z$ / production outliers / extreme_unbalanced; **Open quote package** on expired Peak Range.
3c. **Assist — Quote parse** → **Open KitChangeProposal** for the multi-op DiffSet. Optional live parse from the Assist runs index: **Download sample rate sheet** → Parse & open proposal.
3d. **Assist — Proposal prose** → review the inclusions/exclusions/clarifications (seeded prose is already applied onto the summary).
4. Quotes package → open stub PDFs → award Rocky Mountain (higher) with a decision reason (auto-rejects Peak Range); or award the low bidder one-click / replace-self-perform toggle.
5. Open summary → review **Indirect spread allocations** (pro_rata_cost sources + per-direct Direct / Spread / Rolled base; also read-only **Spread** on the grid) → strategy / unbalance notes (edit optional) → freeze → **Export winning budget CSV** and **JSON** (both include `export_kind`, summary, sold/spread) → generate proposal PDF.
6. Sign in as **admin** → **Audit** nav → filter freezes / DiffSet approvals / JSON exports (immutable trail).
7. Sign in as **viewer** (`viewer@demo-civil.local`) → **Bids** list shows latest revision **total** + **margin** (read-only); open grid/summary; grid patches / Import / Freeze are blocked. Audit stays admin-only.
