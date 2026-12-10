import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'features/vision_lab/vision_lab_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Vertical fijo: simplifica la relación entre la imagen de la cámara y
  // las coordenadas de la pose.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GainzwareApp());
}

class GainzwareApp extends StatelessWidget {
  const GainzwareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gainzware',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4ADE80),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // Por ahora la app abre el laboratorio de visión (prototipo).
      home: const VisionLabScreen(),
    );
  }
}
