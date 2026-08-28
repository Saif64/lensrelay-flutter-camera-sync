import 'package:camera/camera.dart';
import 'package:lensrelay_camera_sync/core/theme/lens_relay_theme.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_cubit.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/camera_preview_screen.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_cubit.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_scheduler.dart';
import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:lensrelay_camera_sync/features/sync/presentation/upload_queue_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

class LensRelayShell extends StatefulWidget {
  const LensRelayShell({super.key});

  @override
  State<LensRelayShell> createState() => _LensRelayShellState();
}

class _LensRelayShellState extends State<LensRelayShell> {
  var _index = 0;

  Future<void> _select(int index) async {
    if (_index == index) return;
    setState(() => _index = index);
    await context.read<CameraCubit>().setVisible(index == 0);
    if (index == 1 && mounted) await context.read<SyncCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _index,
          children: const [CameraPreviewScreen(), UploadQueueScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.camera_outlined),
              selectedIcon: Icon(Icons.camera),
              label: 'Capture',
            ),
            NavigationDestination(
              icon: Icon(Icons.cloud_upload_outlined),
              selectedIcon: Icon(Icons.cloud_upload),
              label: 'Uploads',
            ),
          ],
        ),
      );
}
