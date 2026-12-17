# Build State

**Current milestone:** Post-M5 polish — Hub Assist multi-link (implemented; CI pending)  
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

Local execution unavailable: `ruby -v` and `bundle -v` return command not found in this environment. GitHub Actions CI must run the full RSpec, JS and golden-estimate gates; results not yet verified for this branch.

## Next atomic task

Verify PR CI (RSpec, JS, golden estimates, security scans and lint); address failures before merging. After merge, smoke-test the demo walkthrough with estimator/admin/viewer roles and record remaining gaps. WebAuthn remains deferred.

## Blockers / retry log

Local Rails toolchain unavailable; use CI. No application test failures observed yet.
