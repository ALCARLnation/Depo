# Build State

## M6.3 — Company isolation and estimate inputs

Started from master `b54f48a` on `feat/m6-trust-boundary`. All data used for verification was synthetic in a disposable local PostgreSQL 16 cluster. No production access, deployment or merge.

Before changes, loading the Ruby schema installed zero policies. After installing the original policies a restricted login could read both fictional companies without a tenant, including after an autocommitted local setting expired. An explicitly bound transaction read only the selected bid but accepted a revision referencing the other company's bid. The original table list also omitted crew members.

The primary SQL structure now contains 32 forced tenant policies, three owner-only lookup policies and 48 paired foreign keys. Web requests, Cable authentication, Assist jobs, file metadata, reset mail and MCP use transaction-bound access. The restricted-login script is part of CI. See [company isolation and recovery](TENANCY.md) for the separate release step, required role grants, backup and restore procedure, and operational limits.

Shared input validation covers decimal precision and sign, positive quantities, strict identifiers, CSV and grid rollback, kit rates and approval selections. The workstation design, calculation engine, kit versioning, review gates and golden fixtures remain in place.

Local gates passed with 190 RSpec examples, 17 JS tests, three byte-unchanged golden fixtures, JS and CSS builds, RuboCop, Brakeman, bundler-audit and Yarn audit. Chromium passed both workstation and authoring scripts using the restricted login. The two-company runner passed on fresh SQL initialization, migration replay, an upgrade with existing synthetic sessions and attached files from master, and a populated dump restored under a non-superuser owner. A non-superuser owner also prepared and seeded a fresh database. The test PDF renderer remains stubbed. A PostgreSQL 17 dump client was used locally with its unsupported transaction_timeout setting omitted for PostgreSQL 16.

Next atomic task is to write a transition matrix and failing contract tests for explicit submission and award of an immutable revision. Current exports use frozen state alone for winning-budget labels. Preserve existing format compatibility while designing the transition. Rehearse preflight on approved data before any future rollout. Legacy jobs without tenant IDs, old reset links, and files without a verified owner need operator attention.

## M6.2 — Workstation authoring

M6.1 merged through #68. Branch `feat/m6-estimate-authoring` adds native hierarchy operations, crew and awarded quote snapshots, editable pricing and independently checked underground utility coverage. See [workflow and acceptance arithmetic](workstation/AUTHORING.md). Deployment requires the additive migration, asset builds and a Rails restart.

Local verification passed 179 RSpec examples with zero failures, 17 JavaScript tests, all three golden estimates with unchanged fixtures, JS and CSS builds, RuboCop, Brakeman and bundler-audit. Chromium passed workstation and blank-bid scripts plus viewer and admin control checks. The utility request spec checked a $7,318.18 frozen winning budget and proposal. Test PDF rendering uses the repository stub.

Next atomic task is an assistive-technology walkthrough of the grid and authoring dialogs with an estimator, including focus recovery after deletion and validation failures. Follow with production-size write profiling. Remaining constraints include single-revision clipboard references, legacy unversioned writes, a blanket pre-bond tax assumption and manual reconciliation of replaced self-perform resources. No external integration changes.


## M6.1 — Authorization and revision writes

Branch `feat/m6-authorization`. Hardened Assist, kit proposals and upgrades, quote decisions, summary reads, connector tokens and frozen revision writes. Added transactional save checks, a workstation write queue and stale grid detection. See DECISIONS for scope and compatibility.

Local verification passed 173 Rails examples followed by 13 focused examples including the additional issuer-demotion regression, 17 JS tests, both builds, three unchanged golden fixtures, RuboCop, Brakeman and bundler-audit. Chromium tested layout persistence, keyboard resizing, command search focus, Escape and two editors saving the same bid (200, 409, 200 with original demo value restored). The complete final suite runs in CI. Screen reader testing remains outstanding.

Next atomic task after green CI and merge is a writer-only hierarchy operation endpoint plus native blank-bid item, activity and resource creation. Reuse revision locking, the grid version and authoritative recalculation. No UtilityScope or ERP work.


**Current milestone** Post-M5 estimate workstation, ready for review

**Branch** `feat/m5-estimate-workstation`

## Completed

Shared Rails shell, configurable Glide workspace, explorer, inspector, layouts, row views, toolbar, status and command search. See [architecture, limitations and comparison captures](workstation/README.md).

## Local verification

- Rails RSpec, 165 examples with 0 failures. Golden generator verified all three fixtures without diffs.
- Node 22.24.0, 15 tests passed. Asset builds passed.
- Chromium smoke passed on an isolated demo database. Checked inspector edit and restoration, layout reload, resize, drag, keyboard, focus, mode restoration and a client-only 10,000-row filter. Captures at 1366, 1920 and 2560 pixels wide.

## Next atomic task

Review the draft with estimator, viewer and admin roles. Verify keyboard and screen reader access to configuration controls before release.

## Previous milestone

**Previous milestone:** Post-M5 polish — Hub Assist multi-link (implemented; code CI passed)
**Branch:** `feat/m5-hub-assist-links`  
**Last updated:** 2026-12-16 America/Denver

## Completed

### On master
- [x] Through Duplicate activity toolbar [#65](https://github.com/ALCARLnation/Depo/pull/65)
- [x] Master CI [run 140](https://github.com/ALCARLnation/Depo/actions/runs/49723136385) completed successfully.

### This slice
- [x] Dashboard Assist index plus direct links for draft from similar, outlier scan, quote parse, and proposal prose.
- [x] Resolve newest completed relevant run per type, restricted to the demo tenant and selected bid revision; omit missing links.
- [x] Service/request regression specs; DEMO / DECISIONS / STATE.

## Test output

GitHub Actions [CI run 49965710258](https://github.com/ALCARLnation/Depo/actions/runs/49965710258) passed for code commit `e972ba0`: RSpec, JS grid tests, golden BigDecimal verification, Brakeman, bundler-audit, and RuboCop. Local Ruby/Bundler unavailable; verification performed by CI. This follow-up changes only the state report.

## Next atomic task

Confirm CI on the final PR head, then squash-merge [#66](https://github.com/ALCARLnation/Depo/pull/66). Next, smoke-test the demo walkthrough with estimator/admin/viewer roles and record remaining gaps. WebAuthn remains deferred.

## Blockers / retry log

Local Rails toolchain unavailable; CI verified the implementation successfully.
