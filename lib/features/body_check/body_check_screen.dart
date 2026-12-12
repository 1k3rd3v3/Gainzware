import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/private_gate.dart';
import '../../app/screen_controller.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../data/body_metrics_repository.dart';
import '../../engine/engine.dart';
import '../progress/body_log.dart';
import 'photo_codec.dart';

class BodyCheckData {
  const BodyCheckData({required this.measurements, required this.photos, required this.trend});

  final List<Measurement> measurements;
  final List<PhotoInfo> photos;
  final List<TrendPoint> trend;
}

class BodyCheckController extends ScreenController<BodyCheckData> {
  BodyCheckController(super.services);

  @override
  Future<BodyCheckData> load() async => BodyCheckData(
        measurements: await services.bodyMetrics.measurements(),
        photos: await services.bodyMetrics.photos(),
        trend: weightTrend(await services.body.weights()),
      );

  /// Guarda una medida escrita a mano. Devuelve un error o null.
  Future<String?> addMeasurement({String waist = '', String arm = '', String chest = '', String thigh = ''}) async {
    double? read(String t) => t.trim().isEmpty ? null : BodyLog.parse(t);
    final values = [read(waist), read(arm), read(chest), read(thigh)];
    for (final (i, t) in [waist, arm, chest, thigh].indexed) {
      if (t.trim().isNotEmpty && values[i] == null) return 'Revisa las medidas: solo números (cm)';
    }
    try {
      await services.bodyMetrics.addMeasurement(Measurement(
        measuredAt: DateTime.now(),
        waistCm: values[0],
        armCm: values[1],
        chestCm: values[2],
        thighCm: values[3],
      ));
      services.changed();
      return null;
    } on ArgumentError catch (e) {
      return '${e.message}';
    } catch (e) {
      return 'No se guardó: revisa que las medidas sean realistas';
    }
  }

  Future<void> addPhoto(PhotoPose pose, Uint8List raw) async {
    final png = await cleanProgressPhoto(raw);
    await services.bodyMetrics.addPhoto(pose: pose, png: png, takenAt: DateTime.now());
    services.changed();
  }

  Future<void> deletePhoto(String id) async {
    await services.bodyMetrics.deletePhoto(id);
    services.changed();
  }
}

/// Abre Medidas y fotos tras pedir huella o PIN.
Future<void> openBodyCheck(BuildContext context) async {
  final services = Services.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final result = await services.privateGate.unlock('Desbloquea para ver tus medidas y fotos');
  switch (result) {
    case GateResult.unlocked:
      navigator.push(MaterialPageRoute(builder: (_) => const BodyCheckScreen()));
    case GateResult.cancelled:
      break;
    case GateResult.unavailable:
      messenger.showSnackBar(const SnackBar(
        content: Text('Configura un bloqueo de pantalla (huella o PIN) en el teléfono para proteger tus fotos.'),
      ));
  }
}

/// Medidas corporales y fotos de progreso. Solo se llega aquí desbloqueando.
class BodyCheckScreen extends StatelessWidget {
  const BodyCheckScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Medidas y fotos')),
        body: ControllerScope<BodyCheckController>(
          create: BodyCheckController.new,
          builder: (context, c) {
            final d = c.data!;
            return ListView(
              padding: const EdgeInsets.fromLTRB(Gz.gutter, 8, Gz.gutter, 40),
              children: [
                _MeasurementsCard(data: d),
                const SizedBox(height: Gz.gap),
                _NewMeasurementCard(controller: c),
                const SizedBox(height: 20),
                const Text('FOTOS DE PROGRESO', style: Gz.kickerStyle),
                const SizedBox(height: 4),
                const Text(
                  'Misma luz, misma hora y misma pose cada vez. Se guardan sin ubicación ni datos '
                  'de la cámara, cifradas en el teléfono, y no salen en la exportación.',
                  style: Gz.noteStyle,
                ),
                const SizedBox(height: 10),
                for (final pose in PhotoPose.values) ...[
                  _PoseRow(pose: pose, photos: [for (final p in d.photos) if (p.pose == pose) p], controller: c),
                  const SizedBox(height: Gz.gap),
                ],
              ],
            );
          },
        ),
      );
}

