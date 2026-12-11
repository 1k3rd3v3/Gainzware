import 'package:material_ui/material_ui.dart';

import 'services.dart';

/// Base de los controladores de pantalla (ADR 0007, "S" de SOLID).
///
/// El controlador carga y guarda datos; el widget solo dibuja. Analogía: el
/// controlador es la cocina y el widget el camarero: el camarero no cocina,
/// solo lleva lo que sale de la cocina.
///
/// Recarga solo cuando cambian los datos (`services.changed()`).
abstract class ScreenController<T> extends ChangeNotifier {
  ScreenController(this.services) {
    services.revision.addListener(reload);
  }

  final AppServices services;
  T? data;
  Object? error;
  bool _disposed = false;

  bool get loading => data == null && error == null;

  /// Lee todo lo que la pantalla necesita. Sin efectos secundarios.
  @protected
  Future<T> load();

  Future<void> reload() async {
    try {
      final value = await load();
      if (_disposed) return;
      data = value;
      error = null;
    } catch (e) {
      if (_disposed) return;
      error = e;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    services.revision.removeListener(reload);
    super.dispose();
  }
}

/// Crea el controlador una vez (con los servicios del contexto), lo destruye
/// al salir y redibuja cuando avisa. Muestra la carga y el error.
class ControllerScope<C extends ScreenController<Object>> extends StatefulWidget {
  const ControllerScope({super.key, required this.create, required this.builder});

  final C Function(AppServices services) create;
  final Widget Function(BuildContext context, C controller) builder;

  @override
  State<ControllerScope<C>> createState() => _ControllerScopeState<C>();
}

class _ControllerScopeState<C extends ScreenController<Object>> extends State<ControllerScope<C>> {
  C? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= widget.create(Services.of(context))..reload();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller!,
        builder: (context, _) {
          final c = _controller!;
          if (c.error != null && c.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No se pudieron cargar los datos:\n${c.error}', textAlign: TextAlign.center),
              ),
            );
          }
          if (c.loading) return const Center(child: CircularProgressIndicator());
          return widget.builder(context, c);
        },
      );
}
