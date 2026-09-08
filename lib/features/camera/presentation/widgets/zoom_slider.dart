import 'package:flutter/material.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_state.dart';

class ZoomSlider extends StatelessWidget {
  const ZoomSlider({required this.state, required this.onChanged, super.key});

  final CameraState state;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .48),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          children: [
            Text(
              '${state.zoom.toStringAsFixed(state.zoom % 1 == 0 ? 0 : 1)}×',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            RotatedBox(
              quarterTurns: 3,
              child: SizedBox(
                width: 160,
                child: Slider(
                  value: state.zoom,
                  min: state.minimumZoom,
                  max: state.maximumZoom,
                  onChanged: onChanged,
                ),
              ),
            ),
          ],
        ),
      );
}
