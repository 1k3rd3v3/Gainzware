/// Grabación de una serie como puntos del cuerpo (nunca imagen ni video)
/// más el conteo real que reporta el usuario. Es la materia prima para
/// medir la precisión con datos reales.
library;

import 'dart:convert';

import 'pose.dart';

const recordingFormatVersion = 1;

class PoseRecording {
  PoseRecording({
    required this.exerciseId,
    required this.recordedAt,
    required this.frames,
    this.trueReps,
    this.notes = '',
  });

  final String exerciseId;
  final DateTime recordedAt;
  final List<PoseFrame> frames;

  /// Repeticiones que el usuario contó él mismo: la "verdad" de referencia.
  final int? trueReps;
  final String notes;

  String toJson() => jsonEncode({
        'format': recordingFormatVersion,
        'exerciseId': exerciseId,
        'recordedAt': recordedAt.toUtc().toIso8601String(),
        'trueReps': trueReps,
        'notes': notes,
        'frames': [
          for (final f in frames)
            {
              't': f.timestamp.inMicroseconds,
              'p': {
                for (final MapEntry(key: (side, point), value: k) in f.points.entries)
                  '${side.name}.${point.name}': [
                    _round(k.x),
                    _round(k.y),
                    _round(k.likelihood, 3),
                  ],
              },
            },
        ],
      });

  factory PoseRecording.fromJson(String text) {
    final data = jsonDecode(text) as Map<String, dynamic>;
    if (data['format'] != recordingFormatVersion) {
      throw FormatException('Formato de grabación no soportado: ${data['format']}');
    }
    return PoseRecording(
      exerciseId: data['exerciseId'] as String,
      recordedAt: DateTime.parse(data['recordedAt'] as String),
      trueReps: data['trueReps'] as int?,
      notes: data['notes'] as String? ?? '',
      frames: [
        for (final f in (data['frames'] as List).cast<Map<String, dynamic>>())
          PoseFrame(Duration(microseconds: f['t'] as int), {
            for (final MapEntry(:key, :value) in (f['p'] as Map<String, dynamic>).entries)
              _key(key): Keypoint(
                (value[0] as num).toDouble(),
                (value[1] as num).toDouble(),
                (value[2] as num).toDouble(),
              ),
          }),
      ],
    );
  }

  static (Side, BodyPoint) _key(String text) {
    final [side, point] = text.split('.');
    return (Side.values.byName(side), BodyPoint.values.byName(point));
  }

  static double _round(double v, [int decimals = 1]) {
    final f = decimals == 1 ? 10 : 1000;
    return (v * f).roundToDouble() / f;
  }
}
