import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:lensrelay_camera_sync/features/camera/application/camera_phase.dart';

const _keep = Object();

class CameraState {
  const CameraState({
    this.phase = CameraPhase.loading,
    this.controller,
    this.zoom = 1,
    this.minimumZoom = 1,
    this.maximumZoom = 1,
    this.zoomPresets = const [1],
    this.focusPoint,
    this.draftPaths = const [],
    this.isCapturing = false,
    this.isQueueing = false,
    this.selectedCameraIndex = 0,
    this.flashMode = FlashMode.off,
    this.message,
  });

  final CameraPhase phase;
  final CameraController? controller;
  final double zoom;
  final double minimumZoom;
  final double maximumZoom;
  final List<double> zoomPresets;
  final Offset? focusPoint;
  final List<String> draftPaths;
  final bool isCapturing;
  final bool isQueueing;
  final int selectedCameraIndex;
  final FlashMode flashMode;
  final String? message;

  CameraState copyWith({
    CameraPhase? phase,
    Object? controller = _keep,
    double? zoom,
    double? minimumZoom,
    double? maximumZoom,
    List<double>? zoomPresets,
    Object? focusPoint = _keep,
    List<String>? draftPaths,
    bool? isCapturing,
    bool? isQueueing,
    int? selectedCameraIndex,
    FlashMode? flashMode,
    Object? message = _keep,
  }) =>
      CameraState(
        phase: phase ?? this.phase,
        controller: identical(controller, _keep)
            ? this.controller
            : controller as CameraController?,
        zoom: zoom ?? this.zoom,
        minimumZoom: minimumZoom ?? this.minimumZoom,
        maximumZoom: maximumZoom ?? this.maximumZoom,
        zoomPresets: List.unmodifiable(zoomPresets ?? this.zoomPresets),
        focusPoint: identical(focusPoint, _keep)
            ? this.focusPoint
            : focusPoint as Offset?,
        draftPaths: List.unmodifiable(draftPaths ?? this.draftPaths),
        isCapturing: isCapturing ?? this.isCapturing,
        isQueueing: isQueueing ?? this.isQueueing,
        selectedCameraIndex: selectedCameraIndex ?? this.selectedCameraIndex,
        flashMode: flashMode ?? this.flashMode,
        message: identical(message, _keep) ? this.message : message as String?,
      );
}
