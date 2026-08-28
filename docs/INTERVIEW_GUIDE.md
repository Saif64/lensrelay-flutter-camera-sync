# LensRelay interview and learning guide

Learn the ownership and durability story. A senior answer explains what survives each failure, not just which package was used.

## 60-second defense

> LensRelay separates foreground camera state from durable synchronization. `CameraCubit` owns camera initialization, lifecycle, real hardware zoom limits, focus, capture, and the current draft. Every capture is copied from camera cache into application-support storage before queueing. `BatchStore` persists multiple batches with atomic replacement, backup recovery, and an operating-system file lock shared by foreground and background isolates. A top-level WorkManager callback constructs `SyncEngine` without a widget tree, checkpoints every successful asset, returns retry for transient failures, and leaves permanent failures for explicit action. Because the assessment provides no API, the gateway deterministically times out on attempt one and succeeds on attempt two. I proved the flow with six file-backed tests, analyzer, release build, and an emulator run where the OS worker completed the retained 2-image batch.

## The complete flow

```text
camera gesture/button
      -> CameraCubit
      -> CameraController
      -> takePicture() temporary XFile
      -> copy into app-support/captures
      -> foreground draft
      -> BatchStore queued manifest
      -> SyncScheduler unique work
      -> OS launches background isolate
      -> SyncEngine
      -> UploadGateway
      -> checkpoint each successful asset
      -> SyncCubit rereads durable truth
      -> UploadQueueScreen
```

## 1. Bootstrap

Before `runApp`:

1. Flutter bindings are initialized.
2. `BatchStore.open()` creates storage and capture directories.
3. Workmanager registers the top-level callback dispatcher.
4. `availableCameras()` is queried; startup failure becomes an empty list rather than a crash.
5. `LensRelayApp` constructs `CameraCubit` and `SyncCubit`.

The background callback cannot reuse those Cubits. WorkManager may start a new Dart isolate when the foreground app does not exist.

## 2. Camera state machine

`CameraCubit` filters `CameraDescription` values to `CameraLensDirection.back`. It disposes any old controller, initializes high-resolution JPEG with audio disabled, sets flash off, reads min/max zoom, and emits ready state.

`_initializing` prevents two lifecycle/tab events from opening controllers concurrently. `_visible` prevents reopening while Uploads is selected.

The controller is disposed when:

- the app pauses, hides, or becomes inactive;
- the user leaves Capture;
- the active rear camera changes; or
- the Cubit closes.

It is recreated when Capture becomes visible again. This avoids camera contention and background battery use.

## 3. Zoom

All controls use the same rule:

```text
requested -> clamp(minZoom, maxZoom) -> CameraController.setZoomLevel
```

Pinch stores a base value at gesture start:

```text
requested zoom = base zoom * gesture scale
```

The vertical slider converts between zoom and percentage:

```text
percentage = (zoom - min) / (max - min)
zoom       = min + percentage * (max - min)
```

If `max == min`, the slider safely becomes a disabled zero-range control. Presets are derived from the device bounds; unsupported `0.5x`, `2x`, or `3x` values are not shown.

## 4. Tap focus

The screen receives a tap in preview-local pixels. It divides x by width and y by height, clamps both to `0..1`, shows the reticle immediately, then requests focus and exposure points.

The optimistic indicator gives instant feedback while hardware work is asynchronous. It disappears after 850 ms. Unsupported metering maps to a readable capability message.

On a physical-device matrix, test the corners and both orientations. If the preview becomes cropped, the coordinate transform must match the crop rather than blindly dividing the full widget.

## 5. Capture durability

`takePicture()` normally returns a cache/temporary path. Cache is not a queue.

`BatchStore.importCapture()`:

1. verifies the source exists;
2. creates a collision-resistant time + secure-random filename;
3. copies the JPEG into application-support `captures/`;
4. deletes the temporary source when safe; and
5. returns the durable path.

Only then is the path added to the draft. This prevents operating-system cache cleanup from deleting queued evidence.

## 6. Draft versus queued batch

- A **draft** is an in-memory group the user is still composing.
- A **queued batch** has persistent metadata and can be processed without the foreground UI.

Queueing order:

1. write batch metadata;
2. clear the draft only after persistence succeeds;
3. schedule background work;
4. if scheduling fails, keep the already-durable batch and offer retry.

The captured files are durable before Queue; draft membership itself is guaranteed only after Queue. State this limitation honestly.

## 7. Manifest safety

The simplified manifest looks like:

```json
[
  {
    "id": "timestamp-random",
    "status": "pending",
    "attemptCount": 1,
    "lastError": "Mock low-bandwidth timeout",
    "assets": [
      {"path": ".../captures/a.jpg", "uploaded": false},
      {"path": ".../captures/b.jpg", "uploaded": false}
    ]
  }
]
```

A write is temporary file -> flush -> rename. Readers see an old complete manifest or a new complete manifest, rather than half-written JSON. A backup recovers a missing/corrupt main manifest.

The foreground isolate may enqueue at the same time the background isolate marks an asset uploaded. Both processes could otherwise read version A and overwrite each other with different version B. The exclusive OS `FileLock` serializes the complete read-modify-write.

JSON is sufficient because this bounded queue is small and read as a whole. SQLite/Drift becomes appropriate for a large searchable queue, schema migration, relational constraints, or streamed queries.

## 8. WorkManager

`SyncScheduler` creates one unique task:

- keep prevents duplicate normal scheduling;
- replace requests a fresh manual retry;
- constraints require connected network, battery not low, and storage not low;
- exponential backoff begins at the platform minimum.

`callbackDispatcher` is top-level and annotated `@pragma('vm:entry-point')`. The OS must be able to find it after release tree shaking without any widget instance.

