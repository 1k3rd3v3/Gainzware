import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Limpia una foto de progreso antes de guardarla:
/// - la vuelve a codificar en PNG, así se pierden TODOS los metadatos (EXIF,
///   ubicación GPS, modelo del teléfono) — CLAUDE.md, privacidad;
/// - la reduce a [maxSide] px por el lado mayor, para que la base no crezca
///   sin necesidad (suficiente para comparar el físico).
Future<Uint8List> cleanProgressPhoto(Uint8List input, {int maxSide = 1280}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(input);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  try {
    final scale = math.min(1.0, maxSide / math.max(descriptor.width, descriptor.height));
    final codec = await descriptor.instantiateCodec(
      targetWidth: (descriptor.width * scale).round(),
      targetHeight: (descriptor.height * scale).round(),
    );
    final frame = await codec.getNextFrame();
    final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();
    return png!.buffer.asUint8List();
  } finally {
    descriptor.dispose();
    buffer.dispose();
  }
}
