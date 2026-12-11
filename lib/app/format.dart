/// Formatos de texto compartidos por las pantallas.
library;

/// "7,5 kg" (coma decimal, como el resto de la app).
String kg(double value) => '${decimal(value)} kg';

const _months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

String hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Lunes 00:00 de la semana de [d]. Aritmética de calendario (no Duration)
/// para no caer en el domingo 23:00 cuando cambia el horario de verano.
DateTime startOfWeek(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

/// Iniciales de los días de la semana, 1 = lunes.
const weekdayLetters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
const weekdayNames = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

const _monthNames = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

/// "Jueves 10 de diciembre".
String longDate(DateTime d) {
  final day = weekdayNames[d.weekday - 1];
  return '${day[0].toUpperCase()}${day.substring(1)} ${d.day} de ${_monthNames[d.month - 1]}';
}

/// Número con coma decimal (estilo español): 61.2 → "61,2".
String decimal(double v, {int digits = 1}) {
  final fixed = v.toStringAsFixed(digits);
  final trimmed = fixed.contains('.') ? fixed.replaceFirst(RegExp(r'\.?0+$'), '') : fixed;
  return trimmed.replaceAll('.', ',');
}

/// Miles con punto: 2140 → "2.140".
String thousands(num v) {
  final s = v.round().abs().toString();
  final out = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
    out.write(s[i]);
  }
  return out.toString();
}

/// "1:05" (minutos:segundos) o "1:02:05" si pasa de una hora.
String clock(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
}
