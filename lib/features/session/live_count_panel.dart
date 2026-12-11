import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/device.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../app/voice.dart';
import '../../camera/pose_camera.dart';
import '../../library/exercise.dart';
import '../../vision/vision.dart';

/// Cámara dentro de la sesión: cuenta repeticiones en vivo, las dice en voz
/// alta y corrige según el momento de la serie (ADR 0009). Sin vidrio
/// encima: la GPU es para la visión.
///
/// Cada repetición nueva llama a [onReps] con el total y a [onReport] con
/// el análisis de la serie hasta ese momento. Al guardar la serie, la
/// sesión cambia la `key` y todo vuelve a 0.
class LiveCountPanel extends StatefulWidget {
  const LiveCountPanel({
    super.key,
    required this.exercise,
    required this.coach,
    required this.voice,
    required this.onReps,
    required this.onReport,
    required this.onClose,
  });

  final Exercise exercise;
  final SetContext coach;
  final Voice voice;
  final ValueChanged<int> onReps;
  final ValueChanged<SetReport> onReport;
  final VoidCallback onClose;

  @override
  State<LiveCountPanel> createState() => _LiveCountPanelState();
}

class _LiveCountPanelState extends State<LiveCountPanel> {
  final _camera = PoseCamera();
  late final RepAnalyzer _analyzer = RepAnalyzer(widget.exercise);
  late final SetCoach _coach = SetCoach(widget.exercise, widget.coach);
  List<String> _framing = const [];
  String? _advice;
  bool _adviceWarn = false;
  String? _error;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    widget.voice.load();
    _camera.start(_onFrame).then((_) {
      if (mounted) setState(() {});
    }, onError: (Object e) {
      if (!mounted) return;
      setState(() => _error = e is CameraException && e.code == 'CameraAccessDenied'
          ? 'Permiso de cámara denegado. Actívalo en los ajustes del teléfono.'
          : 'No se pudo abrir la cámara: $e');
    });
  }

  void _onFrame(PoseCameraFrame frame) {
    if (!mounted) return;
    final rep = _analyzer.addFrame(frame.pose);
    final framing = adviseFraming(frame.pose, _analyzer.spec);
    // Se presenta la serie cuando ya estás bien encuadrado: antes no escuchas.
    if (!_opened && framing.isEmpty && _analyzer.validFrames > 0) {
      _opened = true;
      final open = _coach.opening();
      widget.voice.say(open.say, interrupt: true);
      _advice = open.show;
      _adviceWarn = false;
    }
    if (rep != null) {
      final reps = _analyzer.reps;
      final loss = _analyzer.velocityLossPct;
      final cue = _coach.onRep(rep, reps, velocityLossPct: loss);
      widget.voice.say(cue.say, interrupt: true);
      cue.alert ? Device.alertFeedback() : Device.tapFeedback();
      _advice = cue.show;
      _adviceWarn = cue.kind != CueKind.effort && cue.show != null;
      widget.onReps(reps.length);
      widget.onReport(_coach.report(reps, velocityLossPct: loss));
    }
    setState(() => _framing = framing);
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _camera.controller;
    final reps = _analyzer.reps;
    final last = reps.lastOrNull;
    final view = _analyzer.spec.view == CameraView.lateral ? 'de perfil' : 'de frente';
    final voice = widget.voice;
    return GzCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 420,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_error != null)
              Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
            else if (c == null || !c.value.isInitialized)
              const Center(child: CircularProgressIndicator())
            else
              ClipRect(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: c.value.previewSize?.height ?? 480,
                    height: c.value.previewSize?.width ?? 640,
                    child: CameraPreview(c),
                  ),
                ),
              ),
            // Conteo grande, legible a 2–3 m.
            Positioned(
              right: 16,
              top: 12,
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${reps.length}',
                    style: const TextStyle(
                      fontSize: 64,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      shadows: [Shadow(blurRadius: 12)],
                      fontFeatures: [FontFeature.tabularFigures()],
                    )),
                const Text('reps', style: TextStyle(fontWeight: FontWeight.w700, shadows: [Shadow(blurRadius: 8)])),
              ]),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: Row(children: [
                IconButton(
                  tooltip: 'Cerrar cámara',
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xB3141416)),
                ),
                const SizedBox(width: 4),
                ListenableBuilder(
                  listenable: voice,
                  builder: (context, _) => IconButton(
                    tooltip: voice.enabled ? 'Silenciar la voz' : 'Activar la voz',
                    onPressed: () => voice.setEnabled(!voice.enabled),
                    icon: Icon(voice.enabled ? Icons.volume_up_outlined : Icons.volume_off_outlined),
                    style: IconButton.styleFrom(backgroundColor: const Color(0xB3141416)),
                  ),
                ),
              ]),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: ListenableBuilder(
                listenable: voice,
                builder: (context, _) => _InfoStrip(
                  lines: [
                    if (voice.enabled && voice.unavailable)
                      ('Voz', 'Instala la voz en español en Ajustes del teléfono › Texto a voz', true),
                    if (_framing.isNotEmpty) ('Encuadre', _framing.first, true)
                    else if (reps.isEmpty) ('Encuadre', 'Ponte $view, con todo el cuerpo dentro', false),
                    if (_advice != null) (reps.isEmpty ? 'Serie' : 'Ahora', _advice!, _adviceWarn),
                    if (last != null)
                      ('Recorrido', '${(romFraction(last, _analyzer.spec.rep) * 100).clamp(0, 150).round()} % del objetivo', false),
                    if (_analyzer.velocityLossPct case final loss?)
                      ('Velocidad', '−${loss.round()} % frente a las primeras', false),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filas de texto sobre la cámara, con fondo opaco (sin desenfoque).
class _InfoStrip extends StatelessWidget {
  const _InfoStrip({required this.lines});

  final List<(String, String, bool)> lines;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(color: const Color(0xD9141416), borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, text, warn) in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700, color: Gz.muted)),
                  TextSpan(text: text, style: TextStyle(color: warn ? Gz.warn : Gz.text)),
                ])),
              ),
          ],
        ),
      ),
    );
  }
}
