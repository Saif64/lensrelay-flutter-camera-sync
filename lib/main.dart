import 'package:camera/camera.dart';
import 'package:lensrelay_camera_sync/app.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_scheduler.dart';
import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:lensrelay_camera_sync/features/sync/data/mock_upload_gateway.dart';
import 'package:lensrelay_camera_sync/features/sync/data/sync_engine.dart';
import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != syncTaskName) return true;
    try {
      final store = await BatchStore.open();
      return SyncEngine(store, const MockUploadGateway()).synchronize();
    } on Object {
      return false;
    }
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await BatchStore.open();
  await Workmanager().initialize(callbackDispatcher);
  final cameras = await availableCameras().catchError(
    (_) => <CameraDescription>[],
  );
  runApp(
    LensRelayApp(
      store: store,
      cameras: cameras,
      scheduler: const SyncScheduler(),
    ),
  );
}
