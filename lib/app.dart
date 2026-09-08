import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/core/theme/lens_relay_theme.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_cubit.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_cubit.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_scheduler.dart';
import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:lensrelay_camera_sync/lens_relay_shell.dart';

class LensRelayApp extends StatelessWidget {
  const LensRelayApp({
    required this.store,
    required this.cameras,
    required this.scheduler,
    super.key,
  });

  final BatchStore store;
  final List<CameraDescription> cameras;
  final SyncScheduler scheduler;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => CameraCubit(
                cameras: cameras, store: store, scheduler: scheduler)
              ..initialize(),
          ),
          BlocProvider(create: (_) => SyncCubit(store, scheduler)..start()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'LensRelay',
          theme: LensRelayTheme.light(),
          darkTheme: LensRelayTheme.dark(),
          themeMode: ThemeMode.system,
          home: const LensRelayShell(),
        ),
      );
}
