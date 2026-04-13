# Anura OS App Store

App repository for the Anura OS Marketplace.

## Structure

```
├── apps.json       # Marketplace manifest consumed by Anura OS
├── apps/           # Zipped .app bundles
└── icons/          # App icons referenced by apps.json
```

## How to Add an App

1. Place your zipped `.app` bundle in `apps/`.
2. Place the app icon in `icons/`.
3. Add an entry to the `apps` array in `apps.json`:

```json
{
  "id": "my-app",
  "name": "My App",
  "description": "Short description.",
  "version": "1.0",
  "icon": "https://raw.githubusercontent.com/<USER>/<REPO>/main/icons/my-app.png",
  "url": "https://raw.githubusercontent.com/<USER>/<REPO>/main/apps/my-app.zip",
  "sha256": "<sha256-hex-digest-of-the-zip>"
}
```

4. Compute the SHA-256 hash of your `.zip` and set it in the `sha256` field:
   ```bash
   sha256sum apps/my-app.zip
   ```
5. Commit and push.

## Security Guidelines

- **Always include a `sha256` hash** for every app entry so consumers can verify download integrity.
- **Never commit secrets** (API keys, tokens, `.env` files) to this repository.
- **Verify URLs** point to files that actually exist before merging.
- **Review all PRs** — a malicious app entry could point to an attacker-controlled URL.
