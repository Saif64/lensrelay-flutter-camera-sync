import 'dart:async';

import 'package:camera/camera.dart';
import 'package:lensrelay_camera_sync/features/sync/application/sync_scheduler.dart';
import 'package:lensrelay_camera_sync/features/sync/data/batch_store.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CameraPhase { loading, ready, paused, denied, unavailable }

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

class CameraCubit extends Cubit<CameraState> with WidgetsBindingObserver {
  CameraCubit({
    required List<CameraDescription> cameras,
    required this.store,
    required this.scheduler,
  })  : backCameras = List.unmodifiable(
          cameras.where(
            (camera) => camera.lensDirection == CameraLensDirection.back,
          ),
        ),
        super(const CameraState()) {
    WidgetsBinding.instance.addObserver(this);
  }

  final List<CameraDescription> backCameras;
  final BatchStore store;
  final SyncScheduler scheduler;
  bool _visible = true;
  bool _initializing = false;
  double _baseZoom = 1;

  Future<void> initialize() async {
    if (_initializing || !_visible || isClosed) return;
    if (backCameras.isEmpty) {
      emit(
        state.copyWith(
          phase: CameraPhase.unavailable,
          message: 'No rear camera is available on this device.',
        ),
      );
      return;
    }

    _initializing = true;
    emit(state.copyWith(phase: CameraPhase.loading, message: null));
    final oldController = state.controller;
    if (oldController != null) await oldController.dispose();
    final index = state.selectedCameraIndex.clamp(0, backCameras.length - 1);
    final controller = CameraController(
      backCameras[index],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
      final minimum = await controller.getMinZoomLevel();
      final maximum = await controller.getMaxZoomLevel();
      final zoom = 1.0.clamp(minimum, maximum).toDouble();
      await controller.setZoomLevel(zoom);
      if (!_visible || isClosed) {
        await controller.dispose();
        return;
      }
      emit(
        state.copyWith(
          phase: CameraPhase.ready,
          controller: controller,
          minimumZoom: minimum,
          maximumZoom: maximum,
          zoom: zoom,
          zoomPresets: _buildPresets(minimum, maximum),
          flashMode: FlashMode.off,
          message: null,
        ),
      );
    } on CameraException catch (error) {
      await controller.dispose();
      final denied = {
        'CameraAccessDenied',
        'CameraAccessDeniedWithoutPrompt',
        'CameraAccessRestricted',
      }.contains(error.code);
      emit(
        state.copyWith(
          phase: denied ? CameraPhase.denied : CameraPhase.unavailable,
          controller: null,
          message: denied
              ? 'Camera access is required to capture an evidence batch. Enable it in system settings.'
              : 'Camera could not start. Close other camera apps and try again.',
        ),
      );
    } on Object {
      await controller.dispose();
      emit(
        state.copyWith(
          phase: CameraPhase.unavailable,
          controller: null,
          message: 'Camera hardware is unavailable on this device.',
        ),
      );
    } finally {
      _initializing = false;
    }
  }

  Future<void> setVisible(bool visible) async {
    _visible = visible;
    if (visible) {
      await initialize();
    } else {
      await _pause();
    }
  }

  void beginScale() => _baseZoom = state.zoom;

  Future<void> updateScale(double scale) => setZoom(_baseZoom * scale);

  Future<void> setZoom(double requested) async {
    final controller = state.controller;
    if (controller == null || !controller.value.isInitialized) return;
    final zoom =
        requested.clamp(state.minimumZoom, state.maximumZoom).toDouble();
    emit(state.copyWith(zoom: zoom));
    try {
      await controller.setZoomLevel(zoom);
    } on CameraException {
      emit(
        state.copyWith(message: 'This camera could not apply that zoom level.'),
      );
    }
  }

  Future<void> focus(Offset normalizedPoint) async {
    final controller = state.controller;
    if (controller == null || !controller.value.isInitialized) return;
    final point = Offset(
      normalizedPoint.dx.clamp(0, 1).toDouble(),
      normalizedPoint.dy.clamp(0, 1).toDouble(),
    );
    emit(state.copyWith(focusPoint: point, message: null));
    try {
      await Future.wait([
        controller.setFocusPoint(point),
        controller.setExposurePoint(point),
      ]);
    } on CameraException {
      emit(
        state.copyWith(
          message: 'Tap-to-focus is not supported by this camera.',
        ),
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (!isClosed && state.focusPoint == point) {
      emit(state.copyWith(focusPoint: null));
    }
  }

  Future<void> cycleFlash() async {
    final controller = state.controller;
    if (controller == null) return;
    final next = switch (state.flashMode) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.torch,
      _ => FlashMode.off,
    };
    try {
      await controller.setFlashMode(next);
      emit(state.copyWith(flashMode: next, message: null));
    } on CameraException {
      emit(
        state.copyWith(
            message: 'This camera does not support that flash mode.'),
      );
    }
  }

  Future<void> capture() async {
    final controller = state.controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        state.isCapturing) {
      return;
    }
    emit(state.copyWith(isCapturing: true, message: null));
    try {
      final image = await controller.takePicture();
      final persistedPath = await store.importCapture(image.path);
      emit(
        state.copyWith(
          isCapturing: false,
          draftPaths: [...state.draftPaths, persistedPath],
          message: 'Frame ${state.draftPaths.length + 1} added to this batch.',
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          isCapturing: false,
          message:
              'The image could not be saved. Check free storage and try again.',
        ),
      );
    }
  }

  Future<void> queueBatch() async {
    if (state.draftPaths.isEmpty || state.isQueueing) return;
    emit(state.copyWith(isQueueing: true, message: null));
    try {
      final count = state.draftPaths.length;
      await store.enqueueBatch(state.draftPaths);
      await scheduler.schedule();
      emit(
        state.copyWith(
          isQueueing: false,
          draftPaths: const [],
          message:
              '$count images queued. Sync will start on a connected network.',
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          isQueueing: false,
          message:
              'The batch is still on this device, but background sync could not be scheduled. Try again.',
        ),
      );
    }
  }

  Future<void> selectCamera(int index) async {
    if (index == state.selectedCameraIndex ||
        index < 0 ||
        index >= backCameras.length) {
      return;
    }
    emit(state.copyWith(selectedCameraIndex: index));
    await initialize();
  }

  void clearMessage() => emit(state.copyWith(message: null));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_visible) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(_pause());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(initialize());
    }
  }

  Future<void> _pause() async {
    final controller = state.controller;
    if (controller != null) await controller.dispose();
    if (!isClosed) {
      emit(state.copyWith(phase: CameraPhase.paused, controller: null));
    }
  }

  List<double> _buildPresets(double minimum, double maximum) {
    final candidates = <double>{minimum, 0.5, 1, 2, 3, maximum}
        .where((value) => value >= minimum && value <= maximum)
        .map((value) => (value * 10).round() / 10)
        .toList()
      ..sort();
    return List.unmodifiable(candidates);
  }

  @override
  Future<void> close() async {
    WidgetsBinding.instance.removeObserver(this);
    await state.controller?.dispose();
    return super.close();
  }
}
