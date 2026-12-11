import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../camera/barcode_camera.dart';

/// Lee un código de barras con la cámara y lo devuelve al cerrar. No se
/// guarda ninguna imagen: cada fotograma se analiza y se descarta.
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  final _camera = BarcodeCamera();
  String? _error;

  @override
  void initState() {
    super.initState();
    _camera.start((code) {
      if (mounted) Navigator.of(context).pop(code);
    }).then((_) {
      if (mounted) setState(() {});
    }, onError: (Object e) {
      if (mounted) setState(() => _error = '$e');
    });
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _camera.controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear código')),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No se pudo abrir la cámara:\n$_error', textAlign: TextAlign.center),
              ),
            )
          : c == null || !c.value.isInitialized
              ? const Center(child: CircularProgressIndicator())
              : Stack(fit: StackFit.expand, children: [
                  Center(child: CameraPreview(c)),
                  // Marco opaco (sin vidrio: la GPU es para la cámara).
                  Center(
                    child: Container(
                      width: 280,
                      height: 150,
                      decoration: BoxDecoration(
                        border: Border.all(color: Gz.accent, width: 2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 24,
                    right: 24,
                    bottom: 48,
                    child: Text(
                      'Centra el código de barras en el marco',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700, shadows: [Shadow(blurRadius: 8)]),
                    ),
                  ),
                ]),
    );
  }
}
