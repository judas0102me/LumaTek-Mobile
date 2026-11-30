import 'dart:convert';

import '../core/api_client.dart';
import '../core/json.dart';
import '../models/models.dart';
import 'luma_chat_controller.dart';

/// Lo que necesita "Mi suscripción" de la API (permite usar una API falsa en pruebas).
abstract interface class SubscriptionApi {
  Future<SubscriptionInfo> subscription();

  /// Devuelve el id de la cotización. La misma [requestKey] recupera la misma cotización.
  Future<int> requestProQuote(String billingPeriod, String requestKey);
}

/// Todos los endpoints de la API de LumaTek que usa la app.
class LumatekApi implements LumaChatApi, SubscriptionApi {
  LumatekApi(this.client);

  final ApiClient client;

  /*
  |--------------------------------------------------------------------------
  | Dashboard
  |--------------------------------------------------------------------------
  */

  Future<DashboardData> dashboard() async =>
      DashboardData.fromJson(await client.get('/dashboard'));

  /*
  |--------------------------------------------------------------------------
  | Invernaderos
  |--------------------------------------------------------------------------
  */

  Future<List<Greenhouse>> greenhouses() async {
    final json = await client.get('/greenhouses');
    return asList(json['data']).map(Greenhouse.fromJson).toList();
  }

  Future<Greenhouse> greenhouse(int id) async {
    final json = await client.get('/greenhouses/$id');
    return Greenhouse.fromJson(asMap(json['data']));
  }

  Future<String> saveGreenhouse(Json data, {int? id}) async {
    final json = id == null
        ? await client.post('/greenhouses', data)
        : await client.put('/greenhouses/$id', data);
    return asString(json['message']) ?? 'Invernadero guardado.';
  }

  /// Lecturas de humedad del suelo de las últimas 24 horas.
  Future<SoilHistory> soilHistory(int greenhouseId) async =>
      SoilHistory.fromJson(await client.get('/greenhouses/$greenhouseId/soil-moisture/history'));

  Future<String> setGreenhouseStatus(int greenhouseId, bool active) async {
    final json = await client.patch(
      '/greenhouses/$greenhouseId/status',
      {'status': active ? 'active' : 'inactive'},
    );
    return asString(json['message']) ?? 'Estado actualizado.';
  }

  /*
  |--------------------------------------------------------------------------
  | Zonas
  |--------------------------------------------------------------------------
  */

  Future<List<Zone>> zones(int greenhouseId) async {
    final json = await client.get('/greenhouses/$greenhouseId/zones');
    return asList(json['data']).map(Zone.fromJson).toList();
  }

  Future<String> saveZone(Json data, {int? greenhouseId, int? zoneId}) async {
    final json = zoneId == null
        ? await client.post('/greenhouses/$greenhouseId/zones', data)
        : await client.put('/zones/$zoneId', data);
    return asString(json['message']) ?? 'Zona guardada.';
  }

  Future<String> setZoneStatus(int zoneId, bool active) async {
    final json = await client.patch(
      '/zones/$zoneId/status',
      {'status': active ? 'active' : 'inactive'},
    );
    return asString(json['message']) ?? 'Estado actualizado.';
  }

  /*
  |--------------------------------------------------------------------------
  | Dispositivos y sensores
  |--------------------------------------------------------------------------
  */

  Future<List<Device>> devices(int zoneId) async {
    final json = await client.get('/zones/$zoneId/devices');
    return asList(json['data']).map(Device.fromJson).toList();
  }

  Future<String> createDevice(int zoneId, Json data) async {
    final json = await client.post('/zones/$zoneId/devices', data);
    return asString(json['message']) ?? 'Dispositivo registrado.';
  }

  Future<String> updateDevice(int deviceId, Json data) async {
    final json = await client.put('/devices/$deviceId', data);
    return asString(json['message']) ?? 'Dispositivo actualizado.';
  }

  Future<String> setDeviceStatus(int deviceId, bool active) async {
    final json = await client.patch(
      '/devices/$deviceId/status',
      {'status': active ? 'active' : 'inactive'},
    );
    return asString(json['message']) ?? 'Estado actualizado.';
  }

