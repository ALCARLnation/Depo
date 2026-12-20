# Development handoff · verified 2026-12-20 UTC

Default `master` b54f48a9e381929b30404082efd75f10ec5b24c3, #69. [CI passed](https://github.com/ALCARLnation/Depo/actions/runs/50179638302). M6.0 workstation #67, M6.1 authorization #68 and M6.2 hierarchy/pricing #69 merged. See [prior handoffs](STATE-history.md) and [change log](CHANGELOG.md).

Current: M6.3 | Implemented on branch
Next: M6.4 | Awaiting review

Authorized session scope is governance only on `feat/master-governance`. Product queue below is for subsequent authorized review. Snapshot before governance PR creation. Recheck GitHub before acting.

|Open work|Head and base|CI at head|
|---|---|---|
|[Draft #70](https://github.com/ALCARLnation/Depo/pull/70) company isolation and inputs|feat/m6-trust-boundary 9c26c0f → master|[passed](https://github.com/ALCARLnation/Depo/actions/runs/50198836658)|
|[#71](https://github.com/ALCARLnation/Depo/pull/71) local pilot|feat/m6-local-pilot 08cf3f1 → feat/m6-trust-boundary|[passed](https://github.com/ALCARLnation/Depo/actions/runs/50680094647)|

Both mergeable at inspection, no review decision recorded. Other open dependency PRs #3–5 Actions, #6 rspec-rails, #12 Liquid, #13 Grover, #14 Dentaku require separate review. No acceptance inferred.

Both feature runs passed test, lint and scan_ruby. Branch STATE reports 190 RSpec, 17 JS and three unchanged goldens each. [#70 procedure](https://github.com/ALCARLnation/Depo/blob/9c26c0f/docs/TENANCY.md) covers forced policies, paired keys and restricted runtime. Master lacks this verified boundary. [#71 procedure](https://github.com/ALCARLnation/Depo/blob/08cf3f1/docs/PILOT.md) reports Debian 13 restart, restored exports and real PDF at 575.00 using existing dependencies. It adds a required attachment timestamp grant. Test PDFs are stubbed. Clean dependency bootstrap and physical Windows 11 are unverified. Keep synthetic data. Estimator accessibility, scale, upgrade and release acceptance remain pending.

## Next assignment

Review #70 against master. Reproduce the restricted two-company runner on fresh and restored disposable databases, inspect irreversible migration preflight and denied inputs, record evidence and resolve review findings before requesting draft promotion. No rollout. Unknown file ownership blocks migration. Drain legacy jobs and reissue old reset links per TENANCY. Then validate #71 on clean Windows hardware including grants and recovery. M6.5 implementation requires separate authorization.

Prefer #70 first, retain its branch until #71 is safely retargeted to master (replay only commits after 9c26c0f if squashed). Verify its diff and rerun CI before #71 merge. Refresh governance last. Trial integration found only a STATE conflict. Both pending sections are archived through the heads above. Keep this handoff, append any later branch reports to STATE-history.md with provenance, retain TENANCY, PILOT, README and DECISIONS additions, refresh this summary and roadmap against actual merge SHAs. If governance lands first apply the same procedure on each PR. Historical lifecycle “next” belongs to M6.6. Never replace the handoff with a branch snapshot.
