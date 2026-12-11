/// Health Connect: sueño, pulso en reposo y peso del Galaxy Fit y la báscula
/// (ADR 0008). Solo lectura. Los datos no salen del teléfono (CLAUDE.md).
library;

import 'package:flutter/services.dart';
import 'package:health/health.dart';

/// Lo que se leyó de Health Connect.
class HealthSnapshot {
  const HealthSnapshot({this.sleepHours, this.restingHr, this.weights = const []});

  /// Horas dormidas la última noche (sesiones que terminan hoy).
  final double? sleepHours;
  final double? restingHr;

  /// Pesajes de la báscula (fecha, kg).
  final List<(DateTime, double)> weights;
}

/// Interfaz para poder probar sin Health Connect (la "D" de SOLID).
abstract interface class HealthSource {
  Future<bool> isAvailable();

  /// Pide permiso de lectura. true si concedió al menos uno.
  Future<bool> connect();

  /// Revoca los permisos (CLAUDE.md: al desconectar, revocar).
  Future<void> disconnect();
  Future<HealthSnapshot> read(DateTime now);
}

class HealthConnectSource implements HealthSource {
  final _health = Health();
  bool _configured = false;

  static const _types = [HealthDataType.SLEEP_SESSION, HealthDataType.RESTING_HEART_RATE, HealthDataType.WEIGHT];
  static const _read = [HealthDataAccess.READ, HealthDataAccess.READ, HealthDataAccess.READ];

  Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<bool> isAvailable() async {
    try {
      await _configure();
      return await _health.isHealthConnectAvailable();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> connect() async {
    await _configure();
    return _health.requestAuthorization(_types, permissions: _read);
  }

  @override
  Future<void> disconnect() async {
    await _configure();
    await _health.revokePermissions();
  }

  @override
  Future<HealthSnapshot> read(DateTime now) async {
    await _configure();
    // Sueño: sesiones que terminan entre las 18:00 de ayer y ahora.
    final evening = DateTime(now.year, now.month, now.day - 1, 18);
    final sleep = await _safeRead([HealthDataType.SLEEP_SESSION], evening, now);
    final minutes = sleep.fold<double>(0, (a, p) => a + p.dateTo.difference(p.dateFrom).inMinutes);
    final hr = await _safeRead([HealthDataType.RESTING_HEART_RATE], now.subtract(const Duration(days: 2)), now);
    final weights = await _safeRead([HealthDataType.WEIGHT], now.subtract(const Duration(days: 30)), now);
    double? number(HealthDataPoint p) => switch (p.value) {
          NumericHealthValue(:final numericValue) => numericValue.toDouble(),
          _ => null,
        };
    final lastHr = hr.isEmpty ? null : number(hr.reduce((a, b) => a.dateTo.isAfter(b.dateTo) ? a : b));
    return HealthSnapshot(
      sleepHours: minutes > 0 ? minutes / 60 : null,
      restingHr: lastHr,
      weights: [
        for (final p in weights)
          if (number(p) case final kg?) (p.dateFrom.toLocal(), kg),
      ],
    );
  }

  /// Un tipo sin permiso o sin datos no debe tumbar los demás.
  Future<List<HealthDataPoint>> _safeRead(List<HealthDataType> types, DateTime from, DateTime to) async {
    try {
      return await _health.getHealthDataFromTypes(types: types, startTime: from, endTime: to);
    } catch (_) {
      return const [];
    }
  }
}

/// Importa a la base los pesajes de Health Connect que aún no estén (mismo
/// minuto = mismo pesaje). Devuelve cuántos entraron. Pura sobre listas.
List<(DateTime, double)> newWeighIns(List<(DateTime, double)> fromHealth, Iterable<DateTime> existing) {
  final known = {for (final d in existing) d.toUtc().millisecondsSinceEpoch ~/ 60000};
  return [
    for (final w in fromHealth)
      if (!known.contains(w.$1.toUtc().millisecondsSinceEpoch ~/ 60000) && w.$2 > 25 && w.$2 < 300) w,
  ];
}
