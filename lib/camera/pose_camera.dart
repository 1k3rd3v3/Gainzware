/// Adaptador: cámara → ML Kit Pose → `PoseFrame`. Es la única pieza que
/// conoce ML Kit; si se cambia a MediaPipe, solo cambia este archivo.
library;

import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../vision/vision.dart';

class PoseCameraFrame {
  const PoseCameraFrame({
    required this.pose,
    required this.imageSize,
    required this.processing,
  });

  final PoseFrame pose;

  /// Tamaño de la imagen ya rotada (en el que vienen las coordenadas).
  final Size imageSize;

  /// Cuánto tardó el modelo en este fotograma.
  final Duration processing;
}

const _landmarks = {
  (Side.left, BodyPoint.shoulder): PoseLandmarkType.leftShoulder,
  (Side.left, BodyPoint.elbow): PoseLandmarkType.leftElbow,
  (Side.left, BodyPoint.wrist): PoseLandmarkType.leftWrist,
  (Side.left, BodyPoint.hip): PoseLandmarkType.leftHip,
  (Side.left, BodyPoint.knee): PoseLandmarkType.leftKnee,
  (Side.left, BodyPoint.ankle): PoseLandmarkType.leftAnkle,
  (Side.right, BodyPoint.shoulder): PoseLandmarkType.rightShoulder,
  (Side.right, BodyPoint.elbow): PoseLandmarkType.rightElbow,
  (Side.right, BodyPoint.wrist): PoseLandmarkType.rightWrist,
  (Side.right, BodyPoint.hip): PoseLandmarkType.rightHip,
  (Side.right, BodyPoint.knee): PoseLandmarkType.rightKnee,
  (Side.right, BodyPoint.ankle): PoseLandmarkType.rightAnkle,
};

class PoseCamera {
  CameraController? controller;
  late CameraDescription _camera;
  final _detector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    ),
  );
  final _clock = Stopwatch();
  bool _busy = false;
  bool _disposed = false;

  /// Fotogramas que llegaron en un formato que no sabemos convertir.
  int unsupportedFrames = 0;

  /// Errores del modelo de pose (antes se perdían en silencio).
  int errors = 0;
  String? lastError;

  /// Fotogramas analizados por segundo (media móvil). El criterio de éxito
  /// es ≥20 en el teléfono real.
  double fps = 0;
  Duration? _lastDone;

  /// Cámara frontal: te ves en la pantalla mientras entrenas.
  bool front = false;

  /// Abre la cámara [front] (o la trasera) y empieza a analizar. Si la
  /// pedida no existe, usa la otra.
  Future<void> start(void Function(PoseCameraFrame frame) onFrame, {bool front = true}) async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw StateError('No hay cámaras disponibles');
    final wanted = front ? CameraLensDirection.front : CameraLensDirection.back;
    _camera = cameras.firstWhere((c) => c.lensDirection == wanted, orElse: () => cameras.first);
    this.front = _camera.lensDirection == CameraLensDirection.front;
    final c = CameraController(
      _camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    controller = c;
    await c.initialize();
    _clock.start();
    await c.startImageStream((image) => _process(image, onFrame));
  }

  Future<void> _process(CameraImage image, void Function(PoseCameraFrame) onFrame) async {
    // Mientras el modelo procesa un fotograma, los que llegan se descartan:
    // mejor analizar menos fotogramas que acumular retraso.
    if (_busy || _disposed) return;
    _busy = true;
    final arrived = _clock.elapsed;
    try {
      final input = _toInputImage(image);
      if (input == null) {
        unsupportedFrames++;
        return;
      }
      final poses = await _detector.processImage(input);
      if (_disposed) return;
      final done = _clock.elapsed;
      final last = _lastDone;
      _lastDone = done;
      if (last != null && done > last) {
        final instant = 1e6 / (done - last).inMicroseconds;
        fps = fps == 0 ? instant : fps + (instant - fps) * 0.1;
      }
      final rotated = _camera.sensorOrientation % 180 == 90;
      final size = rotated
          ? Size(image.height.toDouble(), image.width.toDouble())
          : Size(image.width.toDouble(), image.height.toDouble());
      onFrame(PoseCameraFrame(
        pose: _toFrame(poses.isEmpty ? null : poses.first, arrived)
            .insideImage(size.width, size.height),
        imageSize: size,
        processing: _clock.elapsed - arrived,
      ));
    } catch (e) {
      // Un fotograma malo no debe parar el análisis, pero sí verse.
      errors++;
      lastError = '$e';
    } finally {
      _busy = false;
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    if (image.format.group != ImageFormatGroup.nv21 || image.planes.length != 1) {
      return null;
    }
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: InputImageRotationValue.fromRawValue(_camera.sensorOrientation) ??
            InputImageRotation.rotation0deg,
        format: InputImageFormat.nv21,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  PoseFrame _toFrame(Pose? pose, Duration timestamp) => PoseFrame(timestamp, {
        if (pose != null)
          for (final MapEntry(key: key, value: type) in _landmarks.entries)
            if (pose.landmarks[type] case final l?) key: Keypoint(l.x, l.y, l.likelihood, z: l.z),
      });

  /// Cierra la cámara sin cerrar el modelo (para cambiar de cámara).
  Future<void> stop() async {
    final c = controller;
    controller = null;
    if (c != null && c.value.isStreamingImages) await c.stopImageStream();
    await c?.dispose();
    _lastDone = null;
    fps = 0;
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _detector.close();
  }
}
