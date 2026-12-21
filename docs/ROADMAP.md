# Master roadmap

Approved scope and sequence. Future scope grants no implementation authority. [State](STATE.md) identifies the live queue. [Vision](VISION.md), [architecture](ARCHITECTURE.md), [security](SECURITY.md), [acceptance](ACCEPTANCE.md), [decisions](DECISIONS.md) and [debt](TECHNICAL_DEBT.md) apply throughout.

## Contract inherited by every row

- Requires identifies the preceding milestone. Dependency is its reviewed output plus the named inputs in the row. Initial baseline uses the locked stack. Sequence is a delivery gate, not a claim of technical coupling. Historical merged status records integration only. See [Phase I specifications](M6.md) for additional binding gates.
- Objective describes user benefit. Deliverables define scope. Exclude all other rows' new features, unapproved integrations and destructive conversions. Turn each acceptance example into a repeatable synthetic test with expected result, negative case, unauthorized role and foreign-company denial. Add regression and golden checks per AGENTS.
- Protect the listed records under SECURITY. For persisted changes document schema impact, replay clean and populated upgrades, verify restore, preserve lineage and existing reads, exports and local workflows. Otherwise record why migration is unnecessary. Exercise the named risk before signoff.
- Done requires reviewed merge, passing gates, resolved blocking risks, updated handoff and human approval at applicable ACCEPTANCE level. Evidence column records implementation references or absence. For Accepted use a relative Markdown link to a dated evidence file with Commit, PR, CI, Level, Result and Approved by fields. Reviewers verify provenance independently.
- Planned means queued. In progress means authorized work started. Implemented on branch means pushed work without ready review. Awaiting review means ready PR. Merged means integrated. Acceptance pending means outstanding validation after integration. Accepted requires signed evidence. Blocked means an identified dependency stops work. Deferred means explicitly postponed with rationale in STATE.


## Original MVP · see ARCHITECTURE §7 for original detail


|ID|Name|Status|Requires|Objective and value|Scope and deliverables|Acceptance test|Risk|Evidence|
|---|---|---|---|---|---|---|---|---|
|M0|Repo scaffold, guardrails and golden fixtures|Merged|-|Give developers reproducible reference costs|Rails scaffold and three fixtures|Regenerate with no diff|Unquoted decimal drift|6f98d7e #2|
|M1|Tenancy, auth and living kit core|Merged|M0|Let admins manage shared standards|Roles, kit proposals and audit|Approve and revert without touching another tenant|Scope leakage|3c3bfae #7|
|M2|Deterministic engine and bid data model|Merged|M1|Explain bid totals to estimators|Bid tree and Calc::Engine|Match three exact rollups|Rounding drift|a9ac563 #8|
|M3|Spreadsheet grid and bid workflow|Merged|M2|Speed bid entry|Glide patches, CSV, summary and freeze|Edit, reload and reject frozen changes|Partial saves|38e0df0 #9|
|M4|Quotes, branded proposals and workspace|Merged|M3|Compare offers and present scope|Quote decisions, PDF and profile preview|Require low-bid rejection reason and undo layout|Stub PDF hides failure|aa14f36 #10|
|M5|AI Assist agents and hardening|Merged|M4|Let estimators review suggestions safely|Deterministic Assist, opt-in MCP and initial RLS|Reject revoked tools and verify scoped proposals|Original policies insufficient, see M6.3|ea7e0d7 #15|

## Phase I · Usable estimating software


|ID|Name|Status|Requires|Objective and value|Scope and deliverables|Acceptance test|Risk|Evidence|
|---|---|---|---|---|---|---|---|---|
|M6.0|Configurable estimating workstation|Merged|M5|Keep bid context visible|Layouts, inspector and toolbar|Reload layout and restore keyboard focus|Local preferences lost|d156acd #67|
|M6.1|Authorization and revision protection|Merged|M6.0|Prevent unauthorized overwrites|Role gates, locks and version queue|Reject viewer writes and stale edits with conflict on stale version|Legacy clients|87c41cf #68|
|M6.2|Estimate authoring and pricing|Merged|M6.1|Price a blank utility bid|Hierarchy, crew and quote snapshots, pricing|Reproduce 7318.18 utility example|Manual replacement reconciliation|b54f48a #69|
|M6.3|Company isolation and input integrity|Merged|M6.2|Protect company records and pricing|Forced isolation and strict parsing|Reject foreign parents and invalid batches atomically|Irreversible upgrade|6eb0225 #70|
|M6.4|Local installation, backup and recovery|Acceptance pending|M6.3|Recover personal work after failure|Windows launcher, upgrade and snapshots|Restore identical downloads after restart|Lost keys or incomplete backup|0e35c25 #71|
|M6.5|Company onboarding and Excel library imports|Planned|M6.4|Reuse estimator rate books|Company setup and staged library import|Publish reviewed rates once and reproduce old bid|Unit mismatch|None|
|M6.6|Bid revisions, submission, award and loss|Planned|M6.5|Identify exactly what won|Revision history and decision ledger|Only explicitly awarded snapshots qualify|False historic awards|None|
|M6.7|Commercial Excel exports and proposals|Planned|M6.6|Issue consistent customer packages|Workbook and PDF outputs|Reconcile both to submitted totals|Margin disclosure|None|
|M6.8|Real-world estimating validation|Planned|M6.7|Trust bid results against field practice|Comparison workbook and discrepancy register|Resolve every material difference|Biased samples|None|
|M6.9|Performance, reliability and usability|Planned|M6.8|Finish large bids reliably|Benchmarks, failure recovery and accessible workflows|Meet agreed budgets with no lost edits|Pool exhaustion|None|

