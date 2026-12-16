# Build State

**Current milestone:** Post-M5 polish — Demo outlier seed includes expired_quote (**in progress**)  
**Branch:** `cursor/demo-seed-expired-outlier-1eda`  
**Last updated:** 2026-12-15 20:00 America/Denver

## Completed

### On master
- [x] Through quote valid_until [#32](https://github.com/ALCARLnation/Depo/pull/32)

### This slice
- [x] Outlier seed requires expired_quote when expired quotes exist
- [x] Specs + DEMO/DECISIONS

## Test output

```text
$ bundle exec rspec
113 examples, 0 failures

$ bundle exec brakeman --no-pager
0 security warnings
```

## Next atomic task

Open/merge PR. Candidates after: WebAuthn, conditional highlights in grid.

## Blockers / retry log

_(none)_
