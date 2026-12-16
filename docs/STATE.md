# Build State

**Current milestone:** Post-M5 polish — Demo seed quote PDFs + download (**in progress**)  
**Branch:** `cursor/demo-seed-quote-pdfs-1eda`  
**Last updated:** 2026-12-15 19:41 America/Denver

## Completed

### On master
- [x] Through demo seed second quote [#26](https://github.com/ALCARLnation/Depo/pull/26)

### This slice
- [x] Attach stub PDFs to seeded Demo Haul Subquotes
- [x] Quote PDF download route + package/show links
- [x] Specs + DEMO note

## Test output

```text
$ bundle exec rspec
107 examples, 0 failures

$ bundle exec brakeman --no-pager
0 security warnings
```

## Next atomic task

Open/merge PR. Candidates after: seed completed draft_from_similar Assist run (suggestions only), WebAuthn, expired-quote flags.

## Blockers / retry log

_(none)_
