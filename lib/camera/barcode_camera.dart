/// Adaptador: cámara → ML Kit Barcode → texto del código. Igual que
/// `pose_camera.dart`, es la única pieza que conoce ML Kit para códigos.
library;

import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

class BarcodeCamera {
  CameraController? controller;
  late CameraDescription _camera;
  final _scanner = BarcodeScanner(
    formats: [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upca, BarcodeFormat.upce],
  );
  bool _busy = false;
  bool _done = false;

  /// Arranca la cámara y avisa una sola vez con el primer código leído.
  Future<void> start(void Function(String code) onCode) async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw StateError('No hay cámaras disponibles');
    _camera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
    final c = CameraController(_camera, ResolutionPreset.medium,
        enableAudio: false, imageFormatGroup: ImageFormatGroup.nv21);
    controller = c;
    await c.initialize();
    await c.startImageStream((image) => _process(image, onCode));
  }

  Future<void> _process(CameraImage image, void Function(String) onCode) async {
    if (_busy || _done || image.planes.length != 1) return;
    _busy = true;
    try {
      final plane = image.planes.first;
      final input = InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: InputImageRotationValue.fromRawValue(_camera.sensorOrientation) ??
              InputImageRotation.rotation0deg,
          format: InputImageFormat.nv21,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
      final codes = await _scanner.processImage(input);
      final value = codes.map((b) => b.rawValue).whereType<String>().firstOrNull;
      if (value != null && !_done) {
        _done = true;
        onCode(value);
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> dispose() async {
    _done = true;
    final c = controller;
    if (c != null && c.value.isStreamingImages) await c.stopImageStream();
    await c?.dispose();
    await _scanner.close();
  }
}
