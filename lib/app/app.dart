import 'package:material_ui/material_ui.dart';

import '../data/connection.dart';
import '../features/data/data_screen.dart';
import '../features/library/library_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/quick_log/quick_log_sheet.dart';
import '../features/today/today_screen.dart';
import '../library/asset_loader.dart';
import 'services.dart';
import 'theme.dart';
import 'ui/ui.dart';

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

  static const _items = [
    NavItem('Hoy', Icons.bolt_outlined, Icons.bolt),
    NavItem('Plan', Icons.calendar_today_outlined, Icons.calendar_today),
    NavItem('Progreso', Icons.insights_outlined, Icons.insights),
    NavItem('Ejercicios', Icons.fitness_center_outlined, Icons.fitness_center),
  ];

  bool _synced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_synced) return;
    _synced = true;
    // Al abrir: pesajes nuevos de la báscula y avisos al día con el plan.
    final s = Services.of(context);
    s.health.importWeights(DateTime.now()).then((n) {
      if (n > 0) s.changed();
    }, onError: (_) {});
    s.plans.load().then((p) => s.reminders.sync(p?.weekdays ?? const {}), onError: (_) {});
  }

  void _go(int i) => setState(() => _tab = i);

  void _openSettings() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DataScreen()));

  @override
  Widget build(BuildContext context) {
    final tabs = [
      TodayScreen(onOpenPlan: () => _go(1), onOpenProgress: () => _go(2), onOpenSettings: _openSettings),
      const PlanScreen(),
      ProgressScreen(onOpenSettings: _openSettings),
      const LibraryScreen(),
    ];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientGlow()),
          // Las pestañas ocultas conservan su estado, pero sin animar ni
          // participar en transiciones Hero.
          IndexedStack(
            index: _tab,
            children: [
              for (final (i, tab) in tabs.indexed)
                TickerMode(
                  enabled: i == _tab,
                  child: HeroMode(enabled: i == _tab, child: tab),
                ),
            ],
          ),
          Positioned(
            left: Gz.gutter,
            right: Gz.gutter,
            bottom: 16 + bottom,
            child: Row(
              children: [
                Expanded(child: GlassNavBar(items: _items, index: _tab, onSelect: _go)),
                const SizedBox(width: Gz.gap),
                GlassIconButton(
                  icon: Icons.add,
                  tooltip: 'Registro rápido: peso, comida o entrenar',
                  onPressed: () => showQuickLog(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
