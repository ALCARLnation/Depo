# Estimate workstation

Open Bids, choose a revision and use **Layout** for panel sides, density, toolbar configuration and named presets. Drag the panel edges or focus a separator and use the arrow keys. Drag tools, tabs and data column headers to reorder them. The first column stays fixed. Click a column header to cycle through ascending, descending and original sibling order. Use **Columns** to toggle fields. **More** keeps tools available when hidden. Below 901 pixels it also opens panels as drawers.

**Ctrl/Cmd+K** searches tools, navigation and visible rows. Explorer filtering searches all levels within the active tab. Click a tree label to select or a triangle to collapse. The inspector applies changed fields together. Blue cells indicate editable values. Grid edits save directly. The status bar reports the server response. Duplication still depends on the Workspace profile mapping for Ctrl+D. Revision contains CSV import, exports and freeze. Freeze remains irreversible.

## Components and boundaries

- Rails owns authentication, tenant and role checks, links, revision lifecycle and server-rendered workflows. The application layout provides shared chrome and revision navigation. Turbo navigates between modes. The estimate page opts out of Turbo caching so revisits fetch authoritative rows.
- Stimulus mounts React and connects the Rails assembly form to existing actions. BidGridApp owns the payload, Glide selection and patch transport. Workbench renders controls, a windowed hierarchy, panels, alternate row views and totals. Inspector edits go through the existing batch endpoint. Financial formatting groups string digits without rounding. Sorting compares decimal strings and traverses each group in order.
- CSS tokens and component rules live in studio.css. Glide requires canvas theme properties in BidGridApp. The inline SVG set shares a single geometry and stroke convention.
- layout.js validates local presentation settings. The le:studio:1 key is scoped by user ID and stores current and named layouts. Factory defaults restore the current layout while preserving named settings. Session storage remembers a tab and row ID per user and revision. Neither store supplies business data or additional permissions. The server WorkspaceProfile still determines available columns, conditional highlighting and shortcuts.

## Verification

Run the normal Rails and JavaScript suites with the repository tool versions. For the optional browser smoke test use a local isolated demo database, a running development server, Python Playwright and Chromium.

```sh
PORT=3010 CHROMIUM=/usr/bin/chromium python script/check_workstation.py
```

The following Chromium captures use the repository's seeded mass earthwork estimate.

| Viewport | Original | Workstation |
| --- | --- | --- |
| 1366 × 768 | [Before](before1366.png) | [After](after1366.png) |
| 1920 × 1080 | [Before](before1920.png) | [After](after1920.png) |
| 2560 × 1440 | [Before](before2560.png) | [After](after2560.png) |

## Scope and further work

Layout preferences are browser-local. Session restoration tracks selection, not exact scroll offsets or unsaved inspector drafts. Apply edits before navigating. The grid uses a single active revision. Independent comparison panes would require multiple isolated selection and write contexts in place of the existing window-level assembly and duplication hooks. There is no transactional undo API. Takeoff is outside the current product scope. Secondary Rails pages retain their own form layouts. Drag reordering remains pointer-based. Browser testing covered the seeded bid and a temporary in-memory 10,000-row filter check (about 330 ms including Playwright overhead). The unit suite covers 10,000-row sorting. Further work includes assistive technology testing, full-scale browser performance profiling and broader role-specific visual coverage.

## M6 authoring

See [Authoring a bid](AUTHORING.md) for hierarchy commands, saving, crew and quote behavior, pricing assumptions, deployment and the independently checked underground utility example.
