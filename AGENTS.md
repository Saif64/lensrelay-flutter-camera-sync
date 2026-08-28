# Repository guidance

- Scope: LensRelay Flutter camera and resilient-sync app only.
- Dart package: `lensrelay_camera_sync`.
- Android application ID: `dev.lensrelay.camera_sync`.
- Primary verification: `make verify`.
- Container verification: `make container-verify`.
- Keep generated builds, plugin registrants, signing keys, and release APKs out of ordinary Git history.
- Preserve the durable ordering: copy capture, persist manifest, then schedule work.
- The background entry point must remain top-level and annotated with `@pragma('vm:entry-point')`.

