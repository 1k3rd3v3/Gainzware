/// Laboratorio de visión: herramienta de PRUEBA, no la interfaz final.
/// Muestra la pose detectada, cuenta repeticiones en vivo y expone las
/// métricas crudas para validar el prototipo.
library;

import 'dart:collection';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../camera/pose_camera.dart';
import '../../library/exercise.dart';
import '../../library/exercise_library.dart';
import '../../vision/vision.dart';

class VisionLabScreen extends StatefulWidget {
  const VisionLabScreen({
    super.key,
    required this.library,
    this.initialExerciseId,
    this.returnsReps = false,
  });

  final ExerciseLibrary library;
  final String? initialExerciseId;

  /// Si es `true`, muestra "Usar N reps" y devuelve el conteo al cerrar.
  final bool returnsReps;

  @override
  State<VisionLabScreen> createState() => _VisionLabScreenState();
}

class _VisionLabScreenState extends State<VisionLabScreen> {
  final _camera = PoseCamera();
  List<Exercise> _exercises = [];
  RepAnalyzer? _analyzer;
  PoseCameraFrame? _frame;
  final _frameTimes = Queue<Duration>();
  String? _error;
  List<String> _framing = const [];

  /// Fotogramas de la grabación en curso (solo puntos del cuerpo).
  List<PoseFrame>? _recording;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _exercises = [for (final e in widget.library.all) if (e.vision != null) e]
        ..sort((a, b) => a.name.compareTo(b.name));
      final initial = _exercises.firstWhere(
          (e) => e.id == (widget.initialExerciseId ?? 'db_curl'),
          orElse: () => _exercises.first);
      setState(() => _analyzer = RepAnalyzer(initial));
      await _camera.start(_onFrame);
      if (mounted) setState(() {});
    } on CameraException catch (e) {
      setState(() => _error = e.code == 'CameraAccessDenied'
          ? 'Permiso de cámara denegado. Actívalo en Ajustes → Apps → gainzware.'
          : 'Error de cámara: ${e.description ?? e.code}');
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  void _onFrame(PoseCameraFrame frame) {
    if (!mounted) return;
    setState(() {
      _frame = frame;
      _analyzer?.addFrame(frame.pose);
      _recording?.add(frame.pose);
      if (_analyzer case final a?) _framing = adviseFraming(frame.pose, a.spec);
      _frameTimes.add(frame.pose.timestamp);
      while (_frameTimes.isNotEmpty &&
          frame.pose.timestamp - _frameTimes.first > const Duration(seconds: 1)) {
        _frameTimes.removeFirst();
      }
    });
  }

  void _select(Exercise e) => setState(() {
        _analyzer = RepAnalyzer(e);
        _recording = null;
      });

  void _startRecording() => setState(() {
        _analyzer?.reset();
        _recording = [];
      });

  /// Detiene la grabación, pregunta el conteo real y la guarda en el
  /// almacenamiento privado de la app (solo puntos, nunca imagen).
  Future<void> _stopRecording() async {
    final frames = _recording;
    final analyzer = _analyzer;
    setState(() => _recording = null);
    if (frames == null || analyzer == null || frames.isEmpty) return;
    final ctrl = TextEditingController(text: '${analyzer.reps.length}');
    final truth = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cuántas repeticiones hiciste?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('La app contó ${analyzer.reps.length}. Escribe las que contaste TÚ: '
                'es la referencia para medir la precisión.'),
            const SizedBox(height: 8),
            TextField(controller: ctrl, keyboardType: TextInputType.number, autofocus: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Descartar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, int.tryParse(ctrl.text.trim())),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (truth == null) return;
    final recording = PoseRecording(
      exerciseId: analyzer.exercise.id,
      recordedAt: DateTime.now(),
      frames: frames,
      trueReps: truth,
    );
    final dir = Directory('${(await getApplicationSupportDirectory()).path}/recordings');
    await dir.create(recursive: true);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    await File('${dir.path}/${analyzer.exercise.id}-$stamp.json').writeAsString(recording.toJson());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Grabación guardada: ${frames.length} fotogramas, $truth reps reales.'),
    ));
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final analyzer = _analyzer;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laboratorio de visión'),
        actions: [
          if (widget.returnsReps && analyzer != null)
            TextButton(
              onPressed: () => Navigator.of(context).pop(analyzer.reps.length),
              child: Text('Usar ${analyzer.reps.length} reps'),
            ),
          IconButton(
            tooltip: _recording == null ? 'Grabar serie (solo puntos)' : 'Detener grabación',
            icon: Icon(_recording == null ? CupertinoIcons.circle : CupertinoIcons.stop_circle,
                color: _recording == null ? null : Colors.redAccent),
            onPressed: analyzer == null
                ? null
                : (_recording == null ? _startRecording : _stopRecording),
          ),
          IconButton(
            tooltip: 'Nueva serie',
            icon: const Icon(CupertinoIcons.arrow_counterclockwise),
            onPressed: analyzer == null ? null : () => setState(analyzer.reset),
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
          : analyzer == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: DropdownButton<Exercise>(
                        isExpanded: true,
                        value: analyzer.exercise,
                        items: [
                          for (final e in _exercises)
                            DropdownMenuItem(
                              value: e,
                              child: Text('${e.name}  ·  vista ${_viewLabel(e.vision!.view)}'),
                            ),
                        ],
                        onChanged: (e) => e == null ? null : _select(e),
                      ),
                    ),
                    Expanded(child: _preview(analyzer)),
                    _MetricsPanel(
                      analyzer: analyzer,
                      fps: _frameTimes.length,
                      processing: _frame?.processing,
                      unsupportedFrames: _camera.unsupportedFrames,
                    ),
                  ],
                ),
    );
  }

  Widget _preview(RepAnalyzer analyzer) {
    final c = _camera.controller;
    if (c == null || !c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: AspectRatio(
        aspectRatio: 1 / c.value.aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(c),
            if (_frame case final f?)
              CustomPaint(
                painter: _SkeletonPainter(f, highlighted: analyzer.lockedSide),
              ),
            if (_framing.isNotEmpty)
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _framing.join('\n'),
                    style: const TextStyle(color: Colors.amberAccent),
                  ),
                ),
              ),
            if (_recording != null)
              const Positioned(
                left: 12,
                bottom: 12,
                child: Text('● GRABANDO PUNTOS', style: TextStyle(color: Colors.redAccent)),
              ),
          ],
        ),
      ),
    );
  }
}