class _MeasurementsCard extends StatelessWidget {
  const _MeasurementsCard({required this.data});

  final BodyCheckData data;

  @override
  Widget build(BuildContext context) {
    final ms = data.measurements;
    if (ms.isEmpty) {
      return const GzCard(
        padding: EdgeInsets.all(20),
        child: Text(
          'Aún no hay medidas. Mide cada 2–4 semanas, por la mañana y con la cinta sin apretar: '
          'junto con el peso, dicen si lo que ganas es sobre todo músculo.',
          style: TextStyle(color: Gz.muted, height: 1.4),
        ),
      );
    }
    (double, double?)? pair(double? Function(Measurement) f) {
      final values = [for (final m in ms) if (f(m) != null) f(m)!];
      if (values.isEmpty) return null;
      return (values.last, values.length > 1 ? values.last - values.first : null);
    }

    final first = ms.first.measuredAt;
    double? weightChange;
    if (data.trend.isNotEmpty) {
      final from = data.trend.where((p) => !p.day.isBefore(DateTime(first.year, first.month, first.day))).firstOrNull;
      if (from != null) weightChange = data.trend.last.trendKg - from.trendKg;
    }
    Widget cell(String label, (double, double?)? v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Gz.labelStyle),
            ValueUnit(v == null ? '—' : decimal(v.$1), 'cm', size: 22),
            Text(
              v?.$2 == null ? ' ' : '${v!.$2! >= 0 ? '+' : '−'}${decimal(v.$2!.abs())} cm',
              style: Gz.noteStyle,
            ),
          ]),
        );
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Desde el ${shortDate(first)}', style: Gz.labelStyle),
        const SizedBox(height: 10),
        Row(children: [cell('Cintura', pair((m) => m.waistCm)), cell('Brazo', pair((m) => m.armCm))]),
        const SizedBox(height: 10),
        Row(children: [cell('Pecho', pair((m) => m.chestCm)), cell('Muslo', pair((m) => m.thighCm))]),
        if (weightChange != null) ...[
          const SizedBox(height: 10),
          Text(
            'En el mismo periodo, tu peso (tendencia) cambió '
            '${weightChange >= 0 ? '+' : '−'}${decimal(weightChange.abs())} kg. Si subes de peso y la '
            'cintura crece mucho más deprisa que brazo y pecho, revisa el superávit.',
            style: const TextStyle(color: Gz.muted, height: 1.4),
          ),
        ],
      ]),
    );
  }
}

class _NewMeasurementCard extends StatefulWidget {
  const _NewMeasurementCard({required this.controller});

  final BodyCheckController controller;

  @override
  State<_NewMeasurementCard> createState() => _NewMeasurementCardState();
}

class _NewMeasurementCardState extends State<_NewMeasurementCard> {
  final _fields = {for (final k in ['Cintura', 'Brazo', 'Pecho', 'Muslo']) k: TextEditingController()};

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final f = _fields;
    final error = await widget.controller.addMeasurement(
      waist: f['Cintura']!.text,
      arm: f['Brazo']!.text,
      chest: f['Pecho']!.text,
      thigh: f['Muslo']!.text,
    );
    if (!mounted) return;
    if (error == null) {
      for (final c in f.values) {
        c.clear();
      }
      FocusScope.of(context).unfocus();
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Medidas guardadas')));
  }

  @override
  Widget build(BuildContext context) {
    Widget field(String k) => Expanded(
          child: TextField(
            controller: _fields[k],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: '$k (cm)'),
          ),
        );
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Nueva medida', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Anota solo lo que midas hoy.', style: Gz.noteStyle),
        const SizedBox(height: 12),
        Row(children: [field('Cintura'), const SizedBox(width: 8), field('Brazo')]),
        const SizedBox(height: 8),
        Row(children: [field('Pecho'), const SizedBox(width: 8), field('Muslo')]),
        const SizedBox(height: 12),
        FilledButton(onPressed: _save, child: const Text('Guardar medidas')),
      ]),
    );
  }
}

