import 'package:camera/camera.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/device.dart';
import '../../app/theme.dart';
import '../../app/voice.dart';
import '../../camera/pose_camera.dart';
import '../../engine/engine.dart' show velocityRirEstimate;
import '../../library/exercise.dart';
import '../../vision/vision.dart';
import '../../app/services.dart';
import 'live_overlay.dart';
import 'set_report_card.dart' show scoreColor;

/// Cámara dentro de la sesión (ADR 0009 y 0013): cuenta repeticiones en
/// vivo, dibuja el segmento que mide, muestra y dice la fase del
/// movimiento, corrige según el momento de la serie y detecta cuándo
/// terminaste. Sin vidrio encima: la GPU es para la visión.
///
/// Cada repetición nueva llama a [onReps] con el total y a [onReport] con el
/// análisis hasta ese momento. Al guardar la serie, la sesión cambia la
/// `key` y todo vuelve a 0.
class LiveCountPanel extends StatefulWidget {
  const LiveCountPanel({
    super.key,
    required this.exercise,
    required this.coach,
    required this.voice,
    required this.onReps,
    required this.onReport,
    required this.onClose,
    this.onSave,
  });

  final Exercise exercise;
  final SetContext coach;
  final Voice voice;
  final ValueChanged<int> onReps;
  final ValueChanged<SetReport> onReport;
  final VoidCallback onClose;

  /// Guardar la serie desde el aviso de "serie terminada".
  final VoidCallback? onSave;

  @override
  State<LiveCountPanel> createState() => _LiveCountPanelState();
}

class _LiveCountPanelState extends State<LiveCountPanel> {
  /// Preferencias mientras la app está abierta: se recuerdan entre series.
  static bool _useFront = true;
  static bool _phaseVoice = true;

  final _camera = PoseCamera();
  late final RepAnalyzer _analyzer = RepAnalyzer(widget.exercise);
  late final SetCoach _coach = SetCoach(widget.exercise, widget.coach);
  PoseCameraFrame? _frame;
  List<String> _framing = const [];
  List<String> _notes = const [];
  String? _advice;
  bool _adviceWarn = false;
  String? _error;
  bool _opened = false;
  bool _switching = false;
  String? _ended;

  /// Estatura (perfil) para la velocidad lineal estimada; null sin perfil.
  double? _heightCm;

  /// Destello de corrección: el marco del HUD se pone rojo un momento.
  bool _alert = false;

