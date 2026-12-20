# Technical debt register

Severity reflects potential impact. A risk or unverified gate is not a confirmed defect. Update status with evidence in STATE.

|ID|Concern and impact|Severity|Relevant files|Resolution|Target|Status|
|---|---|---|---|---|---|---|
|TD01|Blanket pre-bond tax on cost plus markup and profit may misprice local work|High|app/services/calc/engine.rb|Agree taxable bases and test examples|M6.8|Known assumption|
|TD02|Quote snapshot plus retained self-perform may double count|High|app/services/bids/author.rb|Preview overlap and reconcile replacement explicitly|M6.8|Manual control|
|TD03|Large write latency and transaction occupancy may stall saves|High|app/services/bids/batch_patch.rb|Profile realistic concurrent writes|M6.9|Unmeasured|
|TD04|Same-revision clipboard limits reuse|Medium|app/services/bids/author.rb|Map source and parent IDs on reviewed successor copy|M6.6|Known limit|
|TD05|Freeze sets submitted and exports imply win|High|app/services/bids/freezer.rb, csv_exporter.rb, json_exporter.rb|Separate delivery and award with versioned exports|M6.6|Confirmed semantics|
|TD06|Windows bootstrap and launcher may fail on clean hardware|High|#71 Install.cmd, docs/PILOT.md|Run physical checklist|M6.4|Unverified|
|TD07|Original RLS gaps and irreversible upgrade threaten privacy or availability|Critical|db/schema.rb, #70 db/structure.sql, db/runtime.sql|Review restricted runner and rehearse restore with owned files|M6.3|Merged mitigation, deployment rehearsal pending|
|TD08|Grid focus and dialogs may exclude screen reader users|High|docs/workstation/README.md, script/check_authoring.py|Estimator walkthrough and regression coverage|M6.9|Unverified|
|TD09|Unversioned legacy writes cannot detect stale intent|High|app/services/bids/batch_patch.rb, docs/DECISIONS.md|Inventory callers and phase in required versions|M6.6|Known limit|
|TD10|WebAuthn deferred and privileged coverage needs review|High|docs/DECISIONS.md, app/models/user.rb|Verify MFA before sharing and assess identity options|M11.1|Deferred, shared-use gate applies earlier|
|TD11|Real proposal attachment needs restricted timestamp grant|High|#71 db/runtime.sql, script/check_tenant_boundary.rb|Verify only timestamp writable after restore|M6.4|Merged fix, Windows verification pending|
|TD12|Cleartext snapshots and abrupt exit risk exposure or loss|High|#71 pilot/control|Verify encrypted destination and recovery cadence|M6.4|Operator dependency|