class _PoseRow extends StatelessWidget {
  const _PoseRow({required this.pose, required this.photos, required this.controller});

  final PhotoPose pose;
  final List<PhotoInfo> photos;
  final BodyCheckController controller;

  Future<void> _add(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(CupertinoIcons.camera),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(CupertinoIcons.photo_on_rectangle),
            title: const Text('Elegir de la galería'),
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(source: source, requestFullMetadata: false);
    if (file == null) return;
    await controller.addPhoto(pose, await file.readAsBytes());
  }

  @override
  Widget build(BuildContext context) => GzCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(pose.label, style: const TextStyle(fontWeight: FontWeight.w700))),
            TextButton.icon(onPressed: () => _add(context), icon: const Icon(CupertinoIcons.camera_on_rectangle), label: const Text('Añadir')),
          ]),
          if (photos.isEmpty)
            const Text('Sin fotos todavía.', style: Gz.noteStyle)
          else
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => _Thumb(
                  photo: photos[i],
                  first: photos.last,
                  controller: controller,
                ),
              ),
            ),
        ]),
      );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.photo, required this.first, required this.controller});

  final PhotoInfo photo;

  /// La foto más antigua de la misma pose, para comparar.
  final PhotoInfo first;
  final BodyCheckController controller;

  @override
  Widget build(BuildContext context) {
    final repo = controller.services.bodyMetrics;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => _PhotoCompare(photo: photo, first: first, controller: controller),
      )),
      child: Column(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 84,
            height: 108,
            child: _PhotoImage(load: () => repo.photoBytes(photo.id)),
          ),
        ),
        const SizedBox(height: 4),
        Text(shortDate(photo.takenAt), style: Gz.noteStyle),
      ]),
    );
  }
}

/// Esta foto junto a la primera de su pose.
class _PhotoCompare extends StatelessWidget {
  const _PhotoCompare({required this.photo, required this.first, required this.controller});

  final PhotoInfo photo;
  final PhotoInfo first;
  final BodyCheckController controller;

  Future<void> _delete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar esta foto?'),
        content: const Text('Se borra del teléfono y no se puede recuperar.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Borrar', style: TextStyle(color: Gz.warn)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await controller.deletePhoto(photo.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final repo = controller.services.bodyMetrics;
    final same = first.id == photo.id;
    Widget side(PhotoInfo p, String label) => Expanded(
          child: Column(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _PhotoImage(load: () => repo.photoBytes(p.id), fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 6),
            Text('$label · ${shortDate(p.takenAt)}', style: Gz.labelStyle),
          ]),
        );
    return Scaffold(
      appBar: AppBar(
        title: Text(photo.pose.label),
        actions: [
          IconButton(tooltip: 'Borrar foto', onPressed: () => _delete(context), icon: const Icon(CupertinoIcons.trash)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(Gz.gutter),
        child: Row(children: [
          if (!same) ...[side(first, 'Primera'), const SizedBox(width: Gz.gap)],
          side(photo, same ? 'Única' : 'Esta'),
        ]),
      ),
    );
  }
}

class _PhotoImage extends StatefulWidget {
  const _PhotoImage({required this.load, this.fit = BoxFit.cover});

  final Future<Uint8List?> Function() load;
  final BoxFit fit;

  @override
  State<_PhotoImage> createState() => _PhotoImageState();
}

class _PhotoImageState extends State<_PhotoImage> {
  late final Future<Uint8List?> _bytes = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _bytes,
        builder: (context, s) => s.data == null
            ? const ColoredBox(color: Gz.surfaceHigh)
            : Image.memory(s.data!, fit: widget.fit, gaplessPlayback: true),
      );
}
