# LensRelay architecture

## Boundary map

```mermaid
flowchart TD
    Screen[CameraPreviewScreen] -->|events| Camera[CameraCubit]
    Camera --> Controller[CameraController]
    Camera -->|durable copy + enqueue| Store[BatchStore]
    Camera --> Scheduler[SyncScheduler]
    Scheduler --> Worker[OS background isolate]
    Worker --> Engine[SyncEngine]
    Engine --> Gateway[UploadGateway]
    Engine -->|asset checkpoint| Store
    Store --> Sync[SyncCubit]
    Sync --> Queue[UploadQueueScreen]
```

Camera and synchronization are separated because their lifecycles differ. `CameraCubit` exists for foreground hardware interaction. `SyncCubit` is only a UI projection of persistent state, while the operating-system worker constructs `BatchStore`, `SyncEngine`, and `UploadGateway` independently in a background isolate.

## Camera lifecycle and controls

`CameraCubit` filters to rear cameras, creates a high-resolution JPEG controller with audio disabled, and queries actual minimum/maximum zoom. Every zoom source calls one clamped `setZoom()` method:

- pinch uses `baseZoom * gestureScale`;
- the vertical slider maps `0..1` onto the hardware range; and
- rounded presets submit exact candidates.

Presets are built from actual capability bounds, so `0.5x` is not shown on hardware that cannot provide it.

Tap focus converts preview-local coordinates into normalized `0..1` points, displays the reticle immediately, and requests both focus and exposure. Unsupported metering becomes a human-safe message. The controller is disposed on app pause, Capture-tab exit, camera switch, or Cubit close, then safely recreated on resume.

## Durable capture transaction

`takePicture()` returns camera-managed temporary storage. LensRelay never persists that path directly:

```text
takePicture
  -> copy JPEG to application-support/captures
  -> add durable path to the foreground draft
  -> persist a queued batch manifest
  -> schedule background work
```

If scheduling fails, the manifest and images already exist. Draft membership is foreground-only until Queue is tapped, but captured files are copied durably immediately.

## Batch storage and isolation

`BatchStore` owns:

- `captures/<unique-id>.jpg`;
- `upload-queue.json`;
- `upload-queue.backup.json`; and
- `upload-queue.lock`.

Each read-modify-write holds an exclusive operating-system file lock because foreground and worker isolates do not share memory. A manifest write uses temporary file -> flush -> rename. A backup recovers a missing or malformed main manifest.

Each asset has its own uploaded checkpoint. A process death after three of five images therefore resumes at image four.

## Background worker contract

`SyncScheduler` registers unique work:

- normal scheduling uses keep to prevent worker storms;
- manual retry uses replace;
- constraints require connected network, battery not low, and storage not low; and
- exponential backoff begins at the platform minimum.

The callback is top-level and marked `@pragma('vm:entry-point')` so the OS can launch it after tree shaking and without a widget tree.

Worker outcomes:

- retryable batch remains -> return failure/retry to WorkManager;
- all eligible work completes -> return success;
- only permanent/manual-action failures remain -> return success to avoid an automatic loop.

Network constraints are scheduling hints, not proof that DNS, a captive portal, or a server will work. Runtime exceptions still define retry.

## Error taxonomy

| Error | Batch state | Automatic behavior |
|---|---|---|
| Timeout/socket/mock bandwidth | pending | retry with OS backoff |
| Process death while uploading | uploading + checkpoints | next worker resumes |
| Missing/invalid asset | failed | wait for explicit retry/repair |
| Scheduler failure | already-persisted pending | expose Retry now |
| Corrupt/missing main manifest | backup recovery | continue when backup is valid |

## Mock-to-production seam

`UploadGateway.upload(File, attempt:)` is deliberately narrow. The deterministic assessment mock fails attempt one and succeeds on attempt two. A production adapter can add authenticated multipart or pre-signed uploads, stable idempotency keys, checksums, timeouts, response receipts, retry classification, and redacted telemetry without rewriting camera UI, persistence, or scheduling.

## Verification strategy

File-backed tests exercise the store and engine together:

1. retry retains the local batch and file, then succeeds;
2. reopening preserves the queue;
3. multiple batches survive;
4. missing/corrupt main manifest recovers from backup;
5. partial upload resumes without repeating a checkpointed asset; and
6. permanent failure does not loop automatically.

Analyzer and release compilation validate Dart/Android integration. Emulator acceptance captures real JPEGs, observes the deterministic first failure, and confirms operating-system retry completes the batch.

## Production evolution

1. Implement an authenticated, idempotent network gateway.
2. Move metadata to SQLite/Drift when query volume or migrations justify it.
3. Persist server receipts before deleting images.
4. Encrypt or expire sensitive captures according to policy.
5. Add constrained physical-device camera and iOS scheduler matrices.
6. Inject signing and release provenance through protected CI/CD.
