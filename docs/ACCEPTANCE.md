# Acceptance and evidence

Cumulative gates. Record date, environment, exact revision, PR, CI URL, reviewer identity, level, steps, expected and observed results, exceptions, debt IDs and signed disposition. Store sanitized evidence in docs/evidence with private references for sensitive artifacts. Automated fixtures must be synthetic. A human reviewer verifies links, scope and authority. Neither an agent report nor green tests establish readiness.

|Level|Required proof and approver|
|---|---|
|A Developer implementation|Author maps diff to criteria, documents exclusions, permissions, migration and recovery. Independent reviewer verifies behavior and regressions.|
|B Automated verification|Reviewer verifies applicable CI on final SHA including RSpec, JS, builds, golden verification, lint, security, governance and restricted runtime where present. Require A and B plus reviewed merge for engineering acceptance.|
|C Personal pilot|Owner and estimator execute installation, recovery and representative workflows on target hardware. Required for personal-use claims and Release 1.0.|
|D Operational use|Company operator approves role tests, private deployment controls, reconciled live workflow rehearsal, restore timing, training, incident and support procedures.|
|E Commercial production|Owner and security lead approve independent isolation review, privacy and licensing obligations, monitored capacity, disaster recovery exercise, support and incident response against service commitments.|

## Release 1.0 · all pending human acceptance

Attach evidence to each box. Require all Phase I contracts and owner signoff. No operational or commercial clearance follows automatically.

- [ ] Clean supported Windows installation, repeated startup, shutdown and reboot.
- [ ] Local company creation and working company rate libraries with reviewed Excel import.
- [ ] Complete estimates from scratch including labor, equipment, material, trucking and subcontract calculations.
- [ ] Independent production, indirect allocation, markup, tax, profit and bond reconciliation.
- [ ] Revision history, submission, award and loss with immutable prior snapshots.
- [ ] Excel export and verified real proposal PDF content, layout and totals.
- [ ] Successful backup, fresh restoration and persistent data across upgrades.
- [ ] Representative real-world comparisons and signed discrepancy reconciliation.
- [ ] Acceptable measured performance and accessibility on representative projects against agreed thresholds.

## Recommended GitHub controls (owner action only)

Protect master, require PR review by at least one independent reviewer, dismiss stale approvals, resolve threads, require up-to-date branches and successful CI jobs test (includes governance), lint and scan_ruby. Confirm exact check names in GitHub. Block direct and force pushes, deletion and bypass. Preserve existing workflow permissions.

Run `node script/check_governance.mjs` from root. Keep nine pipe-delimited columns per roadmap row, use a dash for the first prerequisite and one ID thereafter. STATE Current and Next mirror consecutive rows with exact status (use “Next: None” at the end). For acceptance link the evidence file from its row. Use one plain field per line including Milestone (ID), Date (YYYY-MM-DD), full lowercase commit SHA, PR number prefixed with #, GitHub Actions run URL, level letter, Pass result and named approver. CI checks structure, not human authenticity.