  void _flash() {
    setState(() => _alert = true);
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _alert = false);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_heightCm == null) {
      Services.of(context).profiles.load().then((p) {
        if (mounted && p != null) setState(() => _heightCm = p.heightCm);
      }, onError: (_) {});
    }
  }

  @override
  void initState() {
    super.initState();
    widget.voice.load();
    _open();
  }

  Future<void> _open() async {
    try {
      await _camera.start(_onFrame, front: _useFront);
      if (mounted) setState(() => _error = null);
    } catch (e) {
      if (!mounted) return;
      final text = '$e';
      setState(() => _error = e is CameraException && e.code.contains('Access')
          ? 'Permiso de cámara denegado. Actívalo en Ajustes del teléfono › Apps › Gainzware › Permisos.'
          : text.contains('less cameras') || text.contains('No hay cámaras') || text.contains('No available camera')
              ? 'Este dispositivo no tiene una cámara disponible. Prueba con la otra cámara o cierra otras apps que la usen.'
              : 'No se pudo abrir la cámara. Ciérrala y vuelve a abrirla.\n\nDetalle: ${text.length > 160 ? '${text.substring(0, 160)}…' : text}');
    }
  }

  Future<void> _flip() async {
    if (_switching) return;
    setState(() => _switching = true);
    _useFront = !_useFront;
    await _camera.stop();
    // La señal cambia de cámara: el conteo sigue, el lado y la vista se
    // vuelven a elegir.
    _analyzer.lockedSide = null;
    await _open();
    if (mounted) setState(() => _switching = false);
  }

  void _onFrame(PoseCameraFrame frame) {
    if (!mounted) return;
    final rep = _analyzer.addFrame(frame.pose);
    final spec = _analyzer.spec;
    final framing = adviseFraming(frame.pose, spec);
    final voice = widget.voice;

    // Se presenta la serie cuando ya puedes contar: antes no escuchas.
    if (!_opened && framing.isEmpty && _analyzer.validFrames > 0) {
      _opened = true;
      final open = _coach.opening();
      voice.say(open.say, interrupt: true);
      _advice = open.show;
      _adviceWarn = false;
      _notes = framingNotes(frame.pose, spec);
    }

    if (rep != null) {
      final reps = _analyzer.reps;
      final loss = _analyzer.velocityLossPct;
      final cue = _coach.onRep(rep, reps, velocityLossPct: loss);
      voice.say(cue.say, interrupt: true);
      cue.alert ? Device.alertFeedback() : Device.tapFeedback();
      if (cue.alert) _flash();
      _advice = cue.show;
      _adviceWarn = cue.kind == CueKind.stop || (cue.kind != CueKind.effort && cue.show != null);
      _ended = null;
      widget.onReps(reps.length);
      widget.onReport(_coach.report(reps, velocityLossPct: loss));
      // Las notas de encuadre se revisan entre repeticiones, no en cada
      // fotograma (no parpadean).
      _notes = framingNotes(frame.pose, spec);
    } else if (_analyzer.takePhaseChange() case final phase? when _phaseVoice && _opened) {
      // Voz de fases: una palabra, en cola (no corta el número).
      if (_coach.onPhase(phase) case final cue?) voice.say(cue.say);
    }

    if (_analyzer.takeSetEnd()) {
      final end = _coach.onSetEnd(_analyzer.reps, velocityLossPct: _analyzer.velocityLossPct);
      voice.say(end.say, interrupt: true);
      Device.alertFeedback();
      _ended = end.show;
    }

    setState(() {
      _frame = frame;
      _framing = framing;
    });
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
    final voice = widget.voice;
    final loss = _analyzer.velocityLossPct;
    final rir = loss == null ? null : velocityRirEstimate(loss).value;
    final frame = _frame;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Gz.cardRadius),
      child: ColoredBox(
        color: Gz.surface,
        child: SizedBox(
          height: 470,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
                  child: Center(child: Text(_error!, textAlign: TextAlign.center, style: Gz.noteStyle.copyWith(fontSize: 14))),
                )
              else if (c == null || !c.value.isInitialized || _switching)
                const Center(child: CircularProgressIndicator())
              else
                ClipRect(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: c.value.previewSize?.height ?? 480,
                      height: c.value.previewSize?.width ?? 640,
                      child: Stack(fit: StackFit.expand, children: [
                        CameraPreview(c),
                        // Segmento medido y su ángulo, encima de la imagen.
                        if (frame != null)
                          CustomPaint(
                            painter: LimbOverlay(
                              pose: frame.pose,
                              imageSize: frame.imageSize,
                              angle: _analyzer.spec.rep.angle,
                              side: _analyzer.lockedSide,
                              bothSides: _analyzer.spec.view == CameraView.frontal,
                              phase: _analyzer.phase,
                              mirror: _camera.front,
                              depth: _analyzer.useDepth,
                              trail: _analyzer.trail,
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
              // Marco de telemetría: escuadras en el color del acento; rojo un
              // instante cuando hay que corregir la postura.
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: Gz.fast,
                    child: CustomPaint(key: ValueKey(_alert), painter: HudFrame(_alert ? Gz.warn : Gz.accent, alert: _alert)),
                  ),
                ),
              ),
              // Fase y medidor del recorrido, a la izquierda.
              Positioned(
                left: 12,
                top: 64,
                bottom: 140,
                child: PhaseMeter(phase: _analyzer.phase, progress: _analyzer.rangeProgress, active: _opened),
              ),
              // Conteo grande, legible a 2–3 m.
              Positioned(
                right: 16,
                top: 10,
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  AnimatedSwitcher(
                    duration: Gz.medium,
                    switchInCurve: Gz.spring,
                    transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                    child: Text('${reps.length}',
                        key: ValueKey(reps.length),
                        style: Gz.number(72).copyWith(shadows: const [Shadow(blurRadius: 14)])),
                  ),
                  const Text('reps', style: TextStyle(fontWeight: FontWeight.w700, shadows: [Shadow(blurRadius: 8)])),
                  if (last != null && !last.lowConfidence)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: () {
                        final score = scoreRep(last, _analyzer.spec).value;
                        return _Chip('Técnica ${score.round()}', color: scoreColor(score));
                      }(),
                    ),
                  if (rir != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _Chip('RIR ~$rir', color: Gz.recovery),
                    ),
                ]),
              ),
              // Controles: cerrar, voz, voz de fases, cambiar cámara.
              Positioned(
                left: 8,
                top: 8,
                child: ListenableBuilder(
                  listenable: voice,
                  builder: (context, _) => Row(children: [
                    _RoundButton(icon: CupertinoIcons.xmark, tooltip: 'Cerrar cámara', onTap: widget.onClose),
                    _RoundButton(
                      icon: voice.enabled ? CupertinoIcons.speaker_2 : CupertinoIcons.speaker_slash,
                      tooltip: voice.enabled ? 'Silenciar la voz' : 'Activar la voz',
                      onTap: () => voice.setEnabled(!voice.enabled),
                    ),
                    _RoundButton(
                      icon: CupertinoIcons.waveform,
                      tooltip: _phaseVoice ? 'Dejar de decir las fases' : 'Decir las fases (sube, baja…)',
                      selected: _phaseVoice,
                      onTap: () => setState(() => _phaseVoice = !_phaseVoice),
                    ),
                    _RoundButton(
                      icon: CupertinoIcons.camera_rotate,
                      tooltip: _camera.front ? 'Usar la cámara trasera' : 'Usar la cámara frontal (te ves)',
                      onTap: _flip,
                    ),
                  ]),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: ListenableBuilder(
                  listenable: voice,
                  builder: (context, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_ended != null) ...[
                        _EndBanner(text: _ended!, onSave: widget.onSave),
                        const SizedBox(height: 8),
                      ],
                      _InfoStrip(
                        lines: [
                          if (_camera.lastError case final e? when _camera.errors > 3)
                            ('Error', 'el modelo de pose falló ${_camera.errors} veces: $e', true),
                          if (voice.enabled && voice.unavailable)
                            ('Voz', 'Instala la voz en español: Ajustes del teléfono › Texto a voz', true),
                          if (_framing.isNotEmpty)
                            ('Encuadre', _framing.first, true)
                          else if (!_opened)
                            ('Encuadre', 'Ponte donde se vea el ${_jointName(_analyzer.spec.rep.angle)} y empieza', false),
                          if (_advice != null) (reps.isEmpty ? 'Serie' : 'Ahora', _advice!, _adviceWarn),
                          if (_notes.isNotEmpty && _framing.isEmpty) ('Nota', _notes.first, false),
                        ],
                        chips: [
                          if (last != null)
                            _Chip('Recorrido ${(romFraction(last, _analyzer.spec.rep) * 100).clamp(0, 150).round()} %',
                                color: Gz.training),
                          if (last != null)
                            _Chip('Tempo ${_s(last.concentric)}/${_s(_eccentric(last))} s', color: Gz.text),
                          if (loss != null) _Chip('Velocidad −${loss.round()} %', color: Gz.strength),
                          if (last != null && _heightCm != null)
                            if (estimatedVelocityMps(last, _analyzer.spec, heightCm: _heightCm!) case final v?)
                              _Chip('VBT ${v.toStringAsFixed(2).replaceAll('.', ',')} m/s · est.', color: Gz.strength),
                          if (last?.asymmetryPct case final a?)
                            _Chip('Simetría ${a.round()} %', color: a > asymmetryOkPct ? Gz.kcal : Gz.weight),
                          _Chip(
                            'Seguimiento ${(_analyzer.trackingQuality * 100).round()} %'
                            '${_camera.fps > 0 ? ' · ${_camera.fps.round()} fps' : ''}'
                            '${_analyzer.useDepth ? ' · 3D' : ''}',
                            color: _analyzer.trackingQuality < 0.7 && _analyzer.totalFrames > 30 ? Gz.warn : Gz.muted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Duration _eccentric(RepMetrics r) =>
      _analyzer.spec.rep.concentric == ConcentricPhase.toTurn ? r.toRest : r.toTurn;
}

String _s(Duration d) => (d.inMilliseconds / 1000).toStringAsFixed(1).replaceAll('.', ',');

String _jointName(JointAngle a) => switch (a) {
      JointAngle.elbow => 'brazo entero (hombro, codo y muñeca)',
      JointAngle.shoulderFlexion || JointAngle.shoulderAbduction => 'brazo y la cadera',
      JointAngle.hip => 'tronco y el muslo',
      JointAngle.knee => 'pierna entera (cadera, rodilla y tobillo)',
      JointAngle.trunkLean => 'tronco',
    };

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, required this.onTap, this.selected = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 4),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          isSelected: selected,
          icon: Icon(icon, size: 20),
          style: IconButton.styleFrom(
            backgroundColor: selected ? Gz.text : const Color(0xB3141416),
            foregroundColor: selected ? Gz.bg : Gz.text,
            fixedSize: const Size.square(44),
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        // Lectura de instrumento: mono, esquinas firmes y borde fino.
        decoration: BoxDecoration(
          color: const Color(0xD90D0F12),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(text, style: TextStyle(fontFamily: Gz.mono, fontSize: 11, fontWeight: FontWeight.w600, color: color)),
      );
}

/// "Serie terminada" con el botón de guardar a mano: sin tocar el teléfono
/// más de una vez.
class _EndBanner extends StatelessWidget {
  const _EndBanner({required this.text, required this.onSave});

  final String text;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: const Color(0xF0141416),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Gz.weight.withValues(alpha: 0.6)),
        ),
        child: Row(children: [
          Icon(CupertinoIcons.flag, color: Gz.weight, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3))),
          if (onSave != null) ...[
            const SizedBox(width: 8),
            FilledButton(onPressed: onSave, child: const Text('Guardar')),
          ],
        ]),
      );
}

/// Filas de texto y datos sobre la cámara, con fondo opaco (sin desenfoque).
class _InfoStrip extends StatelessWidget {
  const _InfoStrip({required this.lines, required this.chips});

  final List<(String, String, bool)> lines;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chips.isNotEmpty) Wrap(spacing: 6, runSpacing: 6, children: chips),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(color: const Color(0xD9141416), borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (label, text, warn) in lines.take(3))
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
            ),
          ],
        ],
      );
}
