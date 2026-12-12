import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/ui/anatomy_data.dart';
import 'app/ui/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Trazados del mapa anatómico (MIT): su aviso va en "Licencias".
  LicenseRegistry.addLicense(() => Stream.value(
        const LicenseEntryWithLineBreaks(['react-native-body-highlighter'], anatomyLicense),
      ));
  await Glass.preload();
  // Vertical fijo: simplifica la relación entre la imagen de la cámara y
  // las coordenadas de la pose.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GainzwareApp());
}
