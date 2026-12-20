# Living Estimate personal pilot

**Windows 11 x64 target, unverified on Windows.** Use synthetic jobs until the Windows checklist below passes. The production Rails process, database and real PDF workflow have run on Debian 13 Linux. This is a source installer for one person with a private computer account.

## Install

1. Use an up-to-date Windows 11 PC with virtualization enabled and internet for setup. In administrator PowerShell run `wsl --install -d Debian`. Reboot if asked. Open Debian and create a normal Linux user and password. Use a fresh Debian 13 distribution with sudo. Check `wsl -l -v` in PowerShell for Debian version 2 and `cat /etc/os-release` in Debian for release 13. Avoid reusing a development distribution.
2. Download the reviewed revision as a GitHub source ZIP, extract to a local Windows folder such as `C:\LivingEstimate`, and double-click **Install.cmd** beside Gemfile. Keep the folder for these instructions. The installer asks for your Linux sudo password to install packages. Let the build finish.
3. Enter the company name, owner email and a unique password twice. Password entry is hidden. Choose whether to hide standby rates and approve publication of the starter Civil Kit. Its example rates require review before pricing work. No sample projects or demo accounts are loaded. Save credentials securely. Local password recovery email is unavailable.
4. Wait for the Chromium PDF check and installation confirmation. Double-click **Living Estimate** on the desktop. Keep its console open. The browser should open automatically. If needed visit [sign in](http://127.0.0.1:3471/session/new?tenant_slug=personal). Use company slug **personal**, your email and password. Create a bid from Bids.
5. Wait for **Saved** after edits. Finish pending jobs, then press **Enter** in the launcher window. Wait for backup confirmation and shutdown. Closing a browser tab leaves the program running. Killing the window or powering down can skip backup.

## Protect your work

The default keeps 14 completed snapshots under `~/.living-estimate/backups`. Shutdown and updates trigger backups. There is no timer during a long session. Stop regularly. A copy inside WSL will be lost if you unregister Debian. Use an encrypted, private external drive and a dedicated directory for this installation only. Snapshots contain business records, attachments, sessions and the Rails signing key in clear text. Never upload them to support.

In Debian, with the launcher closed, customize the next backups and make one now. Substitute your own mounted drive path. Verify the drive is mounted before each use.

```bash
cd ~/living-estimate
echo /mnt/e/EstimateBackups > ~/.living-estimate/destination
echo 30 > ~/.living-estimate/retention
pilot/control backup
```

Retention counts completed snapshots in that directory. Valid counts are 1 through 9999. Older snapshots are pruned after successful publication. Move archival copies outside that folder. A failure leaves prior snapshots intact and may leave a hidden .partial folder. Check free space, drive mount and write permissions, then retry. Check the printed destination.

## Restore drill

Close the launcher. Use only trusted, complete snapshots. Checksums detect accidental corruption. They cannot authenticate a backup. Restore into a **new** private Linux path. Replace the example snapshot name with the printed one.

```bash
cd ~/living-estimate
PILOT_HOME="$HOME/le-recovery" pilot/control restore /mnt/e/EstimateBackups/le-REPLACE
PILOT_HOME="$HOME/le-recovery" pilot/control start
```

Sign in, inspect kit rates, preferences, estimates and totals, export CSV and download a proposal. Compare to saved originals. Press Enter to stop. To adopt a verified recovery, first preserve the original with a unique name and move the recovery while both are stopped.

```bash
cd ~
test ! -e le-before-recovery && mv -T .living-estimate le-before-recovery && mv -T le-recovery .living-estimate
```

Reconfigure backup destination and retention. On a replacement PC install the same reviewed release first and follow this drill. Never combine a database and files from different snapshots.

## Updates and troubleshooting

Finish jobs, stop, verify the latest snapshot and keep the previous source ZIP. Extract the new revision separately and run Install.cmd again. It builds a fresh release, snapshots existing data, runs Rails database preparation and grants, checks the restricted login and renders a PDF before switching the desktop target. Never run demo tasks on pilot data. For pre-M6.3 databases follow [TENANCY.md](TENANCY.md) separately. No automatic major PostgreSQL upgrades.

- If installation fails, read the first error above the line number. Check Debian version, network, sudo, free space and package availability. Rerun Install.cmd after correcting the problem. A failed migration blocks startup. Preserve data and logs and recover a verified snapshot with matching code if necessary. Never remove policies or run the server as owner.
- In Debian run `~/living-estimate/pilot/control check` while stopped. Review `~/.living-estimate/server.log` and `postgres.log` privately. Check port 3471, WSL localhost forwarding and Chromium sandbox support. Keep the sandbox enabled. If an unexpected shutdown leaves a PID file, verify no server is running before troubleshooting with an administrator.
- Database files, keys and uploads live outside releases. Keep the entire Linux account private. All processes run as the same OS user, so role separation protects against application mistakes and does not isolate malicious code running as that user. No LAN sharing, TLS termination, SMTP or unattended cloud backup is configured.

## Reproduction and release gate

Use `git archive --format=zip -o LivingEstimate.zip HEAD` from a reviewed checkout. The build uses Debian 13 repositories, Ruby 3.3, PostgreSQL 17, Chromium, Node 22.24.0, Bundler 2.5.22, Yarn 1.22.22 and the checked-in locks. OS package revisions move with security updates. See [decisions](DECISIONS.md) for alternatives and licensing.

On Debian with the dependencies and production assets built, use a disposable empty PILOT_HOME, run `pilot/control install`, enter owner@example.org with a fresh test password and start the pilot. In a second terminal with Python Playwright installed, set FIXTURE_PASSWORD to the same test password using `read -rs FIXTURE_PASSWORD; export FIXTURE_PASSWORD`. Create a private empty comparison folder. Run `python script/check_pilot.py create /path/to/comparison` once. This freezes the first bid and assumes fresh IDs. Stop, restart and use `python script/check_pilot.py compare /path/to/comparison`. Repeat compare after restoring into a second home and running `pilot/control update` there. Check retention with KEEP_BACKUPS=1 and repeat backup. A corrupt snapshot or occupied target must fail. Never run the create test on working data.

**Physical Windows checks outstanding** — clean WSL enablement, full dependency download and source build, console password masking, desktop creation under redirected desktops, browser handoff, Windows-only loopback reachability and LAN refusal, reboot persistence, graceful stop, unplugged and full drives, NTFS backup permissions, update and restore with byte comparisons, PDF viewing and workstation keyboard/layout checks. No Windows compatibility claim until these pass.
