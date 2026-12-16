# Build State

**Current milestone:** Post-M5 polish — Quote valid_until + expired outlier (**in progress**)  
**Branch:** `cursor/quote-valid-until-1eda`  
**Last updated:** 2026-12-15 19:58 America/Denver

## Completed

### On master
- [x] Through rate override rationale [#31](https://github.com/ALCARLnation/Depo/pull/31)

### This slice
- [x] `quotes.valid_until` migration + `Quote#expired?`
- [x] OutlierAuditor `expired_quote` suggestions
- [x] Package/show/new UI + demo seed Peak Range expired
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
