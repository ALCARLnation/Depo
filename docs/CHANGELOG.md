# User-visible changes

## Merged through #69
- #67 introduced configurable panels, command search and saved workstation layouts.
- #68 restricted writes by role and detects stale workstation saves.
- #69 added hierarchy editing, crew and quote snapshots and pricing controls.

Record future merged changes with PR, upgrade impact and recovery instructions. Keep unreleased work separate from published releases.

## Merged · 2026-12-20

- #70 binds access to one company per transaction and rejects invalid estimate inputs. Existing databases need separate migration, grant and recovery steps. Read [TENANCY](TENANCY.md) before upgrading. The hardening migration is irreversible.
- #71 adds the personal installer, launcher, snapshots, fresh restore and real PDF check. Follow [PILOT](PILOT.md) with synthetic data. Physical Windows verification remains pending.
