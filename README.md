# LensRelay

**Capture now. Deliver when the network is ready.** LensRelay is a Flutter camera and resilient-sync app built for the Senior App Developer Technical Assessment. It provides custom rear-camera controls, durable multi-image batches, an observable pending queue, and operating-system-managed background retry without discarding failed captures.

Public repository: **[Saif64/lensrelay-flutter-camera-sync](https://github.com/Saif64/lensrelay-flutter-camera-sync)**  
Release APK: **[lensrelay-camera-sync-v1.0.0.apk](https://github.com/Saif64/lensrelay-flutter-camera-sync/releases/download/v1.0.0/lensrelay-camera-sync-v1.0.0.apk)**

## Assessment coverage

| Requirement | LensRelay implementation |
|---|---|
| Custom `CameraPreviewScreen` | Flutter `camera` plugin with custom overlay UI |
| Pinch, slider, rounded zoom buttons | All inputs converge on one hardware-clamped zoom method |
| Available rear cameras | Rear-camera filtering and switch control when more than one exists |
| Tap focus + visible indicator | Normalized focus/exposure point plus animated reticle and graceful unsupported state |
| Multiple image batches | Durable captures grouped into persistent batch manifests |
| Pending uploads | Pending/completed queue with per-batch file progress and errors |
| Background worker | Workmanager unique task with network, battery, storage, and backoff policy |
| Retain on low bandwidth/no internet | JPEGs are copied out of camera cache before queueing; retryable failures remain pending |
| Retry without user intervention | Worker returns retry and the OS reschedules under its constraints |
| No API supplied | Narrow `UploadGateway` seam with a deterministic failure-then-success mock |

## Project structure / approach

LensRelay uses a small layered BLoC/Cubit architecture: `CameraCubit` owns foreground camera hardware and the draft batch, while `SyncCubit` projects the durable queue that can also change in a background isolate. `BatchStore`, `SyncEngine`, and `SyncScheduler` form the persistence/retry pipeline, and the worker deliberately opens those services without depending on the widget tree.

```text
lib/
├── main.dart
├── app.dart
├── core/theme/lens_relay_theme.dart
└── features/
    ├── camera/
    │   ├── application/camera_cubit.dart
    │   └── presentation/camera_preview_screen.dart
    └── sync/
        ├── application/
        │   ├── sync_cubit.dart
        │   └── sync_scheduler.dart
        ├── data/
        │   ├── batch_store.dart
        │   ├── mock_upload_gateway.dart
        │   └── sync_engine.dart
        ├── domain/upload_batch.dart
        └── presentation/upload_queue_screen.dart
```

### Durable capture and retry flow

```mermaid
flowchart LR
    UI[CameraPreviewScreen] --> Cubit[CameraCubit]
    Cubit -->|takePicture| Cache[Camera cache]
    Cache -->|copy first| Files[Application support/captures]
    Cubit -->|enqueue metadata| Store[Locked atomic BatchStore]
    Cubit --> Scheduler[SyncScheduler]
    Scheduler --> Worker[WorkManager / BGTaskScheduler]
    Worker --> Engine[SyncEngine]
    Engine --> Gateway[UploadGateway]
    Engine -->|checkpoint every asset| Store
    Store --> Queue[SyncCubit + UploadQueueScreen]
```

The order is intentional: durable file copy, then durable manifest, then background scheduling. If scheduling or upload fails, the images and queue still exist.

## Screenshots

| Custom camera | Tap-focus feedback |
|---|---|
| <img src="docs/screenshots/camera.png" alt="LensRelay custom rear-camera preview" width="280"> | <img src="docs/screenshots/focus.png" alt="LensRelay focus indicator and capability message" width="280"> |

| First attempt retained | Automatic retry completed |
|---|---|
| <img src="docs/screenshots/retry-pending.png" alt="LensRelay pending batch after deterministic timeout" width="280"> | <img src="docs/screenshots/synced.png" alt="LensRelay batch completed by background retry" width="280"> |

The Android emulator exposed only fixed `1x` zoom and rejected metering points. LensRelay correctly filters unsupported presets and reports the focus limitation instead of inventing capability or crashing; physical devices expose their actual ranges.

## How to run

Requirements:

- Flutter 3.44.6 / Dart 3.12.2, or a compatible newer stable toolchain
- Android SDK and an Android camera device/emulator
- Xcode and iOS platform components for an iOS run

```bash
git clone https://github.com/Saif64/lensrelay-flutter-camera-sync.git
cd lensrelay-flutter-camera-sync
flutter pub get
flutter analyze
flutter test
flutter run
```

Build the requested Android release APK:

```bash
flutter build apk --release
```

Demo the resilience path:

1. Capture at least two images.
2. Tap **Queue batch**.
3. Open **Uploads**.
4. Attempt one times out by design; the batch remains pending and local.
5. Leave the app open or background it; WorkManager retries automatically when allowed.
6. Observe the same batch complete on attempt two.

## Verification record

Verified on 2026-08-28:

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | Passed |
| `flutter analyze` | No issues found |
| `flutter test` | 6 passed |
| `flutter build apk --release` | Passed |
| APK signature | APK Signature Scheme v2, one assessment signer |
| Emulator flow | Real JPEG capture; 2-file batch retained after attempt one; OS worker completed 2/2 on attempt two |

The current `workmanager_android` dependency prints a forward-looking built-in-Kotlin migration warning with Flutter 3.44.6. The present release build succeeds; recheck the plugin changelog when upgrading Flutter or Android Gradle Plugin.

The Android release uses debug signing only so the assessment APK is installable. A production pipeline must inject a protected release key.

## Generative AI usage

OpenAI Codex was used to extract requirements, implement and review the camera/sync pipeline, produce tests/documentation, and run a requirement audit. Generated code was not accepted by inspection alone: analyzer, tests, release compilation, APK signature inspection, and a real emulator capture/background-retry flow were used as evidence.

Essential prompt history, condensed:

1. “Extract every Flutter camera, batching, pending-upload, retention, and background-retry requirement from all four PDF pages; invent no backend contract.”
2. “Build a custom rear-camera experience whose pinch, slider, presets, focus point, camera switching, lifecycle, and errors respect real hardware capabilities.”
3. “Persist camera output before queueing; make multiple batches survive process death; use atomic storage and cross-isolate locking; checkpoint each successful image.”
4. “Use a deterministic mock that fails once and then succeeds so WorkManager retry is visible and testable.”
5. “Run formatting, analyzer, file-backed unit tests, release build, install/capture/retry acceptance, and document honest Android/iOS limitations.”

## Error and durability model

| Failure | Durable state | Worker result | Recovery |
|---|---|---|---|
| No usable network / timeout | `pending` with message | retry | OS backoff or Retry now |
| Process death during upload | `uploading` plus asset checkpoints | next run resumes | automatic |
| Missing/invalid local asset | `failed` | success to avoid a loop | explicit repair/retry |
| Scheduler registration failure | batch is still persisted | no worker created | Retry now |
| Main manifest corrupt/missing | backup manifest | normal if backup valid | automatic |

Each successful asset is persisted immediately. If image 2 of 5 fails, the next attempt starts at image 2 instead of resending image 1. A production API still needs idempotency because the server may accept an image just before the client loses power.

## Senior-level trade-offs

- **Why two Cubits?** Camera state is high-frequency and hardware/lifecycle-bound; sync state is durable and can change outside the UI isolate. Separate ownership limits coupling and rebuild scope.
- **Why JSON instead of a database?** The bounded queue is small and read as a whole. `dart:io` + `dart:convert`, atomic rename, backup, and a file lock solve the present problem; SQLite/Drift is the scale-up path for queries and migrations.
- **Why no `connectivity_plus`?** A network-type event does not prove internet reachability. WorkManager supplies the scheduling constraint, while real upload exceptions determine retry.
- **Is WorkManager exactly timed?** No. Constraints, Doze, quotas, backoff, battery policy, and the OS decide execution time. The design promises durable eventual opportunity, not a specific second.
- **Why a deterministic mock?** The assessment explicitly supplies no API. Determinism proves the failure/retry path without fake endpoints or flaky randomness.
- **Does a file lock guarantee exactly once?** No. It prevents local manifest races. Network exactly-once semantics require server idempotency; the realistic model is at-least-once attempts with idempotent handling.

## Platform note

Android uses WorkManager/JobScheduler. iOS configuration includes camera permission, processing background mode, and the permitted BGTaskScheduler identifier, but iOS decides when background work runs. An iOS binary build was attempted on the handoff machine; local Xcode reported that its iOS 26.5 platform component was unavailable, so no iOS binary is claimed.

## Further reading

- [Architecture](docs/ARCHITECTURE.md)
- [Assessment checklist](docs/ASSESSMENT_CHECKLIST.md)
- [Interview and learning guide](docs/INTERVIEW_GUIDE.md)
- [Flutter camera package](https://pub.dev/packages/camera)
- [Flutter Workmanager package](https://pub.dev/packages/workmanager)
- [Android persistent work](https://developer.android.com/develop/background-work/background-tasks/persistent)
