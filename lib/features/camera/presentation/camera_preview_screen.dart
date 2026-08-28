import 'dart:io';

import 'package:camera/camera.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CameraPreviewScreen extends StatelessWidget {
  const CameraPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFF020806),
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<CameraCubit, CameraState>(
            builder: (context, state) => switch (state.phase) {
              CameraPhase.ready when state.controller != null => _ReadyCamera(
                  state: state,
                ),
              CameraPhase.loading => const _CameraPlaceholder(
                  icon: Icons.camera,
                  title: 'Preparing the camera',
                  message: 'Checking the rear lenses and focus controls…',
                  loading: true,
                ),
              CameraPhase.paused => const _CameraPlaceholder(
                  icon: Icons.pause_circle_outline,
                  title: 'Camera paused',
                  message: 'Return to Capture to resume the live view.',
                ),
              CameraPhase.denied => _CameraPlaceholder(
                  icon: Icons.no_photography_outlined,
                  title: 'Camera permission needed',
                  message: state.message ??
                      'Enable camera access in system settings.',
                  actionLabel: 'Try again',
                  onAction: context.read<CameraCubit>().initialize,
                ),
              _ => _CameraPlaceholder(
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

class _ReadyCamera extends StatelessWidget {
  const _ReadyCamera({required this.state});

  final CameraState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CameraCubit>();
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: [
          _CameraViewport(
            state: state,
            onScaleStart: cubit.beginScale,
            onScale: cubit.updateScale,
            onFocus: cubit.focus,
          ),
          const _ViewfinderGradient(),
          Positioned(
            left: 16,
            right: 16,
            top: 8,
            child: _CameraHeader(state: state),
          ),
          Positioned(
            right: 8,
            top: constraints.maxHeight * .26,
            child: _ZoomSlider(state: state, onChanged: cubit.setZoom),
          ),
          if (state.message != null)
            Positioned(
              top: 72,
              left: 20,
              right: 20,
              child: _MessagePill(
                message: state.message!,
                onDismiss: cubit.clearMessage,
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _CaptureControls(state: state),
          ),
        ],
      ),
    );
  }
}

class _CameraViewport extends StatelessWidget {
  const _CameraViewport({
    required this.state,
    required this.onScaleStart,
    required this.onScale,
    required this.onFocus,
  });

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
                child: const _FocusIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}

class _CameraHeader extends StatelessWidget {
  const _CameraHeader({required this.state});

  final CameraState state;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          _GlassButton(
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
            _GlassButton(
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

class _ZoomSlider extends StatelessWidget {
  const _ZoomSlider({required this.state, required this.onChanged});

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

class _CaptureControls extends StatelessWidget {
  const _CaptureControls({required this.state});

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
                    _DraftPreview(paths: state.draftPaths),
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

class _DraftPreview extends StatelessWidget {
  const _DraftPreview({required this.paths});
  final List<String> paths;

  @override
  Widget build(BuildContext context) => Container(
        width: 64,
        height: 64,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: paths.isEmpty
            ? const Icon(Icons.photo_library_outlined, color: Colors.white54)
            : Image.file(
                File(paths.last),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54),
              ),
      );
}

class _MessagePill extends StatelessWidget {
  const _MessagePill({required this.message, required this.onDismiss});
  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF14231F).withValues(alpha: .94),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.white24),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            children: [
              const Icon(Icons.info_outline,
                  color: Color(0xFF65E8C5), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child:
                    Text(message, style: const TextStyle(color: Colors.white)),
              ),
              IconButton(
                onPressed: onDismiss,
                icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                tooltip: 'Dismiss',
              ),
            ],
          ),
        ),
      );
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
        color: Colors.white,
        style: IconButton.styleFrom(
          backgroundColor: Colors.black.withValues(alpha: .44),
          side: const BorderSide(color: Colors.white24),
          minimumSize: const Size.square(48),
        ),
      );
}

class _FocusIndicator extends StatelessWidget {
  const _FocusIndicator();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.35, end: 1),
        duration: const Duration(milliseconds: 180),
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFB7FFDE), width: 2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Center(
            child: SizedBox.square(
              dimension: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFB7FFDE),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      );
}

class _ViewfinderGradient extends StatelessWidget {
  const _ViewfinderGradient();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xB3000000),
                Colors.transparent,
                Color(0xC9000000)
              ],
              stops: [0, .33, 1],
            ),
          ),
        ),
      );
}

class _CameraPlaceholder extends StatelessWidget {
  const _CameraPlaceholder({
    required this.icon,
    required this.title,
    required this.message,
    this.loading = false,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (loading)
                  const CircularProgressIndicator(color: Color(0xFF65E8C5))
                else
                  Icon(icon, color: Colors.white70, size: 56),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: const TextStyle(color: Colors.white70, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                if (actionLabel != null) ...[
                  const SizedBox(height: 24),
                  FilledButton(onPressed: onAction, child: Text(actionLabel!)),
                ],
              ],
            ),
          ),
        ),
      );
}
