// Endpoints que la web ya usaba y la app no: estado de invernaderos, edición de
// dispositivos y sensores, y riego automático para todo el invernadero.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';

void main() {
  late List<http.Request> sent;
  late LumatekApi api;

  setUp(() {
    sent = [];
    api = LumatekApi(
      ApiClient(
        client: MockClient((request) async {
          sent.add(request);
          return http.Response(jsonEncode({'message': 'Listo.'}), 200);
        }),
      ),
    );
  });

  void expectRequest(String method, String path, Map<String, dynamic> body) {
    expect(sent.single.method, method);
    expect(sent.single.url.path, endsWith(path));
    expect(jsonDecode(sent.single.body), body);
  }

  test('activar y desactivar un invernadero', () async {
    expect(await api.setGreenhouseStatus(4, false), 'Listo.');
    expectRequest('PATCH', '/greenhouses/4/status', {'status': 'inactive'});
  });

  test('editar un dispositivo', () async {
    final data = {'name': 'ESP32 norte', 'device_code': 'D-1', 'device_type': 'ESP32', 'connection_type': 'wifi'};

    expect(await api.updateDevice(7, data), 'Listo.');
    expectRequest('PUT', '/devices/7', data);
  });

  test('editar un sensor', () async {
    final data = {'name': 'Suelo 1', 'sensor_code': 'S-1', 'sensor_type': 'soil_humidity'};

    expect(await api.updateSensor(9, data), 'Listo.');
    expectRequest('PUT', '/sensors/9', data);
  });

  test('riego automático para todas las zonas del invernadero', () async {
    final data = {'automatic_enabled': true, 'duration_minutes': 10, 'water_liters': 8, 'cooldown_minutes': 60};

    expect(await api.saveGreenhouseIrrigationSetting(4, data), 'Listo.');
    expectRequest('PUT', '/greenhouses/4/irrigation-setting', data);
  });
}