**Release 1.0 — Personally usable estimating platform. Require level C and the release checklist.**

## Phase II · Living project


|ID|Name|Status|Requires|Objective and value|Scope and deliverables|Acceptance test|Risk|Evidence|
|---|---|---|---|---|---|---|---|---|
|M7.0|Permanent project and work scope identities|Planned|M6.9|Track work across renames|Project and scope mappings|Trace split and merged items to originals|Ambiguous backfill|None|
|M7.1|Awarded estimate conversion|Planned|M7.0|Start operations from the winning bid|Conversion preview and record|Repeat conversion without duplicating work|Wrong revision|None|
|M7.2|Original budget and cost codes|Planned|M7.1|Protect the original plan|Baseline and code crosswalk|Reconcile mapped totals to award|Unmapped costs|None|
|M7.3|Estimating-to-operations handoff|Planned|M7.2|Give PMs approved assumptions|Reviewed transfer package|PM acknowledges exact version and exceptions|Private strategy exposed|None|
|M7.4|Change orders and scope evolution|Planned|M7.3|Explain budget movement|Change register and approvals|Approved deltas reconcile without baseline edits|Pending scope counted|None|
|M7.5|Commitments and procurement|Planned|M7.4|Track purchase exposure|Vendor commitments and amendments|Cancellation reverses open balance once|Duplicate obligations|None|
|M7.6|Actual costs and production tracking|Planned|M7.5|Measure unit performance|Cost and quantity ledger|Replay entries and reconcile reversals|Mixed units|None|
|M7.7|Forecasting and cost to complete|Planned|M7.6|Predict final cost|Dated forecast and assumptions|Reconcile actual plus remaining without overlap|Commitments counted twice|None|

**Release 2.0 — Connected estimating and project management platform. Require level D and an award-to-forecast reconciliation.**

## Phase III · Construction intelligence


|ID|Name|Status|Requires|Objective and value|Scope and deliverables|Acceptance test|Risk|Evidence|
|---|---|---|---|---|---|---|---|---|
|M8.0|Historical estimating database|Planned|M7.7|Find comparable prior work|Company history index|Rebuild and resolve exact source revisions|Stale links|None|
|M8.1|Estimated versus actual performance|Planned|M8.0|Explain variance|Scope-aligned variance report|Separate approved changes from original variance|Scope drift|None|
|M8.2|Historical production recommendations|Planned|M8.1|Choose defensible output rates|Comparable samples and ranges|Show sample basis and abstain on inadequate data|Selection bias|None|
|M8.3|Vendor pricing intelligence|Planned|M8.2|Check quote relevance|Dated vendor comparisons|Flag expired and incomparable terms|Freight omissions|None|
|M8.4|Risk and anomaly detection|Planned|M8.3|Catch suspicious assumptions|Explainable flags|Flag seeded anomaly and allow dismissal|Alert fatigue|None|
|M8.5|Company knowledge and decision history|Planned|M8.4|Recover decision rationale|Permission-filtered evidence timeline|Trace a decision after supersession|Sensitive notes leaked|None|

## Phase IV · UtilityScope


|ID|Name|Status|Requires|Objective and value|Scope and deliverables|Acceptance test|Risk|Evidence|
|---|---|---|---|---|---|---|---|---|
|M9.0|Drawing and document management|Planned|M8.5|Find authoritative plans|Private document register|Retrieve exact uploaded version by digest|Unsafe files|None|
|M9.1|Drawing classification and revision control|Planned|M9.0|Avoid obsolete sheets|Sheet register and supersession|Retain prior sheet after replacement|Duplicate numbers|None|
|M9.2|Water, sanitary and storm takeoffs|Planned|M9.1|Measure utility scope|Calibrated lengths and counts|Match reference sheets for all three systems|Scale error|None|
|M9.3|Source-linked quantity verification|Planned|M9.2|Check measurement origin|Source anchors and review log|Navigate each quantity to correct sheet region|Broken coordinates|None|
|M9.4|Drawing comparison and scope changes|Planned|M9.3|Identify changed quantities|Revision comparison report|Reconcile added and removed segments|Misregistration|None|
|M9.5|Takeoff-to-estimate integration|Planned|M9.4|Avoid rekeying quantities|Reviewed scope transfer|Repeat transfer without duplication or frozen edits|Stale takeoff|None|

## Phase V · AI-native operations


