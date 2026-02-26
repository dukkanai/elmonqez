# Remote Updates Workflow

This document defines the production flow for automatic question-data updates.

## Endpoints
- Manifest: `https://elmonqez.online/updates/manifest.json`
- Packages: `https://elmonqez.online/updates/packages/<version>/<file>.json`

## Manifest schema
```json
{
  "data_version": "1.0.0",
  "published_at": "2026-02-23T12:00:00Z",
  "min_app_version": "1.0.0",
  "enabled": true,
  "rollout_percent": 100,
  "restore_strategy": "merge",
  "signature": "<hmac_sha256_hex>",
  "packages": [
    {
      "name": "core",
      "url": "/updates/packages/1.0.0/core.json",
      "sha256": "<sha256_hex>",
      "bytes": 123456,
      "tables": ["questions", "bank_question_axis"]
    }
  ]
}
```

## Signing
1. Build/prepare package JSON.
2. Compute package `sha256` and `bytes`.
3. Fill manifest with package metadata and set temporary `"signature": "placeholder"`.
4. Sign using:
```bash
cd apps/flutter_app
HOME=/tmp dart run tool/sign_manifest.dart /path/to/manifest.json
```
5. Upload signed manifest and packages to `elmonqez.online/updates`.

## Runtime behavior in app
1. `StartupCoordinator` triggers remote data update check.
2. `UpdateService` loads manifest, verifies signature, checks app/version/policy.
3. App downloads package and verifies package `sha256`.
4. App imports payload through `BackupService.importJson(..., strategy: manifest.restore_strategy)`.
5. App stores status in `updates_meta`:
   - `last_data_version`
   - `last_data_check_at`
   - `last_data_error`

## Safety rules
- `restore_strategy=merge` keeps existing rows and upserts incoming rows.
- `restore_strategy=replace` deletes only tables present in package payload, then imports.
- Use `replace` only for controlled full-table corrections (e.g. deleting removed questions).
- Invalid signature/hash rejects update before import.
- Failed checks are logged and recorded; startup continues.

## Rollout policy
- Start with `rollout_percent: 10`, then 50, then 100.
- Set `"enabled": false` in manifest for emergency stop.
