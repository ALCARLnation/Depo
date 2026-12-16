# Build State

**Current milestone:** Post-M5 polish — Workspace hidden_columns in bid grid (**in progress**)  
**Branch:** `cursor/workspace-grid-hidden-cols-1eda`  
**Last updated:** 2026-12-15 19:51 America/Denver

## Completed

### On master
- [x] Through demo seed outlier_scan [#29](https://github.com/ALCARLnation/Depo/pull/29)

### This slice
- [x] GridSerializer filters columns via WorkspaceProfiles::Resolver
- [x] Never hide `label`; expose `hidden_columns` in grid JSON
- [x] Request + contract specs; DEMO note

## Test output

```text
$ bundle exec rspec
109 examples, 0 failures

$ bundle exec brakeman --no-pager
0 security warnings
```

## Next atomic task

Open/merge PR. Candidates after: >10% override rationale prompt, WebAuthn, expired-quote flags.

## Blockers / retry log

_(none)_
