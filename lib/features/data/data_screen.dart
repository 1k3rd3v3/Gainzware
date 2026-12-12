import 'package:file_picker/file_picker.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/accent.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/backup.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart' show Sex;
import '../../library/exercise.dart';
import '../vision_lab/vision_lab_screen.dart';
import 'integrations_card.dart';

const _confirmedFlag = 'gainzware.recovery_code_confirmed.v1';

class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  AppServices? _services;
  Sex _sex = Sex.male;
  final _birthYear = TextEditingController();
  final _height = TextEditingController();
  final _handle = TextEditingController(text: '2');
  final _plates = TextEditingController(text: '2×4, 1×8, 0.5×4');
  double _gainPct = 0.35;
  Set<Equipment> _equipment = {...AthleteProfile.homeEquipment};
  Set<Equipment> _gymEquipment = {};
  TrainingLocation _location = TrainingLocation.home;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_services == null) {
      _services = Services.of(context);
      _services!.profiles.load().then((p) {
        if (p == null || !mounted) return;
        setState(() {
          _sex = p.sex;
          _birthYear.text = '${p.birthYear}';
          _height.text = p.heightCm.toStringAsFixed(0);
          _gainPct = p.targetGainPct;
          _equipment = {...p.equipment};
          _gymEquipment = {...p.gymEquipment};
          _location = p.location;
          _handle.text = '${p.handleKg}';
          _plates.text = p.plates.entries.map((e) => '${_num(e.key)}×${e.value}').join(', ');
        });
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_birthYear, _height, _handle, _plates]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _num(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  /// "2×4, 1×8, 0.5×4" → {2.0: 4, 1.0: 8, 0.5: 4}
  static Map<double, int>? _parsePlates(String text) {
    final result = <double, int>{};
    for (final part in text.split(',')) {
      final p = part.trim();
      if (p.isEmpty) continue;
      final m = RegExp(r'^([\d.]+)\s*[x×]\s*(\d+)$').firstMatch(p.replaceAll(',', '.'));
      if (m == null) return null;
      result[double.parse(m[1]!)] = int.parse(m[2]!);
    }
    return result;
  }

  Future<void> _saveProfile() async {
    final year = int.tryParse(_birthYear.text.trim());
    final height = double.tryParse(_height.text.trim().replaceAll(',', '.'));
    final handle = double.tryParse(_handle.text.trim().replaceAll(',', '.'));
    final plates = _parsePlates(_plates.text);
    if (year == null || height == null || handle == null || plates == null) {
      return _toast('Revisa año, altura, maneral y discos (formato: 2×4, 1×8)');
    }
    try {
      await _services!.profiles.save(AthleteProfile(
        sex: _sex,
        birthYear: year,
        heightCm: height,
        targetGainPct: _gainPct,
        equipment: _equipment,
        handleKg: handle,
        plates: plates,
        gymEquipment: _gymEquipment,
        location: _location,
      ));
      _services!.changed();
      _toast('Perfil guardado');
    } catch (e) {
      _toast('No se guardó: $e');
    }
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final recovery = await obtainRecoveryCode(_services!.secrets);
      final confirmed = await _services!.secrets.read(_confirmedFlag) == 'yes';
      if (!confirmed) {
        if (!mounted) return;
        final ok = await _confirmRecoveryCode(recovery.code);
        if (ok != true) return;
        await _services!.secrets.write(_confirmedFlag, 'yes');
      }
      final bytes = await _services!.backup.export(recovery.code);
      final now = DateTime.now();
      final name = 'gainzware-${now.year}-${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}.gzwb';
      final result = await SharePlus.instance.share(ShareParams(
        title: 'Exportación cifrada de Gainzware',
        files: [XFile.fromData(bytes, mimeType: 'application/octet-stream', name: name)],
        fileNameOverrides: [name],
      ));
      // Solo cuenta como respaldo si no cancelaste el menú de compartir.
      if (result.status != ShareResultStatus.dismissed) {
        await _services!.backupReminder.markExported(DateTime.now());
        _services!.changed();
      }
    } catch (e) {
      _toast('No se pudo exportar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final stored = await _services!.secrets.read(recoveryCodeName);
      if (!mounted) return;
      final code = await _askRecoveryCode(stored);
      if (code == null) return;
      final report = await _services!.backup.restore(bytes, code);
      _services!.changed();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Restauración completa'),
          content: Text(
            '${report.inserted} registros nuevos, ${report.alreadyPresent} ya estaban.'
            '${report.conflictingSetEvents.isEmpty ? '' : '\n\n${report.conflictingSetEvents.length} '
                'correcciones chocaron con correcciones locales; se conservó la versión local.'}',
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );
    } on BackupAuthenticationException {
      _toast('Código incorrecto, o el archivo fue modificado o está dañado.');
    } on BackupFormatException catch (e) {
      _toast(e.message);
    } on FormatException catch (e) {
      _toast(e.message);
    } catch (e) {
      _toast('No se pudo importar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _confirmRecoveryCode(String code) {
    final lastGroup = code.split('-').last;
    final ctrl = TextEditingController();
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Tu código de recuperación'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(code,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 18, letterSpacing: 1)),
              const SizedBox(height: 12),
              const Text(
                'Anótalo FUERA del teléfono (papel o gestor de contraseñas). '
                'Sin él, nadie —ni tú— puede abrir tus exportaciones si pierdes '
                'este teléfono.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(labelText: 'Último grupo del código'),
                onChanged: (_) => setLocal(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(
              onPressed: ctrl.text.trim().toUpperCase() == lastGroup
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('Ya lo anoté'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _askRecoveryCode(String? stored) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Código de recuperación'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'XXXX-XXXX-XXXX-XXXX-XXXX-XXXX'),
        ),
        actions: [
          if (stored != null)
            TextButton(
              onPressed: () => Navigator.pop(context, stored),
              child: const Text('Usar el de este teléfono'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ctrl.text),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes y datos')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Color de acento', style: theme.textTheme.titleLarge),
                  Text('El color de marca y de entrenamiento. Las demás métricas mantienen el suyo.',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 14),
                  AccentPicker(
                    selected: Gz.accentChoice,
                    onChanged: (c) => AccentPrefs(Services.of(context).secrets).set(context, c),
                  ),
                ],
              ),
            ),
          ),
          const IntegrationsCard(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Perfil', style: theme.textTheme.titleLarge),
                  Text('Se guarda cifrado en este teléfono.', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 12),
                  SegmentedButton<Sex>(
                    segments: const [
                      ButtonSegment(value: Sex.male, label: Text('Hombre')),
                      ButtonSegment(value: Sex.female, label: Text('Mujer')),
                    ],
                    selected: {_sex},
                    onSelectionChanged: (s) => setState(() => _sex = s.first),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _birthYear,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Nacimiento (año)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _height,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Altura (cm)'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Text('Ritmo de ganancia: ${_gainPct.toStringAsFixed(2)} % del peso por semana'),
                  Slider(
                    value: _gainPct,
                    min: 0.25,
                    max: 0.5,
                    divisions: 5,
                    onChanged: (v) => setState(() => _gainPct = v),
                  ),
                  Text('Dónde entrenas ahora', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  SegmentedButton<TrainingLocation>(
                    showSelectedIcon: false,
                    segments: [
                      for (final l in TrainingLocation.values) ButtonSegment(value: l, label: Text(l.label)),
                    ],
                    selected: {_location},
                    onSelectionChanged: (s) => setState(() {
                      _location = s.first;
                      // Primera vez en el gimnasio: propone el equipo típico.
                      if (_location == TrainingLocation.gym && _gymEquipment.isEmpty) {
                        _gymEquipment = {...AthleteProfile.typicalGymEquipment};
                      }
                    }),
                  ),
                  const SizedBox(height: 12),
                  Text('Equipo en casa', style: theme.textTheme.titleMedium),
                  _EquipmentChips(selected: _equipment, onChanged: () => setState(() {})),
                  const SizedBox(height: 8),
                  Text('Equipo en el gimnasio', style: theme.textTheme.titleMedium),
                  Text(
                    'Mancuernas fijas de 2 en 2 kg y barra con saltos de 2,5 kg. '
                    'Las máquinas llegarán más adelante.',
                    style: theme.textTheme.bodySmall,
                  ),
                  _EquipmentChips(selected: _gymEquipment, onChanged: () => setState(() {})),
                  const SizedBox(height: 12),
                  Row(children: [
                    SizedBox(
                      width: 110,
                      child: TextField(
                        controller: _handle,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Maneral (kg)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _plates,
                        decoration: const InputDecoration(labelText: 'Discos (peso×cantidad)'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _saveProfile, child: const Text('Guardar perfil')),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Respaldo cifrado', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text(
                    'Tus datos solo viven en este teléfono. Exporta seguido y guarda el '
                    'archivo fuera de él (Drive, tu computadora): regla 3-2-1.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _export,
                      icon: const Icon(CupertinoIcons.square_arrow_up),
                      label: const Text('Exportar'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _import,
                      icon: const Icon(CupertinoIcons.square_arrow_down),
                      label: const Text('Importar'),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(CupertinoIcons.lab_flask),
              title: const Text('Laboratorio de visión'),
              subtitle: const Text('Probar la cámara y grabar series para validación'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => VisionLabScreen(library: _services!.library),
              )),
            ),
          ),
        ],
      ),
    );
  }
}

/// Una casilla por tipo de equipo; modifica [selected] en su sitio.
class _EquipmentChips extends StatelessWidget {
  const _EquipmentChips({required this.selected, required this.onChanged});

  final Set<Equipment> selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final e in Equipment.values)
            FilterChip(
              label: Text(e.label),
              selected: selected.contains(e),
              onSelected: (on) {
                on ? selected.add(e) : selected.remove(e);
                onChanged();
              },
            ),
        ],
      );
}
