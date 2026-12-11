import 'package:material_ui/material_ui.dart';

import '../data/connection.dart';
import '../features/body/body_screen.dart';
import '../features/data/data_screen.dart';
import '../features/library/library_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/train/train_screen.dart';
import '../library/asset_loader.dart';
import 'services.dart';
import 'theme.dart';

/// Abre la base cifrada y carga la biblioteca de la app real.
Future<AppServices> openAppServices() async {
  final library = await loadExerciseLibrary();
  final splits = await loadSplitCatalog(library);
  final db = await openAppDatabase();
  return AppServices(db: db, library: library, splits: splits);
}

class GainzwareApp extends StatefulWidget {
  /// [open] permite a los tests usar una base temporal en vez de la real.
  const GainzwareApp({super.key, this.open = openAppServices});

  final Future<AppServices> Function() open;

  @override
  State<GainzwareApp> createState() => _GainzwareAppState();
}

class _GainzwareAppState extends State<GainzwareApp> {
  late final Future<AppServices> _services = widget.open();

  // `Services` va en el `builder`, que envuelve al Navigator: así lo ven la
  // pantalla principal Y todas las que se abran con Navigator.push (fichas,
  // laboratorio, diálogos). Si envolviera solo a HomeShell, las pantallas
  // empujadas no lo encontrarían (eran "hermanas", no "hijas").
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Gainzware',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeShell(),
        builder: (context, navigator) => _Bootstrap(services: _services, navigator: navigator!),
      );
}

/// Mientras se abre la base muestra un indicador (o el error); después
/// muestra el Navigator con los servicios disponibles para todas las rutas.
class _Bootstrap extends StatelessWidget {
  const _Bootstrap({required this.services, required this.navigator});

  final Future<AppServices> services;
  final Widget navigator;

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: services,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    error is DatabaseKeyLostException
                        ? 'La llave de cifrado de tus datos ya no está en este teléfono, '
                            'así que la base no se puede abrir. No se borró nada. '
                            'Restaura desde tu exportación con tu código de recuperación.'
                        : 'No se pudo abrir la app:\n$error',
                  ),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return Services(services: snapshot.data!, child: navigator);
        },
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            TrainScreen(onOpenPlan: () => setState(() => _tab = 1)),
            const PlanScreen(),
            BodyScreen(onOpenProfile: () => setState(() => _tab = 4)),
            const LibraryScreen(),
            const DataScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Entrenar'),
            NavigationDestination(icon: Icon(Icons.calendar_view_week_outlined), label: 'Plan'),
            NavigationDestination(icon: Icon(Icons.monitor_weight_outlined), label: 'Cuerpo'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Biblioteca'),
            NavigationDestination(icon: Icon(Icons.shield_outlined), label: 'Datos'),
          ],
        ),
      );
}
