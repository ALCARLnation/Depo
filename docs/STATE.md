# Development handoff · verified 2026-12-21 UTC

Current: M6.4 | Acceptance pending
Next: M6.5 | Planned

Fetched default master at 04b2ed9a0f3e8e08a7687c6b6b7be12407d7a8e4 including #72. [Master CI passed](https://github.com/ALCARLnation/Depo/actions/runs/50685109573) per GitHub CLI. No open PRs before feat/m6-research publication. Refresh review and CI on final PR head.

Owner-authorized [research](research/OPEN_SOURCE_REGISTER.md) and [proposed evaluations](ROADMAP.md#proposed-evaluations-only--no-change-to-rows-or-gates) only. Static samples, no runtime or dependency changes, migration or recovery steps. Governance, local research links and unchanged roadmap rows checked. External execution, license clearance and benchmark validation outstanding. No decision or gate changes.

## Integration evidence

- Workstation #67, authorization #68 and pricing #69 merged. See [change log](CHANGELOG.md) and [archived handoffs](STATE-history.md) including both feature branch reports.
- M6.3 #70 merged 6eb0225, [master CI passed](https://github.com/ALCARLnation/Depo/actions/runs/50684542000). Independently reran script/check_tenant_boundary.rb at 9c26c0f with synthetic data on fresh PostgreSQL 16.16 and after a stopped-cluster physical copy and restart. SQL, attachments, requests, jobs and MCP passed twice. Used Ruby pg to load structure and execute runtime grants including generated sequence grants because psql was unavailable. Built assets were required for the request test. This exercise does not verify a production upgrade or a full pilot snapshot.
- M6.4 #71 retargeted to master, [CI passed](https://github.com/ALCARLnation/Depo/actions/runs/50684649685) at e457eb8, merged 0e35c25. Both feature reports recorded 190 RSpec, 17 JS and three unchanged golden fixtures. Debian pilot report includes real PDF, CSV, restart and restored comparisons at 575.00. Bash syntax and source archive integrity checked separately. Test PDFs remain stubbed.
- Dependency updates #3–5, #6 and #12–14 merged. #13 reconciled Liquid and Dentaku pins while updating Grover. Recheck real proposal output on the combined release.

## Next eligible task

Run [Windows evidence sheet](WINDOWS-PILOT.md) W01–W10 using [PILOT](PILOT.md) on physical Windows 11 x64. This Debian 13 Linux workspace cannot verify clean WSL provisioning, Windows desktop handoff, NTFS protection or reboot behavior. Keep synthetic data and capture redacted failures and human signoff. Check the encrypted destination before shutdown. Snapshot files contain the signing key. Estimator accessibility, production scale and Release 1.0 acceptance remain pending.

Before any existing database rollout follow [TENANCY](TENANCY.md). Rehearse upgrade and restore on an approved copy, resolve unknown attachment ownership, drain legacy jobs, reissue old reset links and verify runtime grants. Never reverse hardening. M6.5 requires separate authorization after the pilot gate. Lifecycle work belongs to M6.6.