String _viewLabel(CameraView v) => v == CameraView.lateral ? 'lateral' : 'frontal';

class _MetricsPanel extends StatelessWidget {
  const _MetricsPanel({
    required this.analyzer,
    required this.fps,
    required this.processing,
    required this.unsupportedFrames,
  });

  final RepAnalyzer analyzer;
  final int fps;
  final Duration? processing;
  final int unsupportedFrames;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = analyzer.spec;
    final last = analyzer.reps.isEmpty ? null : analyzer.reps.last;
    final angle = analyzer.currentAngle;
    final loss = analyzer.velocityLossPct;
    final small = theme.textTheme.bodySmall;

    return Container(
      width: double.infinity,
      color: theme.colorScheme.surfaceContainer,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${analyzer.reps.length}', style: theme.textTheme.displayMedium),
              const SizedBox(width: 8),
              const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('reps')),
              const Spacer(),
              Text(
                angle == null
                    ? 'sin señal'
                    : '${spec.rep.angle.name}: ${angle.round()}°',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
          LinearProgressIndicator(value: analyzer.currentProgress.clamp(0, 1)),
          const SizedBox(height: 8),
          if (last != null) ...[
            Text(
              'Última rep: ROM ${last.romDeg.round()}° · ida ${_s(last.toTurn)} · '
              'vuelta ${_s(last.toRest)} · esfuerzo ${last.concentricDegPerSec.round()}°/s'
              '${last.lowConfidence ? ' · ⚠ poco confiable' : ''}',
            ),
            const SizedBox(height: 4),
            if (last.faults.isEmpty)
              Text('Sin fallos detectados', style: TextStyle(color: theme.colorScheme.primary))
            else
              for (final f in last.faults)
                Text(
                  '• ${f.message} (${f.measuredDeg.toStringAsFixed(1)}° vs límite ${f.thresholdDeg}°)',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
          ],
          const SizedBox(height: 8),
          Text(
            'Pérdida de velocidad: ${loss == null ? '—' : '${loss.round()} %'} · '
            'seguimiento ${(analyzer.trackingQuality * 100).round()} % · '
            'lado ${analyzer.lockedSide?.name ?? (spec.view == CameraView.frontal ? 'ambos' : '—')}',
            style: small,
          ),
          Text(
            '$fps fps · ${processing?.inMilliseconds ?? '—'} ms/fotograma'
            '${unsupportedFrames > 0 ? ' · $unsupportedFrames fotogramas sin convertir' : ''}'
            ' · en el emulador estos números no representan tu teléfono',
            style: small,
          ),
          if (spec.provisional)
            Text('Umbrales provisionales: sin calibrar con videos anotados.', style: small),
        ],
      ),
    );
  }

  static String _s(Duration d) => '${(d.inMilliseconds / 1000).toStringAsFixed(1)} s';
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter(this.frame, {this.highlighted});

  final PoseCameraFrame frame;
  final Side? highlighted;

  static const _bones = [
    (BodyPoint.shoulder, BodyPoint.elbow),
    (BodyPoint.elbow, BodyPoint.wrist),
    (BodyPoint.shoulder, BodyPoint.hip),
    (BodyPoint.hip, BodyPoint.knee),
    (BodyPoint.knee, BodyPoint.ankle),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / frame.imageSize.width;
    final sy = size.height / frame.imageSize.height;
    Offset at(Keypoint k) => Offset(k.x * sx, k.y * sy);

    for (final side in Side.values) {
      final strong = highlighted == null || highlighted == side;
      for (final (a, b) in _bones) {
        final ka = frame.pose.point(side, a);
        final kb = frame.pose.point(side, b);
        if (ka == null || kb == null) continue;
        final visible = ka.likelihood >= minLikelihood && kb.likelihood >= minLikelihood;
        canvas.drawLine(
          at(ka),
          at(kb),
          Paint()
            ..strokeWidth = strong ? 4 : 2
            ..color = !visible
                ? Colors.grey.withValues(alpha: 0.4)
                : strong
                    ? Colors.greenAccent
                    : Colors.greenAccent.withValues(alpha: 0.4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) => old.frame != frame;
}
