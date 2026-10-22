/// Helpers para leer el JSON de Laravel.
///
/// Laravel envía los decimales como texto ("500.00") en algunos endpoints
/// y como número en otros, así que todo pasa por estas funciones.
library;

typedef Json = Map<String, dynamic>;

double? asDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int? asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

String? asString(dynamic value) => value?.toString();

bool asBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return value?.toString() == 'true' || value?.toString() == '1';
}

/// Acepta "2026-10-15 03:01:35" (hora local del servidor)
/// y "2026-10-15T09:01:35.000000Z" (UTC).
DateTime? asDate(dynamic value) {
  if (value == null) return null;
  final parsed = DateTime.tryParse(value.toString());
  return parsed?.toLocal();
}

Json asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Json> asList(dynamic value) =>
    value is List ? value.map(asMap).toList() : <Json>[];
