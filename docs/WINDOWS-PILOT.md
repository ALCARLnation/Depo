# Windows 11 x64 personal pilot · blank evidence sheet

Pending human acceptance. Use [PILOT](PILOT.md) as the procedure and [acceptance](ACCEPTANCE.md) as the gate. Copy this sheet for each run. Record pass, failure or blocked, an observation and a private evidence reference for every row. Never attach passwords, logs with identifiers, keys, databases or snapshots to a PR.

Record operator, UTC date, full source SHA, ZIP SHA-256, Windows build, CPU, RAM, free disk, WSL version, Debian release, browser version, monitor scale and backup medium. Use a fresh private test account and synthetic estimates only. In PowerShell use Get-FileHash on the downloaded ZIP and wsl -l -v to verify the input and Debian version. Have a second device on the same private network for the LAN denial check. Keep a separate known-good copy before fault tests.

|ID|Action and expected result|Observation / evidence|
|---|---|---|
|W01|Enable WSL2 on a clean physical PC. Reboot. Confirm fresh Debian 13, normal user and no preinstalled development dependencies.|Pending|
|W02|Extract ZIP to a path with spaces. Run Install.cmd. Verify complete downloads, masked password, explicit kit publication, PDF check and shortcut on the actual desktop. Repeat on a redirected desktop profile.|Pending|
|W03|Start from shortcut. Browser opens on loopback. Confirm no demo accounts. A second device cannot reach the Windows host on port 3471.|Pending|
|W04|Using the fixture account in PILOT, run the create scenario once on empty data. Verify rate 80 to 100, total 575.00, CSV content and readable North water main PDF. Save original bytes privately.|Pending|
|W05|Use keyboard through the grid and dialogs. Check saved layout at desktop scaling, focus after cancel and errors, and screen reader announcements.|Pending|
|W06|Wait for Saved. Finish jobs and press Enter. Verify backup path, completion and stopped endpoint. Reboot and compare both downloads and preferences. Repeat start and stop.|Pending|
|W07|Verify external volume encryption and NTFS access restrictions. Test disconnected and full disposable media separately. Expect explicit failure, no misleading success and prior backup intact. Reconnect and verify a new backup.|Pending|
|W08|On copies only, test corrupt snapshot and occupied target rejection. Restore trusted snapshot to a new private home. Compare exports byte for byte, sign-in, attachments, rates, preferences and totals.|Pending|
|W09|Reinstall reviewed ZIP with existing synthetic state. Verify pre-update snapshot, restricted runtime, PDF check and unchanged workspace. Record both SHAs. A same-version replay does not establish cross-version upgrade support.|Pending|
|W10|On disposable data exercise retention and abrupt exit. Record last recoverable edit, confirm prior snapshot survives and recover using matching release. Never count an interrupted exit as a completed backup.|Pending|

Stop on unexpected external accessibility, unclear storage destination, missing records or divergent totals. Preserve originals. Record first failure, attempted resolutions, last known good version and owner decision. Close only with dated human signoff and linked results. This sheet alone cannot confer acceptance.
