// Verifica que los modelos lean correctamente respuestas reales de la API.
// Los archivos de test/fixtures se capturaron de Laravel con datos de prueba.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/models/models.dart';

Json fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

void main() {
  test('dashboard', () {
    final d = DashboardData.fromJson(fixture('dashboard'));
    expect(d.summary.greenhouses, 1);
    expect(d.summary.sensors, 6);
    expect(d.greenhouses.first.metrics['temperature']!.value, 33.8);
    expect(d.greenhouses.first.metrics['temperature']!.status, 'high');
    expect(d.recentAlerts, isNotEmpty);
    expect(d.recentAlerts.first.greenhouseName, 'Invernadero Norte');
    // Las etiquetas vienen de Laravel, la app no las calcula.
    expect(d.recentAlerts.first.typeLabel, 'Humedad ambiental alta');
    expect(d.recentAlerts.first.statusLabel, 'Activa');
  });

  test('invernaderos: decimales como texto y umbrales', () {
    final g = asList(fixture('greenhouses')['data']).map(Greenhouse.fromJson).first;
    expect(g.area, 500.0);
    expect(g.nominalFlow, 12.0);
    expect(g.plantingDate, DateTime(2026, 8, 1));
    expect(g.threshold('temperature')!.maxValue, 30.0);
    expect(g.threshold('soil_humidity')!.minValue, 40.0);
  });

  test('zonas, dispositivos y sensores', () {
    final zones = asList(fixture('zones')['data']).map(Zone.fromJson).toList();
    expect(zones.map((z) => z.name), ['Zona A', 'Zona B']);
    expect(zones.first.devicesCount, 1);

    final device = asList(fixture('devices')['data']).map(Device.fromJson).first;
    expect(device.deviceCode, 'ESP32-A1');
    expect(device.sensorsCount, 3);
    expect(device.lastConnectionAt, isNotNull);

    final sensors = asList(fixture('sensors')['data']).map(Sensor.fromJson).toList();
    final temp = sensors.firstWhere((s) => s.sensorType == 'temperature');
    expect(temp.latestValue, 33.8);
    expect(temp.unit, '°C');
  });

  test('alertas', () {
    final r = AlertsResult.fromJson(fixture('alerts'));
    expect(r.alerts, isNotEmpty);
    expect(r.summary['total'], r.alerts.length);
    final a = r.alerts.first;
    expect(a.typeLabel, isNotEmpty);
    expect(a.severityLabel, 'Advertencia');
    expect(a.zoneName, isNotNull);
  });

  test('riego', () {
    final events = asList(fixture('irrigation_events')['data']).map(IrrigationEvent.fromJson).toList();
    expect(events.first.statusLabel, isNotEmpty);
    expect(events.first.zoneName, 'Zona B');

    final s = IrrigationSetting.fromJson(fixture('irrigation_setting'));
    expect(s.durationMinutes, 10);
    expect(s.cooldownMinutes, 60);
    expect(s.soilMin, 40);
  });

  test('historial', () {
    final h = HistoryResult.fromJson(fixture('history'));
    expect(h.label, 'Temperatura');
    expect(h.unit, '°C');
    expect(h.total, h.readings.length);
    expect(h.maximum, 33.8);

    final i = IrrigationHistory.fromJson(fixture('irrigation_history'));
    expect(i.summary.containsKey('total'), isTrue);
  });

  test('reporte', () {
    final r = Report.fromJson(fixture('report'));
    expect(r.greenhouseName, 'Invernadero Norte');
    expect(r.metrics.map((m) => m.label), contains('Humedad del suelo'));
    expect(r.alertsSummary['total'], greaterThan(0));
    expect(r.recentIrrigations, isNotEmpty);
  });

  test('usuarios y empresa', () {
    final u = asList(fixture('users')['data']).map(CompanyUser.fromJson).first;
    expect(u.role, 'company_admin');
    expect(u.roleLabel, 'Administrador');
    expect(u.isCurrentUser, isTrue);

    final c = Company.fromJson(fixture('company'));
    expect(c.email, 'demo@lumatek.test');
  });

  test('helpers de JSON', () {
    expect(asDouble('500.00'), 500.0);
    expect(asDouble(12), 12.0);
    expect(asDouble(null), isNull);
    expect(asInt('3'), 3);
    expect(asBool(1), isTrue);
    expect(asDate('2026-10-15T09:01:35.000000Z')!.isUtc, isFalse);
  });
}