Returning `false` asks WorkManager to retry according to policy. Returning `true` completes that run. The manifest remains the UI source of truth; WorkManager's boolean is not the batch status model.

WorkManager is eventually scheduled under constraints, not exactly timed. Doze, quotas, battery optimization, OEM policy, and backoff affect execution.

## 9. Deterministic mock

No API endpoint, auth contract, or response schema was supplied. Inventing them would create fake requirements.

The policy is:

- missing local file -> permanent failure;
- first batch attempt -> retryable timeout;
- second or later attempt -> success.

This makes the evaluator see the same resilience path every time. Random failure would make tests and demos flaky.

## 10. Per-asset checkpointing

At the start of a run, the batch becomes `uploading` and attempt count increases. For every not-yet-uploaded asset:

1. call the gateway;
2. on success, set `uploaded = true`;
3. persist immediately;
4. continue.

If asset 2 fails after asset 1 succeeds, the next attempt skips asset 1. A real server still needs an asset idempotency key because power could fail after server acceptance but before local checkpoint persistence.

## 11. Error classes

- `RetryableUploadException`, socket, timeout -> pending and automatic retry.
- `PermanentUploadException` -> failed and no automatic battery-draining loop.
- left-over `uploading` after process death -> eligible to resume.
- scheduler/camera/platform exceptions -> human-safe messages, not raw stack traces.

Manual Retry moves failed state back to pending, schedules work, and refreshes the UI.

## 12. Android versus iOS

Android WorkManager is backed by platform scheduling such as JobScheduler and can outlive the app process.

On iOS, Workmanager uses BGTaskScheduler. The app declares camera permission, processing mode, and the permitted task identifier, but iOS controls when or whether background opportunity occurs. Never promise Android-equivalent timing.

## Common questions

### Why two Cubits?

Camera state is foreground, high-frequency, and hardware-bound. Sync state is durable and may change outside the UI isolate. Separate Cubits keep ownership and rebuild scope clear.

### Why not upload immediately after every photo?

The task requires batches and resilient background sync. Immediate upload couples camera latency to network quality, increases battery use, and discards grouping intent. Persist first; schedule second.

### What happens with no internet?

The manifest and JPEGs already exist. The OS waits for a connected network. A captive portal or bad connection can still fail; SyncEngine keeps the batch pending and requests retry.

### What if the user kills the app?

Queued metadata and files survive. The worker starts its own isolate and reads them. An unqueued draft's grouping is not persisted, although its captured files were copied durably.

### What if the process dies mid-upload?

Uploaded asset checkpoints survive. A batch left as `uploading` is resumable, and completed assets are skipped.

### Can two workers run?

Unique work prevents normal duplication. The file lock protects foreground/background overlap. A real backend must still enforce idempotency.

### Why poll the manifest in SyncCubit?

Isolates do not share ordinary heap objects. The queue is tiny, so a periodic locked read is the simplest bridge from background durable truth to foreground UI. A larger app should use database streams or platform notifications.

### Why not `connectivity_plus`?

Connectivity type does not prove internet reachability. The OS constraint determines when to try; the actual upload result determines success/retry.

### How do you replace the mock?

Implement `UploadGateway`, inject it in the background callback, and map HTTP outcomes into retryable/permanent errors. Add auth refresh, idempotency keys, checksums, server receipts, timeouts, redacted observability, and contract tests.

### Does the file lock mean exactly once?

No. It prevents local lost updates. Distributed exactly-once is not assumed; use at-least-once attempts with server idempotency.

## What each test proves

1. Failure retains local batch/file and the next attempt completes.
2. Reopening storage preserves the queue.
3. More than one batch survives.
4. Backup recovers a broken/missing main manifest.
5. Partial progress resumes without duplicating a checkpointed asset.
6. Permanent failure waits instead of looping.

These tests use real temporary files, exercising JSON, rename, lock, backup, and existence checks together.

They do not prove physical-camera focus/zoom across manufacturers, iOS scheduler timing, or a real server contract.

## File-by-file speaking map

- `main.dart`: foreground bootstrap and background entry point.
- `app.dart`: Cubit construction, theme, tabs, and camera visibility.
- `camera_cubit.dart`: hardware lifecycle, controls, capture, and draft state machine.
- `camera_preview_screen.dart`: custom gesture/control presentation.
- `upload_batch.dart`: serializable durable state and asset checkpoints.
- `batch_store.dart`: durable copy, locked atomic manifest, and recovery.
- `mock_upload_gateway.dart`: backend seam plus deterministic behavior.
- `sync_engine.dart`: resumable, error-classified checkpoint loop.
- `sync_scheduler.dart`: unique work, constraints, and backoff.
- `sync_cubit.dart`: foreground projection of background-updated truth.
- `upload_queue_screen.dart`: pending/completed/progress/error rendering.

## Three-minute demo

1. Show camera controls and explain capability clamping.
2. Tap focus and capture two images.
3. Queue the draft and open Uploads.
4. Show attempt one pending with files retained.
5. Wait for automatic WorkManager retry or use Retry now.
6. Show the same batch at 2/2 and explain the per-file checkpoints.

## Honest limitations

- The transport is a deterministic mock because no API was provided.
- The assessment APK is not production-signed.
- The emulator camera had fixed 1x and rejected metering; a physical-device matrix remains necessary.
- iOS configuration exists, but local Xcode lacked the iOS 26.5 platform component, so no iOS binary is claimed.
- Draft grouping is not persisted until Queue, although captures themselves are durable.
- Docker configuration is supplied but Docker was unavailable on the handoff machine.

Always pair a limitation with its production evolution. That is senior engineering, not weakness.