  /// Aprueba el desafío que muestra el ESP32 en la red local (igual que "Vincular / renovar" en la web).
  Future<String> approvePairing(int deviceId, {required String pairingId, required String operatorProof}) async {
    final json = await client.post('/devices/$deviceId/pairing', {
      'pairing_id': pairingId,
      'operator_proof': operatorProof,
    });
    return asString(json['message']) ?? 'Autorizado.';
  }

  /// Revoca la credencial del ESP32 y cancela vinculaciones pendientes.
  Future<String> revokePairing(int deviceId) async {
    final json = await client.delete('/devices/$deviceId/pairing');
    return asString(json['message']) ?? 'Vinculación revocada.';
  }

  Future<List<Sensor>> sensors(int deviceId) async {
    final json = await client.get('/devices/$deviceId/sensors');
    return asList(json['data']).map(Sensor.fromJson).toList();
  }

  Future<String> createSensor(int deviceId, Json data) async {
    final json = await client.post('/devices/$deviceId/sensors', data);
    return asString(json['message']) ?? 'Sensor registrado.';
  }

  Future<String> updateSensor(int sensorId, Json data) async {
    final json = await client.put('/sensors/$sensorId', data);
    return asString(json['message']) ?? 'Sensor actualizado.';
  }

  Future<String> setSensorStatus(int sensorId, bool active) async {
    final json = await client.patch(
      '/sensors/$sensorId/status',
      {'status': active ? 'active' : 'inactive'},
    );
    return asString(json['message']) ?? 'Estado actualizado.';
  }

  /*
  |--------------------------------------------------------------------------
  | Alertas
  |--------------------------------------------------------------------------
  */

  Future<AlertsResult> alerts({String? status, String? severity, int? greenhouseId}) async {
    final json = await client.get('/alerts', query: {
      'status': status,
      'severity': severity,
      'greenhouse_id': greenhouseId,
    });
    return AlertsResult.fromJson(json);
  }

  Future<String> acknowledgeAlert(int id) async {
    final json = await client.patch('/alerts/$id/acknowledge');
    return asString(json['message']) ?? 'Alerta atendida.';
  }

  Future<String> resolveAlert(int id) async {
    final json = await client.patch('/alerts/$id/resolve');
    return asString(json['message']) ?? 'Alerta resuelta.';
  }

  /*
  |--------------------------------------------------------------------------
  | Riego
  |--------------------------------------------------------------------------
  */

  Future<List<IrrigationEvent>> irrigationEvents({String? status}) async {
    final json = await client.get('/irrigation-events', query: {'status': status});
    return asList(json['data']).map(IrrigationEvent.fromJson).toList();
  }

  Future<String> startZoneIrrigation(int zoneId, {double? waterLiters, String? notes}) async {
    final json = await client.post('/zones/$zoneId/irrigation/start', {
      'water_liters': waterLiters,
      'notes': notes,
    });
    return asString(json['message']) ?? 'Riego iniciado.';
  }

  Future<String> startGreenhouseIrrigation(
    int greenhouseId, {
    double? waterLiters,
    String? notes,
  }) async {
    final json = await client.post('/greenhouses/$greenhouseId/irrigation/start', {
      'water_liters': waterLiters,
      'notes': notes,
    });
    return asString(json['message']) ?? 'Riego iniciado.';
  }

  Future<String> completeIrrigation(int eventId, {double? waterLiters, String? notes}) async {
    final json = await client.patch('/irrigation-events/$eventId/complete', {
      'water_liters': waterLiters,
      'notes': notes,
    });
    return asString(json['message']) ?? 'Riego finalizado.';
  }

  Future<String> cancelIrrigation(int eventId, {String? notes}) async {
    final json = await client.patch('/irrigation-events/$eventId/cancel', {'notes': notes});
    return asString(json['message']) ?? 'Riego cancelado.';
  }

  Future<IrrigationSetting> irrigationSetting(int zoneId) async =>
      IrrigationSetting.fromJson(await client.get('/zones/$zoneId/irrigation-setting'));

  Future<String> saveIrrigationSetting(int zoneId, Json data) async {
    final json = await client.put('/zones/$zoneId/irrigation-setting', data);
    return asString(json['message']) ?? 'Configuración guardada.';
  }

