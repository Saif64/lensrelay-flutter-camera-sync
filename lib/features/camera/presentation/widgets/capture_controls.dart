import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_cubit.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_state.dart';
import 'package:lensrelay_camera_sync/features/camera/presentation/widgets/draft_preview.dart';

class CaptureControls extends StatelessWidget {
  const CaptureControls({required this.state, super.key});

  final CameraState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CameraCubit>();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      decoration: BoxDecoration(
        color: const Color(0xFF06100D).withValues(alpha: .90),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: const Border(top: BorderSide(color: Colors.white12)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: state.zoomPresets
                      .map(
                        (zoom) => ChoiceChip(
                          selected: (state.zoom - zoom).abs() < .08,
                          onSelected: (_) => cubit.setZoom(zoom),
                          label: Text(
                            '${zoom.toStringAsFixed(zoom % 1 == 0 ? 0 : 1)}×',
                          ),
                          selectedColor: Colors.white,
                          labelStyle: TextStyle(
                            color: (state.zoom - zoom).abs() < .08
                                ? Colors.black
                                : Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                          backgroundColor: Colors.white12,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    DraftPreview(paths: state.draftPaths),
                    const SizedBox(width: 26),
                    Semantics(
                      button: true,
                      label: state.isCapturing
                          ? 'Capturing image'
                          : 'Capture image',
                      child: GestureDetector(
                        onTap: state.isCapturing ? null : cubit.capture,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 78,
                          height: 78,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            color: state.isCapturing
                                ? Colors.white24
                                : Colors.transparent,
                          ),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 26),
                    SizedBox(
                      width: 64,
                      child: Text(
                        '${state.draftPaths.length}\nframes',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: state.draftPaths.isEmpty || state.isQueueing
                      ? null
                      : cubit.queueBatch,
                  icon: state.isQueueing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    state.draftPaths.isEmpty
                        ? 'Capture images to start a batch'
                        : 'Queue batch (${state.draftPaths.length})',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: const Color(0xFF65E8C5),
                    foregroundColor: const Color(0xFF002019),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
