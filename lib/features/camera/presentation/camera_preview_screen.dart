import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_cubit.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_phase.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_state.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/camera_placeholder.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/ready_camera.dart';

class CameraPreviewScreen extends StatelessWidget {
  const CameraPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFF020806),
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<CameraCubit, CameraState>(
            builder: (context, state) => switch (state.phase) {
              CameraPhase.ready when state.controller != null => ReadyCamera(
                  state: state,
                ),
              CameraPhase.loading => const CameraPlaceholder(
                  icon: Icons.camera,
                  title: 'Preparing the camera',
                  message: 'Checking the rear lenses and focus controls…',
                  loading: true,
                ),
              CameraPhase.paused => const CameraPlaceholder(
                  icon: Icons.pause_circle_outline,
                  title: 'Camera paused',
                  message: 'Return to Capture to resume the live view.',
                ),
              CameraPhase.denied => CameraPlaceholder(
                  icon: Icons.no_photography_outlined,
                  title: 'Camera permission needed',
                  message: state.message ??
                      'Enable camera access in system settings.',
                  actionLabel: 'Try again',
                  onAction: context.read<CameraCubit>().initialize,
                ),
              _ => CameraPlaceholder(
                  icon: Icons.camera_outlined,
                  title: 'Camera unavailable',
                  message:
                      state.message ?? 'No compatible rear camera was found.',
                  actionLabel: 'Retry',
                  onAction: context.read<CameraCubit>().initialize,
                ),
            },
          ),
        ),
      );
}
