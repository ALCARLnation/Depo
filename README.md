# Household Emergency Binder (PWA)

Fully offline Progressive Web App that turns the Household Emergency Preparedness Binder into an interactive, persistent, mobile-first tool. All data stays on the device — no account, no cloud.

## Features

- Offline-first PWA with service worker (installable on iPhone/Android)
- IndexedDB persistence for checklists, forms, inventory, and logs
- Navigation matching the binder Table of Contents
- Red **IN AN EMERGENCY, START HERE** quick-start box on Home
- Export / import full JSON backup
- Search across sections, inventory, contacts, and logs
- Print-friendly quick cards and log tables
- Strong focus on Section 8 (Well & Cistern) and Section 11 (Logs)

## Run locally

Serve the folder over HTTP (required for service workers):

```bash
python3 -m http.server 8080 --bind 127.0.0.1
```

Open `http://127.0.0.1:8080` on your phone (same network) or desktop. Use the browser’s **Add to Home Screen** / **Install** for a full-screen app.

## Backup

Use **Export JSON backup** on the Home screen. Store the file somewhere safe (encrypted drive, printed QR of a short file, etc.). **Import JSON** restores it.

## Disclaimer

This app is a general household planning guide. It is not medical, legal, or electrical advice. Follow manufacturer manuals, local code, and licensed professionals.
