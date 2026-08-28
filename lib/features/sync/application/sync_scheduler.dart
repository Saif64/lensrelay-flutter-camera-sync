import 'package:workmanager/workmanager.dart';

const syncUniqueName = 'dev.lensrelay.sync';
const syncTaskName = 'lensrelay-upload-sync';

class SyncScheduler {
  const SyncScheduler();

  Future<void> schedule({bool force = false}) =>
      Workmanager().registerOneOffTask(
        syncUniqueName,
        syncTaskName,
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
          requiresStorageNotLow: true,
        ),
        existingWorkPolicy:
            force ? ExistingWorkPolicy.replace : ExistingWorkPolicy.keep,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(seconds: 10),
        tag: 'lensrelay-upload',
      );
}
