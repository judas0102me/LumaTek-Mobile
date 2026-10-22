import 'package:intl/intl.dart';

final _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'es');
final _date = DateFormat('dd/MM/yyyy', 'es');
final _apiDate = DateFormat('yyyy-MM-dd');

String formatDateTime(DateTime? value) =>
    value == null ? '—' : _dateTime.format(value);

String formatDate(DateTime? value) => value == null ? '—' : _date.format(value);

/// Formato que espera Laravel en los filtros: 2026-10-15.
String apiDate(DateTime value) => _apiDate.format(value);

String formatNumber(double? value, {int decimals = 1}) {
  if (value == null) return '—';
  return value.toStringAsFixed(decimals);
}

String formatValue(double? value, String? unit) {
  if (value == null) return '—';
  return '${formatNumber(value)}${unit ?? ''}';
}

/// "hace 5 min", "hace 2 h", etc.
String timeAgo(DateTime? value) {
  if (value == null) return 'Sin datos';
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) return 'Justo ahora';
  if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
  return 'Hace ${diff.inDays} d';
}

String metricLabel(String type) => switch (type) {
      'temperature' => 'Temperatura',
      'soil_humidity' => 'Humedad del suelo',
      'ambient_humidity' => 'Humedad ambiental',
      _ => type,
    };

String metricUnit(String type) => type == 'temperature' ? '°C' : '%';
