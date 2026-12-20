# Protection requirements

Requirements apply even when a feature is optional. No certification or production readiness is asserted.

## Universal controls

- Authenticate inside the selected company. Require strong hashed passwords, rate limits, expiring single-use reset, privileged MFA and verified recovery. Rotate sessions on login and privilege changes, enforce idle and absolute expiry, revoke on logout or compromise, protect cookies and require CSRF checks. Reauthorize every server action and job. Viewers read only, estimators edit drafts, admins manage company standards. Restrict connector administration to MFA-verified owner/admin.
- Bind trusted company context to transaction and Rails scope. Require deny-by-default row policies, paired parent constraints, private file ownership and authenticated downloads. Test cross-company requests, workers, caches, exports and revoked tokens. Separate migration owner, backup, setup and restricted runtime roles. Never run web as database owner or bypass policies for recovery convenience.
- Generate separate credentials per installation and service. Keep secrets outside source and logs, rotate after exposure. Never commit credentials, customer data, confidential records or production secrets. Use synthetic automated acceptance data. Minimize collection, limit retention and access to bids, pricing, rationale and personal information. Review legal holds before deletion.
- Validate type, size, expanded limits and ownership of documents. Quarantine suspicious content, sandbox parsers and renderers, block active content and external fetches. Treat document instructions as untrusted. Lock dependencies, review advisories and licenses on updates and regularly, patch with regression checks.
- Keep tamper-resistant audit records of actor, company, time, source, decision, revision, export and agent action without secrets. Connector off by default, scoped revocable tokens, kill switch, read and propose only. Keep rationale tenant-private. No external transfer without owner and company approval of provider, data, retention, training restrictions, costs and exit plan. Redact inputs, validate outputs and require authorized human approval before consequential changes.
- Encrypt backup storage, restrict operators and keep an independent copy. Restore matching databases, files and keys into isolation. Verify counts, grants, attachment access, denial tests, totals and exports before reopening. Record restore duration and last recoverable point.

## Deployment gates and outstanding evidence

**Local personal** — Private patched OS account, encrypted disk and external media, loopback only, no demo credentials. Pilot archives include cleartext signing key and sessions. Checksums do not prove authenticity. Graceful stop can be skipped. Verify destination, physical Windows privacy, offline recovery and dependency bootstrap. Local email recovery unavailable. Same-user compromise remains outside role isolation.

**Private company** — Additionally require managed TLS, network segmentation, named accounts, enforced privileged MFA and recovery, centralized secret rotation, access reviews, offboarding, audit monitoring, scheduled encrypted backups and rehearsed recovery objectives. Validate #70 migration and #71 attachment grants before use. Connector TOTP does not demonstrate full admin coverage. WebAuthn deferred. Session policy and these operational controls need evidence.

**Commercial multi-company** — Additionally require independent tenant isolation assessment including storage and support access, abuse limits, monitored patch deadlines, customer export and erasure procedures, incident notification, privacy agreements, availability objectives and tested disaster recovery. All commercial gates pending. Report exposure privately to the owner, contain access, preserve sanitized evidence and verify remediation before restoring service.