  /// Aplica la misma configuración a todas las zonas activas del invernadero.
  Future<String> saveGreenhouseIrrigationSetting(int greenhouseId, Json data) async {
    final json = await client.put('/greenhouses/$greenhouseId/irrigation-setting', data);
    return asString(json['message']) ?? 'Configuración guardada.';
  }

  /*
  |--------------------------------------------------------------------------
  | Historial y reportes
  |--------------------------------------------------------------------------
  */

  Future<HistoryResult> history({
    required String metric,
    int? greenhouseId,
    int? zoneId,
    String? startDate,
    String? endDate,
  }) async {
    final json = await client.get('/history', query: {
      'metric': metric,
      'greenhouse_id': greenhouseId,
      'zone_id': zoneId,
      'start_date': startDate,
      'end_date': endDate,
    });
    return HistoryResult.fromJson(json);
  }

  Future<IrrigationHistory> irrigationHistory({
    int? greenhouseId,
    String? mode,
    String? status,
    String? startDate,
    String? endDate,
  }) async {
    final json = await client.get('/history/irrigations', query: {
      'greenhouse_id': greenhouseId,
      'mode': mode,
      'status': status,
      'start_date': startDate,
      'end_date': endDate,
    });
    return IrrigationHistory.fromJson(json);
  }

  Future<Report> report({
    required int greenhouseId,
    String? startDate,
    String? endDate,
  }) async {
    final json = await client.get('/reports', query: {
      'greenhouse_id': greenhouseId,
      'start_date': startDate,
      'end_date': endDate,
    });
    return Report.fromJson(json);
  }

  Future<List<int>> reportPdf({
    required int greenhouseId,
    String? startDate,
    String? endDate,
  }) =>
      client.download('/reports/pdf', query: {
        'greenhouse_id': greenhouseId,
        'start_date': startDate,
        'end_date': endDate,
      });

  /*
  |--------------------------------------------------------------------------
  | Usuarios y empresa (solo administradores)
  |--------------------------------------------------------------------------
  */

  Future<List<CompanyUser>> users() async {
    final json = await client.get('/users');
    return asList(json['data']).map(CompanyUser.fromJson).toList();
  }

  Future<String> saveUser(Json data, {int? id}) async {
    final json = id == null
        ? await client.post('/users', data)
        : await client.put('/users/$id', data);
    return asString(json['message']) ?? 'Usuario guardado.';
  }

  Future<String> setUserStatus(int id, bool active) async {
    final json = await client.patch(
      '/users/$id/status',
      {'status': active ? 'active' : 'inactive'},
    );
    return asString(json['message']) ?? 'Estado actualizado.';
  }

  Future<Company> company() async => Company.fromJson(await client.get('/company/settings'));

  Future<String> saveCompany(Json data) async {
    final json = await client.put('/company/settings', data);
    return asString(json['message']) ?? 'Datos guardados.';
  }

  /*
  |--------------------------------------------------------------------------
  | Luma (asistente)
  |--------------------------------------------------------------------------
  */

  /// Claude puede tardar más que el resto de la API.
  static const _chatTimeout = Duration(seconds: 60);

  @override
  Future<ChatReply> chat(List<ChatTurn> messages, {ChatImage? image}) async {
    final json = await client.postMultipart(
      '/chat',
      fields: {'messages': jsonEncode(messages.map((m) => m.toJson()).toList())},
      file: image == null
          ? null
          : MultipartUpload(field: 'image', bytes: image.bytes, filename: image.filename),
      timeout: _chatTimeout,
    );

    return ChatReply.fromJson(json);
  }

  /*
  |--------------------------------------------------------------------------
  | Mi suscripción (solo el propietario de la empresa)
  |--------------------------------------------------------------------------
  */

  @override
  Future<SubscriptionInfo> subscription() async =>
      SubscriptionInfo.fromJson(await client.get('/company/subscription'));

  @override
  Future<int> requestProQuote(String billingPeriod, String requestKey) async {
    final json = await client.post('/company/pro/quotes', {
      'billing_period': billingPeriod,
      'request_key': requestKey,
    });

    return asInt(asMap(json['quote'])['id']) ?? 0;
  }
}
