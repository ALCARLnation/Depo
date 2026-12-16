# Build State

**Current milestone:** Post-M5 polish — Executive viewer seed (**in progress**)  
**Branch:** `cursor/demo-seed-viewer-1eda`  
**Last updated:** 2026-12-15 21:08 America/Denver

## Completed

### On master
- [x] Through sample owner BidItems CSV [#51](https://github.com/ALCARLnation/Depo/pull/51)

### This slice
- [x] Seed `viewer@demo-civil.local` (role viewer)
- [x] DEMO credentials + step 7; request specs for read vs write
- [x] DECISIONS

## Test output

```text
$ bundle exec rspec
145 examples, 0 failures

$ bundle exec brakeman --no-pager
0 security warnings
```

## Next atomic task

Watch CI; squash-merge when green. WebAuthn deferred.

## Blockers / retry log

_(none)_
