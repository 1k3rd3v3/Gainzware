/// Formatos de texto compartidos por las pantallas.
library;

String kg(double value) =>
    '${value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1)} kg';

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