|ID|Name|Status|Requires|Objective and value|Scope and deliverables|Acceptance test|Risk|Evidence|
|---|---|---|---|---|---|---|---|---|
|M10.0|Provider-independent AI architecture|Planned|M9.5|Keep provider choice open|Optional adapter contract|Switch test providers and run offline manual path|Provider coupling|None|
|M10.1|Estimating copilot|Planned|M10.0|Review bid suggestions faster|Cited estimate previews|Decline without mutation and reproduce approved cost|Invented rates|None|
|M10.2|Intelligent document processing|Planned|M10.1|Reduce transcription|Evidence-linked extraction|Verify fields against page and reject embedded commands|Prompt injection|None|
|M10.3|Natural-language workspace customization|Planned|M10.2|Adapt personal tools|Validated layout suggestions|Undo change without affecting peers|Inaccessible layout|None|
|M10.4|Project management copilot|Planned|M10.3|Summarize execution risk|Cited project brief|Trace forecast claims to approved records|Stale forecast|None|
|M10.5|Controlled agent workflows|Planned|M10.4|Delegate bounded preparation|Scoped proposal queue|Revoke mid-run and deny application|Privilege drift|None|
|M10.6|AI usage, cost and governance controls|Planned|M10.5|Control spend and exposure|Usage ledger and policy limits|Block over-budget calls and reconcile usage|Unmetered retries|None|

## Phase VI · Commercialization


|ID|Name|Status|Requires|Objective and value|Scope and deliverables|Acceptance test|Risk|Evidence|
|---|---|---|---|---|---|---|---|---|
|M11.0|Production infrastructure|Planned|M10.6|Keep service recoverable|Operating runbooks and monitoring|Rehearse outage against agreed recovery targets|Restore gaps|None|
|M11.1|Enterprise security and identity|Planned|M11.0|Manage workforce access|Identity lifecycle controls|Disable user and invalidate active access|Orphan sessions|None|
|M11.2|Customer onboarding|Planned|M11.1|Provision isolated companies|Provisioning checklist|Repeat setup without duplicate or shared records|Wrong defaults|None|
|M11.3|Licensing and subscriptions|Planned|M11.2|Manage entitlements|Entitlement lifecycle|Test expiry and preserve historical access policy|Data lockout|None|
|M11.4|External integrations|Planned|M11.3|Exchange authorized records|Versioned contracts and reconciliation|Replay duplicate delivery safely|Mapping drift|None|
|M11.5|Mobile and field accessibility|Planned|M11.4|Capture site information|Accessible field workflows|Recover interrupted submission once|Lost connectivity|None|
|M11.6|Enterprise deployment and support|Planned|M11.5|Support managed installations|Deployment and support playbook|Rehearse upgrade, recovery and audited support access|Privileged exposure|None|

## Earlier design work recommended, sequence unchanged

Specify stable revision and source keys during M6.5–M6.7 so M7.0 can map splits without guessing from labels. Defer project tables until then. Capture units, effective dates and source versions now to avoid unusable historical comparisons. Require attachment ownership and digest preservation before imports so UtilityScope can reuse evidence safely. Budget and permission limits must precede any optional provider calls even though consolidated reporting comes later. Verify isolation and recovery before any shared hosting experiment. Record owner approval in DECISIONS before changing order or technology.

## Proposed evaluations only · no change to rows or gates

Before design, consult the [comparison](research/COMPETITIVE_FEATURE_MATRIX.md), [register](research/OPEN_SOURCE_REGISTER.md) and [build choices](research/BUILD_VS_ADOPT.md). Give implementers the [independent contracts](research/INDEPENDENT_IMPLEMENTATION.md) without external source. These suggestions confer no implementation authority.

- M6.5–M6.8 — Evaluate workbook precision and safe rejection against the existing template contract, trace row IDs through revisions and exports, compare synthetic pricing oracles with signed reconciliation.
- M7.2–M7.6 and M8.0–M8.5 — Evaluate award split conservation, contract record links, procurement exposure and comparability of authorized production samples.
- M9.0–M9.5 — Review [UtilityScope design](research/UTILITYSCOPE_ARCHITECTURE.md) for private rendering, calibrated geometry, source navigation, registration and idempotent transfers. Compare keyboard review time against manual entry.
- M10.0–M10.6 and M11.4 — Evaluate provider replay, cost ceilings, citation denial and exchange fidelity before integrations.

### Future milestone candidates awaiting owner decision

No IDs assigned. Reassess after the indicated inputs, without inserting work into the approved sequence.

1. [Benchmark automation](research/ACCURACY_BENCHMARKS.md) after M6.8 reconciliation, extend with M9.2 fixtures. Recommend if independent oracles and repeatability are achievable before assisted scoring.
2. CAD and LandXML network exchange after M9.3 and exchange contract review. Pilot only if units, control points and disconnected objects survive a round trip.
3. Surface comparison and mass balance after validated civil geometry. Separate survey review required for holes, breaklines and material states.
4. Automated plan/profile reconciliation after manual M9.3 evidence and M10.2 interpretation. Require conflict recall and duplicate controls before expanding.
5. Drawing-driven change drafts after M9.5 with M7.4–M7.5 records and M10.4 controls. Prioritize once inputs exist. Demonstrate original price, procurement impact and zero autonomous posting.
