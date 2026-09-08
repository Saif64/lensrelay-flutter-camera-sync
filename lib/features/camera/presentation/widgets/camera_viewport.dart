import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_state.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/focus_indicator.dart';

class CameraViewport extends StatelessWidget {
  const CameraViewport({
    required this.state,
    required this.onScaleStart,
    required this.onScale,
    required this.onFocus, super.key});

  final CameraState state;
  final VoidCallback onScaleStart;
  final ValueChanged<double> onScale;
  final ValueChanged<Offset> onFocus;

  @override
  Widget build(BuildContext context) {
    final controller = state.controller!;
    final previewSize = controller.value.previewSize;
    return LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: (_) => onScaleStart(),
        onScaleUpdate: (details) {
          if (details.pointerCount == 2) onScale(details.scale);
        },
        onTapDown: (details) => onFocus(
          Offset(
            details.localPosition.dx / constraints.maxWidth,
            details.localPosition.dy / constraints.maxHeight,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (previewSize == null)
              const ColoredBox(color: Colors.black)
            else
              ClipRect(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: previewSize.height,
                    height: previewSize.width,
                    child: CameraPreview(controller),
                  ),
                ),
              ),
            if (state.focusPoint case final point?)
              Positioned(
                left: point.dx * constraints.maxWidth - 28,
                top: point.dy * constraints.maxHeight - 28,
                child: const FocusIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}
