import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_cubit.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_state.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/glass_button.dart';

class CameraHeader extends StatelessWidget {
  const CameraHeader({required this.state, super.key});

  final CameraState state;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          GlassButton(
            tooltip: 'Cycle flash mode',
            icon: switch (state.flashMode) {
              FlashMode.auto => Icons.flash_auto,
              FlashMode.torch => Icons.flash_on,
              _ => Icons.flash_off,
            },
            onPressed: context.read<CameraCubit>().cycleFlash,
          ),
          const Spacer(),
          Column(
            children: [
              Text(
                'LENSRELAY',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
              ),
              Text(
                state.draftPaths.isEmpty ? 'NEW BATCH' : 'ACTIVE BATCH',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white70,
                      letterSpacing: 1.4,
                    ),
              ),
            ],
          ),
          const Spacer(),
          if (context.read<CameraCubit>().backCameras.length > 1)
            GlassButton(
              tooltip: 'Switch rear camera',
              icon: Icons.cameraswitch_outlined,
              onPressed: () {
                final count = context.read<CameraCubit>().backCameras.length;
                context.read<CameraCubit>().selectCamera(
                      (state.selectedCameraIndex + 1) % count,
                    );
              },
            )
          else
            const SizedBox(width: 48),
        ],
      );
}
