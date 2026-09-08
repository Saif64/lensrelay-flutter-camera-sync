import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_cubit.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_state.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/camera_header.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/camera_viewport.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/capture_controls.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/message_pill.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/viewfinder_gradient.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/zoom_slider.dart';

class ReadyCamera extends StatelessWidget {
  const ReadyCamera({required this.state, super.key});

  final CameraState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CameraCubit>();
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: [
          CameraViewport(
            state: state,
            onScaleStart: cubit.beginScale,
            onScale: cubit.updateScale,
            onFocus: cubit.focus,
          ),
          const ViewfinderGradient(),
          Positioned(
            left: 16,
            right: 16,
            top: 8,
            child: CameraHeader(state: state),
          ),
          Positioned(
            right: 8,
            top: constraints.maxHeight * .26,
            child: ZoomSlider(state: state, onChanged: cubit.setZoom),
          ),
          if (state.message != null)
            Positioned(
              top: 72,
              left: 20,
              right: 20,
              child: MessagePill(
                message: state.message!,
                onDismiss: cubit.clearMessage,
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: CaptureControls(state: state),
          ),
        ],
      ),
    );
  }
}
