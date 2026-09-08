import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:lensrelay_camera_sync/app.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_scheduler.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_worker.dart';
import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:workmanager/workmanager.dart';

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
