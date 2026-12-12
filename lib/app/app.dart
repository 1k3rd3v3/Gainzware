import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../data/connection.dart';
import '../features/data/data_screen.dart';
import '../features/library/library_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/session/session_screen.dart';
import '../features/today/today_screen.dart';
import '../library/asset_loader.dart';
import 'accent.dart';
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
  // El acento guardado se aplica antes de dibujar la primera pantalla.
  late final Future<AppServices> _services = widget.open().then((s) async {
    await AccentPrefs(s.secrets).load();
    return s;
  });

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

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  int _tab = 0;

  static const _items = [
    NavItem('Hoy', CupertinoIcons.bolt, CupertinoIcons.bolt_fill),
    NavItem('Plan', CupertinoIcons.calendar, CupertinoIcons.calendar_today),
    NavItem('Progreso', CupertinoIcons.graph_square, CupertinoIcons.chart_bar_alt_fill),
    NavItem('Ejercicios', Icons.fitness_center_outlined, Icons.fitness_center),
  ];

  /// Cuánto se ha desplazado cada pestaña: mueve la luz (paralaje) y decide
  /// cuándo aparece el título compacto de vidrio arriba.
  final _scroll = List<double>.filled(_items.length, 0);

  /// El desplazamiento de la pestaña visible. Solo lo escuchan la luz y el
  /// título compacto: así el scroll no reconstruye las pantallas.
  final _activeScroll = ValueNotifier<double>(0);

  late final List<Widget> _tabs = [
    TodayScreen(onOpenPlan: () => _go(1), onOpenProgress: () => _go(2), onOpenSettings: _openSettings),
    const PlanScreen(),
    ProgressScreen(onOpenSettings: _openSettings),
    const LibraryScreen(),
  ];

  /// Entrada de la pestaña al cambiar: aparece y se asienta con un muelle.
  late final AnimationController _enter = AnimationController(vsync: this, duration: Gz.slow, value: 1);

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

  @override
  void dispose() {
    _enter.dispose();
    _activeScroll.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    _activeScroll.value = _scroll[i];
    if (MediaQuery.disableAnimationsOf(context)) return;
    _enter.forward(from: 0);
  }

  /// Solo el scroll vertical principal de la pestaña (profundidad 0), no
  /// las listas horizontales de dentro.
  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final y = n.metrics.pixels.clamp(0.0, 2000.0);
    _scroll[_tab] = y;
    _activeScroll.value = y;
    return false;
  }

  static const _ctaSize = 76.0;

  /// Entrena ahora: la sesión del plan (o libre si aún no hay plan).
  void _train() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SessionScreen()));

  void _openSettings() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DataScreen()));

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: ValueListenableBuilder(
              valueListenable: _activeScroll,
              builder: (context, y, _) => LightField(layout: _tab, scroll: y),
            ),
          ),
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: AnimatedBuilder(
              animation: _enter,
              builder: (context, child) {
                final v = Gz.spring.transform(_enter.value);
                return Opacity(
                  opacity: Curves.easeOut.transform(_enter.value),
                  child: Transform.scale(scale: 0.97 + 0.03 * v, child: child),
                );
              },
              // Las pestañas ocultas conservan su estado, pero sin animar ni
              // participar en transiciones Hero.
              child: IndexedStack(
                index: _tab,
                children: [
                  for (final (i, tab) in _tabs.indexed)
                    TickerMode(
                      enabled: i == _tab,
                      child: HeroMode(enabled: i == _tab, child: tab),
                    ),
                ],
              ),
            ),
          ),
          // Borde superior: el contenido se funde bajo la barra de estado en
          // vez de chocar con ella.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: pad.top + 28,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xE60E0F12), Color(0x000E0F12)],
                  ),
                ),
              ),
            ),
          ),
          // Título compacto de vidrio cuando el grande ya se fue de la vista.
          Positioned(
            top: pad.top + 6,
            left: 0,
            right: 0,
            child: ValueListenableBuilder(
              valueListenable: _activeScroll,
              builder: (context, y, _) {
                final compact = y > 64;
                // Solo informa: los toques pasan al contenido de debajo.
                return IgnorePointer(
                  child: AnimatedSlide(
                    offset: compact ? Offset.zero : const Offset(0, -0.6),
                    duration: Gz.medium,
                    curve: Gz.spring,
                    child: AnimatedOpacity(
                      opacity: compact ? 1 : 0,
                      duration: Gz.fast,
                      child: Center(
                        child: Glass(
                          radius: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                          child: Text(_items[_tab].label,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Gz.text)),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: Gz.gutter,
            right: Gz.gutter,
            bottom: 16 + pad.bottom,
            child: GlassNavBar(items: _items, index: _tab, onSelect: _go, centerGap: _ctaSize + 8),
          ),
          // Acción principal: grande, en el centro y de alto contraste, fácil
          // de pulsar con el pulgar (y con la mano sudada).
          Positioned(
            bottom: 16 + pad.bottom + 32 - _ctaSize / 2 + 10,
            left: 0,
            right: 0,
            child: Center(child: TrainButton(size: _ctaSize, onPressed: _train)),
          ),
        ],
      ),
    );
  }
}
