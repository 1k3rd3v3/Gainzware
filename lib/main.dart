import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Vertical fijo: simplifica la relación entre la imagen de la cámara y
  // las coordenadas de la pose.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GainzwareApp());
}
