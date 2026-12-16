# Build State

**Current milestone:** Post-M5 polish — company/division WorkspaceProfile seed (**in progress**)  
**Branch:** `cursor/demo-seed-company-prefs-1eda`  
**Last updated:** 2026-12-15 22:00 America/Denver

## Completed

### On master
- [x] Through editable Duration hrs [#63](https://github.com/ALCARLnation/Depo/pull/63)

### This slice
- [x] Seed company + highway division WorkspaceProfiles (hide standby / prod highlights)
- [x] Estimator user layer keeps Ctrl+D only
- [x] Workspace Active layers UI + View as Highway link
- [x] Specs + DEMO/DECISIONS

## Test output

```text
$ bundle exec rspec spec/services/seeds/demo_workspace_spec.rb \
    spec/requests/workspace_profiles_command_spec.rb \
    spec/services/workspace_profiles/command_bar_spec.rb \
    spec/services/demo/walkthrough_hub_spec.rb \
    spec/services/bids/grid_contract_spec.rb \
    spec/requests/bids/grid_spec.rb
32 examples, 0 failures
```

## Next atomic task

Open PR; watch CI; squash-merge when green. WebAuthn deferred.

## Blockers / retry log

_(none)_
