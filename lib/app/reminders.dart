import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/connection.dart';

/// Aviso "hoy toca entrenar" a una hora fija, solo en tus días de plan
/// (ADR 0008). Hora aproximada (sin alarmas exactas): no hace falta más.
class Reminders {
  Reminders(this._secrets);

  final SecretStore _secrets;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _enabledKey = 'gainzware.reminder_enabled.v1';
  static const _hourKey = 'gainzware.reminder_hour.v1';

  /// Hora por defecto: 18:00, después de clase o trabajo (ajustable).
  static const defaultHour = 18;

  Future<bool> enabled() async => (await _read(_enabledKey)) == 'yes';
  Future<int> hour() async => int.tryParse(await _read(_hourKey) ?? '') ?? defaultHour;

  Future<String?> _read(String key) async {
    try {
      return await _secrets.read(key);
    } catch (_) {
      return null;
    }
  }

  Future<bool> _init() async {
    if (_ready) return true;
    try {
      tz.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      _ready = true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
    return true;
  }

  /// Activa o desactiva el aviso y lo reprograma para [weekdays] (1 = lunes).
  Future<bool> configure({required bool on, required int atHour, required Set<int> weekdays}) async {
    await _secrets.write(_enabledKey, on ? 'yes' : 'no');
    await _secrets.write(_hourKey, '$atHour');
    if (on && await _init()) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      if (granted == false) return false;
    }
    await sync(weekdays);
    return true;
  }

  /// Vuelve a programar los avisos (al arrancar o al cambiar el plan).
  Future<void> sync(Set<int> weekdays) async {
    if (!await _init()) return;
    for (var d = 1; d <= 7; d++) {
      await _plugin.cancel(id: 100 + d);
    }
    if (!await enabled()) return;
    final h = await hour();
    for (final d in weekdays) {
      await _plugin.zonedSchedule(
        id: 100 + d,
        title: 'Hoy toca entrenar',
        body: 'Abre Gainzware para ver tu rutina y cómo llegas hoy.',
        scheduledDate: nextWeekdayAt(tz.TZDateTime.now(tz.local), d, h),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'training_day',
            'Días de entrenamiento',
            channelDescription: 'Un aviso los días que te toca entrenar.',
            importance: Importance.defaultImportance,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }
}

/// Próximo [weekday] (1 = lunes) a las [hour]:00 desde [now], en su zona.
tz.TZDateTime nextWeekdayAt(tz.TZDateTime now, int weekday, int hour) {
  var t = tz.TZDateTime(now.location, now.year, now.month, now.day, hour);
  while (t.weekday != weekday || !t.isAfter(now)) {
    t = tz.TZDateTime(now.location, t.year, t.month, t.day + 1, hour);
  }
  return t;
}
