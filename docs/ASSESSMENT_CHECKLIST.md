# LensRelay assessment checklist

This maps the Flutter task in the supplied four-page PDF to concrete code and verification evidence.

| PDF requirement | Code evidence | Verification |
|---|---|---|
| Custom `CameraPreviewScreen` | `camera_preview_screen.dart`, `CameraCubit`, `camera` plugin | Emulator preview and JPEG capture |
| Pinch-to-zoom | `onScaleStart/onScaleUpdate` -> clamped `setZoom` | Analyzer/release build; physical matrix recommended |
| Zoom slider | Vertical slider maps normalized position to hardware bounds | Rendered; emulator reported fixed 1x |
| Rounded back-camera controls | Capability-filtered presets and rear-camera switch | Rendered and source-audited |
| Tap focus + visual indicator | Normalized tap -> focus/exposure plus animated reticle | Reticle rendered; unsupported emulator metering handled |
| Multiple image batches | Draft list, persistent `enqueueBatch`, queue cards | Real 2-image batch plus multi-batch test |
| Pending uploads | `SyncCubit` + `UploadQueueScreen` | Pending screenshot with 0/2 retained |
| Background worker | Top-level Workmanager dispatcher and unique task | Android JobScheduler executed retry |
| Retain on failure/no internet | Capture copied to app support; retryable errors stay pending | File-backed test and emulator attempt one |
| Automatic retry | Connected constraint, exponential backoff, retry result | Same batch completed 2/2 on attempt two |
| Mock allowed because no API | `UploadGateway` + deterministic mock | First attempt always fails; second succeeds |

Additional safeguards: atomic manifest replacement, backup recovery, cross-isolate file lock, per-asset checkpoints, recovery from `uploading`, permanent/retryable separation, camera/app/tab lifecycle handling, and human-safe errors.

## Verification command

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --release
```

Recorded result on 2026-08-28: format check passed, analyzer found no issues, six tests passed, and the release APK built successfully.
