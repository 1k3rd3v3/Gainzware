import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/theme.dart';

/// Health Connect (sueño, pulso y peso) y el aviso de los días de
/// entrenamiento. Todo es opcional y se puede desconectar.
class IntegrationsCard extends StatefulWidget {
  const IntegrationsCard({super.key});

  @override
  State<IntegrationsCard> createState() => _IntegrationsCardState();
}

class _IntegrationsCardState extends State<IntegrationsCard> {
  AppServices? _s;
  bool? _available;
  bool _connected = false;
  bool _reminder = false;
  int _hour = 18;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_s != null) return;
    _s = Services.of(context);
    _refresh();
  }

  Future<void> _refresh() async {
    final s = _s!;
    final available = await s.health.isAvailable();
    final connected = await s.health.isConnected();
    final reminder = await s.reminders.enabled();
    final hour = await s.reminders.hour();
    await s.voice.load();
    if (!mounted) return;
    setState(() {
      _available = available;
      _connected = connected;
      _reminder = reminder;
      _hour = hour;
    });
  }

  void _toast(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      _toast('No se pudo: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  Future<void> _toggleHealth() => _run(() async {
        final s = _s!;
        if (_connected) {
          await s.health.disconnect();
          _toast('Health Connect desconectado y permisos revocados');
          return;
        }
        if (!await s.health.connect()) {
          _toast('No diste permiso. Puedes darlo desde Health Connect.');
          return;
        }
        final n = await s.health.importWeights(DateTime.now());
        if (n > 0) s.changed();
        _toast(n == 0 ? 'Conectado' : 'Conectado: $n pesajes importados');
      });

  Future<void> _setReminder({bool? on, int? hour}) => _run(() async {
        final s = _s!;
        final plan = await s.plans.load();
        final ok = await s.reminders.configure(
          on: on ?? _reminder,
          atHour: hour ?? _hour,
          weekdays: plan?.weekdays ?? const {},
        );
        if (!ok) _toast('Sin permiso de notificaciones: actívalo en los ajustes del teléfono.');
      });

  Future<void> _pickHour() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: _hour, minute: 0));
    if (t != null) await _setReminder(hour: t.hour);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Integraciones', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.waveform_path_ecg),
              title: const Text('Health Connect'),
              subtitle: Text(
                _available == false
                    ? 'No está instalado en este teléfono.'
                    : 'Sueño y pulso del Galaxy Fit, peso de la báscula. Solo lectura; '
                        'los datos no salen del teléfono.',
              ),
              trailing: _available == false
                  ? null
                  : OutlinedButton(
                      onPressed: _busy || _available == null ? null : _toggleHealth,
                      child: Text(_connected ? 'Desconectar' : 'Conectar'),
                    ),
            ),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(CupertinoIcons.bell),
              title: const Text('Aviso los días de entrenar'),
              subtitle: Text('Cada día de tu plan a las ${_hour.toString().padLeft(2, '0')}:00'),
              value: _reminder,
              onChanged: _busy ? null : (v) => _setReminder(on: v),
            ),
            if (_reminder)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: _busy ? null : _pickHour, child: const Text('Cambiar la hora')),
              ),
            Text('Los avisos usan una hora aproximada: Android puede retrasarlos unos minutos.',
                style: theme.textTheme.bodySmall?.copyWith(color: Gz.muted)),
            const Divider(),
            ListenableBuilder(
              listenable: Services.of(context).voice,
              builder: (context, _) {
                final voice = Services.of(context).voice;
                return SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(CupertinoIcons.waveform),
                  title: const Text('Voz durante la serie'),
                  subtitle: const Text('Con la cámara: cuenta las repeticiones y corrige la técnica en voz alta. '
                      'Usa la voz de texto a voz instalada en el teléfono.'),
                  value: voice.enabled,
                  onChanged: voice.setEnabled,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
