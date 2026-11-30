import '../core/json.dart';

/*
|--------------------------------------------------------------------------
| Usuario de la sesión
|--------------------------------------------------------------------------
*/

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.companyId,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final int? companyId;
  final String? role;

  bool get isAdmin => role == 'company_admin' || role == 'superadmin';

  factory AppUser.fromJson(Json json) => AppUser(
        id: asInt(json['id']) ?? 0,
        name: asString(json['name']) ?? '',
        email: asString(json['email']) ?? '',
        companyId: asInt(json['company_id']),
        role: asString(json['role']),
      );

  Json toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'company_id': companyId,
        'role': role,
      };
}

/*
|--------------------------------------------------------------------------
| Dashboard
|--------------------------------------------------------------------------
*/

class DashboardData {
  DashboardData({
    required this.summary,
    required this.greenhouses,
    required this.recentAlerts,
  });

  final DashboardSummary summary;
  final List<DashboardGreenhouse> greenhouses;
  final List<AlertItem> recentAlerts;

  factory DashboardData.fromJson(Json json) {
    final data = asMap(json['data']);
    return DashboardData(
      summary: DashboardSummary.fromJson(asMap(data['summary'])),
      greenhouses: asList(data['greenhouses']).map(DashboardGreenhouse.fromJson).toList(),
      recentAlerts: asList(data['recent_alerts']).map(AlertItem.fromJson).toList(),
    );
  }
}

class DashboardSummary {
  DashboardSummary({
    required this.greenhouses,
    required this.zones,
    required this.devices,
    required this.sensors,
    required this.activeAlerts,
  });

  final int greenhouses;
  final int zones;
  final int devices;
  final int sensors;
  final int activeAlerts;

  factory DashboardSummary.fromJson(Json json) => DashboardSummary(
        greenhouses: asInt(json['greenhouses']) ?? 0,
        zones: asInt(json['zones']) ?? 0,
        devices: asInt(json['devices']) ?? 0,
        sensors: asInt(json['sensors']) ?? 0,
        activeAlerts: asInt(json['active_alerts']) ?? 0,
      );
}

class DashboardGreenhouse {
  DashboardGreenhouse({
    required this.id,
    required this.name,
    required this.cropType,
    required this.location,
    required this.zonesCount,
    required this.sensorsCount,
    required this.activeAlerts,
    required this.metrics,
  });

  final int id;
  final String name;
  final String? cropType;
  final String? location;
  final int zonesCount;
  final int sensorsCount;
  final int activeAlerts;

  /// Claves: temperature, soil_humidity, ambient_humidity.
  final Map<String, Metric> metrics;

  factory DashboardGreenhouse.fromJson(Json json) => DashboardGreenhouse(
        id: asInt(json['id']) ?? 0,
        name: asString(json['name']) ?? '',
        cropType: asString(json['crop_type']),
        location: asString(json['location']),
        zonesCount: asInt(json['zones_count']) ?? 0,
        sensorsCount: asInt(json['sensors_count']) ?? 0,
        activeAlerts: asInt(json['active_alerts']) ?? 0,
        metrics: asMap(json['metrics'])
            .map((key, value) => MapEntry(key, Metric.fromJson(asMap(value)))),
      );
}

class Metric {
  Metric({
    required this.value,
    required this.unit,
    required this.status,
    required this.statusLabel,
    required this.connectionStatus,
    required this.connectionLabel,
    required this.recordedAt,
  });

  final double? value;
  final String unit;

  /// normal, low, high, no_data
  final String status;
  final String statusLabel;

  /// connected, disconnected, no_data
  final String connectionStatus;
  final String connectionLabel;
  final DateTime? recordedAt;

  factory Metric.fromJson(Json json) => Metric(
        value: asDouble(json['value']),
        unit: asString(json['unit']) ?? '',
        status: asString(json['status']) ?? 'no_data',
        statusLabel: asString(json['status_label']) ?? 'Sin datos',
        connectionStatus: asString(json['connection_status']) ?? 'no_data',
        connectionLabel: asString(json['connection_label']) ?? 'Sin datos',
        recordedAt: asDate(json['recorded_at']),
      );
}

/*
|--------------------------------------------------------------------------
| Invernaderos, zonas, dispositivos y sensores
|--------------------------------------------------------------------------
*/

class Greenhouse {
  Greenhouse({
    required this.id,
    required this.name,
    required this.cropType,
    required this.area,
    required this.location,
    required this.plantingDate,
    required this.nominalFlow,
    required this.status,
    this.planRestricted = false,
    required this.thresholds,
  });

  final int id;
  final String name;
  final String cropType;
  final double? area;
  final String location;
  final DateTime? plantingDate;
  final double? nominalFlow;
  final String status;

  /// Bloqueado porque excede los límites del plan de la empresa.
  final bool planRestricted;
  final List<GreenhouseThreshold> thresholds;

  GreenhouseThreshold? threshold(String variable) {
    for (final t in thresholds) {
      if (t.variable == variable) return t;
    }
    return null;
  }

  factory Greenhouse.fromJson(Json json) => Greenhouse(
        id: asInt(json['id']) ?? 0,
        name: asString(json['name']) ?? '',
        cropType: asString(json['crop_type']) ?? '',
        area: asDouble(json['area']),
        location: asString(json['location']) ?? '',
        // planting_date llega en UTC a medianoche; nos quedamos solo con la fecha.
        plantingDate: _dateOnly(json['planting_date']),
        nominalFlow: asDouble(json['nominal_flow']),
        status: asString(json['status']) ?? 'active',
        planRestricted: asBool(json['plan_restricted']),
        thresholds: asList(json['thresholds']).map(GreenhouseThreshold.fromJson).toList(),
      );

  static DateTime? _dateOnly(dynamic value) {
    final text = asString(value);
    if (text == null || text.length < 10) return null;
    return DateTime.tryParse(text.substring(0, 10));
  }
}

class GreenhouseThreshold {
  GreenhouseThreshold({
    required this.variable,
    required this.minValue,
    required this.maxValue,
    required this.unit,
  });

  final String variable;
  final double? minValue;
  final double? maxValue;
  final String unit;

  factory GreenhouseThreshold.fromJson(Json json) => GreenhouseThreshold(
        variable: asString(json['variable']) ?? '',
        minValue: asDouble(json['min_value']),
        maxValue: asDouble(json['max_value']),
        unit: asString(json['unit']) ?? '',
      );
}

class Zone {
  Zone({
    required this.id,
    required this.greenhouseId,
    required this.name,
    required this.description,
    required this.status,
    this.planRestricted = false,
    required this.devicesCount,
  });

  final int id;
  final int greenhouseId;
  final String name;
  final String? description;
  final String status;

  /// Bloqueado porque excede los límites del plan de la empresa.
  final bool planRestricted;
  final int devicesCount;

  bool get isActive => status == 'active';

  factory Zone.fromJson(Json json) => Zone(
        id: asInt(json['id']) ?? 0,
        greenhouseId: asInt(json['greenhouse_id']) ?? 0,
        name: asString(json['name']) ?? '',
        description: asString(json['description']),
        status: asString(json['status']) ?? 'active',
        planRestricted: asBool(json['plan_restricted']),
        devicesCount: asInt(json['devices_count']) ?? 0,
      );
}

class Device {
  Device({
    required this.id,
    required this.name,
    required this.deviceCode,
    required this.deviceType,
    required this.connectionType,
    required this.status,
    required this.lastConnectionAt,
    required this.sensorsCount,
    this.boardModel,
    this.measurementInterval = 60,
    this.pairedAt,
    this.connectionStatus,
    this.connectionLabel,
  });

  final int id;
  final String name;
  final String deviceCode;
  final String deviceType;
  final String connectionType;
  final String status;
  final DateTime? lastConnectionAt;
  final int sensorsCount;

  /// Placa compatible (hoy solo esp32_devkit_v1).
  final String? boardModel;

  /// Cada cuántos segundos mide el ESP32 (10 a 3600).
  final int measurementInterval;
  final DateTime? pairedAt;

  /// Estado de la credencial IoT calculado por el servidor (p. ej. "Pendiente de vinculación").
  final String? connectionStatus;
  final String? connectionLabel;

  bool get isActive => status == 'active';

  factory Device.fromJson(Json json) => Device(
        id: asInt(json['id']) ?? 0,
        name: asString(json['name']) ?? '',
        deviceCode: asString(json['device_code']) ?? '',
        deviceType: asString(json['device_type']) ?? '',
        connectionType: asString(json['connection_type']) ?? '',
        status: asString(json['status']) ?? 'active',
        lastConnectionAt: asDate(json['last_connection_at']),
        sensorsCount: asInt(json['sensors_count']) ?? 0,
        boardModel: asString(json['board_model']),
        measurementInterval: asInt(json['measurement_interval']) ?? 60,
        pairedAt: asDate(json['paired_at']),
        connectionStatus: asString(json['connection_status']),
        connectionLabel: asString(json['connection_label']),
      );
}

class Sensor {
  Sensor({
    required this.id,
    required this.name,
    required this.sensorCode,
    required this.sensorType,
    required this.unit,
    required this.status,
    this.planRestricted = false,
    this.model,
    this.pin,
    this.calibrationDry,
    this.calibrationWet,
    this.positionX,
    this.positionY,
    required this.latestValue,
    required this.latestAt,
  });

  final int id;
  final String name;
  final String sensorCode;

  /// temperature, soil_humidity, ambient_humidity
  final String sensorType;
  final String unit;
  final String status;

  /// Bloqueado porque excede los límites del plan de la empresa.
  final bool planRestricted;

  /// Hardware del sensor: DHT22 (temperatura y humedad ambiental) o analog_soil.
  final String? model;

  /// Pin GPIO del ESP32 al que está conectado.
  final int? pin;

  /// Calibración del sensor de suelo (lecturas ADC 0–4095); sin ella mide en RAW.
  final double? calibrationDry;
  final double? calibrationWet;

  /// Posición en el mapa del invernadero (0–100 %).
  final double? positionX;
  final double? positionY;
  final double? latestValue;
  final DateTime? latestAt;

  bool get isActive => status == 'active';

  factory Sensor.fromJson(Json json) {
    final reading = asMap(json['latest_reading']);
    return Sensor(
      id: asInt(json['id']) ?? 0,
      name: asString(json['name']) ?? '',
      sensorCode: asString(json['sensor_code']) ?? '',
      sensorType: asString(json['sensor_type']) ?? '',
      unit: asString(json['unit']) ?? '',
      status: asString(json['status']) ?? 'active',
      planRestricted: asBool(json['plan_restricted']),
      model: asString(json['model']),
      pin: asInt(json['pin']),
      calibrationDry: asDouble(asMap(json['calibration'])['dry']),
      calibrationWet: asDouble(asMap(json['calibration'])['wet']),
      positionX: asDouble(json['position_x']),
      positionY: asDouble(json['position_y']),
      latestValue: asDouble(reading['value']),
      latestAt: asDate(reading['recorded_at']),
    );
  }
}

/*
|--------------------------------------------------------------------------
| Alertas
|--------------------------------------------------------------------------
*/

class AlertItem {
  AlertItem({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.severity,
    required this.severityLabel,
    required this.message,
    required this.status,
    required this.statusLabel,
    required this.createdAt,
    required this.value,
    required this.unit,
    required this.sensorName,
    required this.zoneName,
    required this.greenhouseName,
  });

  final int id;
  final String type;
  final String typeLabel;

  /// info, warning, critical
  final String severity;
  final String severityLabel;
  final String message;

  /// active, acknowledged, resolved
  final String status;
  final String statusLabel;
  final DateTime? createdAt;
  final double? value;
  final String? unit;
  final String? sensorName;
  final String? zoneName;
  final String? greenhouseName;

  /// Las etiquetas (type_label, severity_label, status_label) las arma Laravel.
  factory AlertItem.fromJson(Json json) {
    final sensor = asMap(json['sensor']);
    return AlertItem(
      id: asInt(json['id']) ?? 0,
      type: asString(json['type']) ?? '',
      typeLabel: asString(json['type_label']) ?? '',
      severity: asString(json['severity']) ?? 'info',
      severityLabel: asString(json['severity_label']) ?? '',
      message: asString(json['message']) ?? '',
      status: asString(json['status']) ?? 'active',
      statusLabel: asString(json['status_label']) ?? '',
      createdAt: asDate(json['created_at']),
      value: asDouble(asMap(json['reading'])['value']),
      unit: asString(sensor['unit']),
      sensorName: asString(sensor['name']),
      zoneName: asString(asMap(json['zone'])['name']),
      greenhouseName: asString(asMap(json['greenhouse'])['name']),
    );
  }

}

class AlertsResult {
  AlertsResult({required this.summary, required this.alerts});

  final Map<String, int> summary;
  final List<AlertItem> alerts;

  factory AlertsResult.fromJson(Json json) => AlertsResult(
        summary: asMap(json['summary']).map((k, v) => MapEntry(k, asInt(v) ?? 0)),
        alerts: asList(json['data']).map(AlertItem.fromJson).toList(),
      );
}

/*
|--------------------------------------------------------------------------
| Riego
|--------------------------------------------------------------------------
*/

class IrrigationEvent {
  IrrigationEvent({
    required this.id,
    required this.mode,
    required this.modeLabel,
    required this.status,
    required this.statusLabel,
    required this.durationMinutes,
    required this.waterLiters,
    required this.soilHumidityBefore,
    required this.soilHumidityAfter,
    required this.startedAt,
    required this.endedAt,
    required this.notes,
    required this.zoneName,
    required this.greenhouseName,
    required this.userName,
  });

  final int id;
  final String mode;
  final String modeLabel;

  /// started, completed, cancelled, failed
  final String status;
  final String statusLabel;
  final int? durationMinutes;
  final double? waterLiters;
  final double? soilHumidityBefore;
  final double? soilHumidityAfter;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final String? notes;
  final String? zoneName;
  final String? greenhouseName;
  final String? userName;

  bool get isRunning => status == 'started';

  factory IrrigationEvent.fromJson(Json json) => IrrigationEvent(
        id: asInt(json['id']) ?? 0,
        mode: asString(json['mode']) ?? '',
        modeLabel: asString(json['mode_label']) ?? '',
        status: asString(json['status']) ?? '',
        statusLabel: asString(json['status_label']) ?? '',
        durationMinutes: asInt(json['duration_minutes']),
        waterLiters: asDouble(json['water_liters']),
        soilHumidityBefore: asDouble(json['soil_humidity_before']),
        soilHumidityAfter: asDouble(json['soil_humidity_after']),
        startedAt: asDate(json['started_at']),
        endedAt: asDate(json['ended_at']),
        notes: asString(json['notes']),
        zoneName: asString(asMap(json['zone'])['name']),
        greenhouseName: asString(asMap(json['greenhouse'])['name']),
        userName: asString(asMap(json['user'])['name']),
      );
}

class IrrigationSetting {
  IrrigationSetting({
    required this.automaticEnabled,
    required this.durationMinutes,
    required this.waterLiters,
    required this.cooldownMinutes,
    required this.soilMin,
    required this.soilMax,
  });

  final bool automaticEnabled;
  final int durationMinutes;
  final double? waterLiters;
  final int cooldownMinutes;
  final double? soilMin;
  final double? soilMax;

  factory IrrigationSetting.fromJson(Json json) {
    final data = asMap(json['data']);
    final threshold = asMap(data['soil_humidity_threshold']);
    return IrrigationSetting(
      automaticEnabled: asBool(data['automatic_enabled']),
      durationMinutes: asInt(data['duration_minutes']) ?? 10,
      waterLiters: asDouble(data['water_liters']),
      cooldownMinutes: asInt(data['cooldown_minutes']) ?? 60,
      soilMin: asDouble(threshold['min_value']),
      soilMax: asDouble(threshold['max_value']),
    );
  }
}

/*
|--------------------------------------------------------------------------
| Historial
|--------------------------------------------------------------------------
*/

class HistoryReading {
  HistoryReading({
    required this.value,
    required this.recordedAt,
    required this.sensorName,
    required this.zoneName,
  });

  final double value;
  final DateTime? recordedAt;
  final String? sensorName;
  final String? zoneName;

  factory HistoryReading.fromJson(Json json) => HistoryReading(
        value: asDouble(json['value']) ?? 0,
        recordedAt: asDate(json['recorded_at']),
        sensorName: asString(asMap(json['sensor'])['name']),
        zoneName: asString(asMap(json['zone'])['name']),
      );
}

class HistoryResult {
  HistoryResult({
    required this.label,
    required this.unit,
    required this.total,
    required this.minimum,
    required this.maximum,
    required this.average,
    required this.readings,
  });

  final String label;
  final String unit;
  final int total;
  final double? minimum;
  final double? maximum;
  final double? average;
  final List<HistoryReading> readings;

  factory HistoryResult.fromJson(Json json) {
    final metric = asMap(json['metric']);
    final summary = asMap(json['summary']);
    return HistoryResult(
      label: asString(metric['label']) ?? '',
      unit: asString(metric['unit']) ?? '',
      total: asInt(summary['total_readings']) ?? 0,
      minimum: asDouble(summary['minimum']),
      maximum: asDouble(summary['maximum']),
      average: asDouble(summary['average']),
      readings: asList(json['data']).map(HistoryReading.fromJson).toList(),
    );
  }
}

class IrrigationHistory {
  IrrigationHistory({required this.summary, required this.events});

  final Map<String, double> summary;
  final List<IrrigationEvent> events;

  factory IrrigationHistory.fromJson(Json json) => IrrigationHistory(
        summary: asMap(json['summary']).map((k, v) => MapEntry(k, asDouble(v) ?? 0)),
        events: asList(json['data']).map(IrrigationEvent.fromJson).toList(),
      );
}

/*
|--------------------------------------------------------------------------
| Reportes
|--------------------------------------------------------------------------
*/

class ReportMetric {
  ReportMetric({
    required this.label,
    required this.unit,
    required this.total,
    required this.average,
    required this.minimum,
    required this.maximum,
  });

  final String label;
  final String unit;
  final int total;
  final double? average;
  final double? minimum;
  final double? maximum;

  factory ReportMetric.fromJson(Json json) => ReportMetric(
        label: asString(json['label']) ?? '',
        unit: asString(json['unit']) ?? '',
        total: asInt(json['total_readings']) ?? 0,
        average: asDouble(json['average']),
        minimum: asDouble(json['minimum']),
        maximum: asDouble(json['maximum']),
      );
}

class Report {
  Report({
    required this.greenhouseName,
    required this.startDate,
    required this.endDate,
    required this.metrics,
    required this.alertsSummary,
    required this.irrigationSummary,
    required this.recentAlerts,
    required this.recentIrrigations,
  });

  final String greenhouseName;
  final String startDate;
  final String endDate;
  final List<ReportMetric> metrics;
  final Map<String, double> alertsSummary;
  final Map<String, double> irrigationSummary;
  final List<AlertItem> recentAlerts;
  final List<IrrigationEvent> recentIrrigations;

  factory Report.fromJson(Json json) {
    final report = asMap(json['report']);
    final period = asMap(report['period']);
    final alerts = asMap(report['alerts']);
    final irrigation = asMap(report['irrigation']);

    Map<String, double> numbers(dynamic value) =>
        asMap(value).map((k, v) => MapEntry(k, asDouble(v) ?? 0));

    return Report(
      greenhouseName: asString(asMap(report['greenhouse'])['name']) ?? '',
      startDate: asString(period['start_date']) ?? '',
      endDate: asString(period['end_date']) ?? '',
      metrics: asMap(report['metrics'])
          .values
          .map((m) => ReportMetric.fromJson(asMap(m)))
          .toList(),
      alertsSummary: numbers(alerts['summary']),
      irrigationSummary: numbers(irrigation['summary']),
      recentAlerts: asList(alerts['recent']).map(AlertItem.fromJson).toList(),
      recentIrrigations: asList(irrigation['recent']).map(IrrigationEvent.fromJson).toList(),
    );
  }
}

/*
|--------------------------------------------------------------------------
| Usuarios y empresa
|--------------------------------------------------------------------------
*/

class CompanyUser {
  CompanyUser({
    required this.id,
    required this.name,
    required this.email,
    required this.status,
    this.planRestricted = false,
    required this.emailVerified,
    required this.role,
    required this.roleLabel,
    required this.isCurrentUser,
    required this.isCompanyOwner,
    required this.canManage,
  });

  final int id;
  final String name;
  final String email;
  final String status;

  /// Bloqueado porque excede los límites del plan de la empresa.
  final bool planRestricted;
  final bool emailVerified;
  final String role;
  final String roleLabel;
  final bool isCurrentUser;
  final bool isCompanyOwner;
  final bool canManage;

  bool get isActive => status == 'active';

  factory CompanyUser.fromJson(Json json) {
    final role = asMap(json['role']);
    return CompanyUser(
      id: asInt(json['id']) ?? 0,
      name: asString(json['name']) ?? '',
      email: asString(json['email']) ?? '',
      status: asString(json['status']) ?? 'active',
      planRestricted: asBool(json['plan_restricted']),
      emailVerified: asBool(json['email_verified']),
      role: asString(role['name']) ?? '',
      roleLabel: asString(role['label']) ?? '',
      isCurrentUser: asBool(json['is_current_user']),
      isCompanyOwner: asBool(json['is_company_owner']),
      canManage: asBool(json['can_manage']),
    );
  }
}

class Company {
  Company({
    required this.name,
    required this.legalName,
    required this.email,
    required this.phone,
  });

  final String name;
  final String? legalName;
  final String email;
  final String? phone;

  factory Company.fromJson(Json json) {
    final data = asMap(json['data']);
    return Company(
      name: asString(data['name']) ?? '',
      legalName: asString(data['legal_name']),
      email: asString(data['email']) ?? '',
      phone: asString(data['phone']),
    );
  }
}

/*
|--------------------------------------------------------------------------
| Luma (asistente)
|--------------------------------------------------------------------------
*/

/// Un mensaje de la conversación con Luma.
class ChatTurn {
  const ChatTurn({required this.role, required this.content, this.hadImage = false});

  /// user o assistant
  final String role;
  final String content;

  /// Solo para mostrar "📷 imagen enviada"; la foto no se guarda.
  final bool hadImage;

  /// Lo que espera POST /api/chat.
  Json toJson() => {'role': role, 'content': content};
}

/// Foto adjunta a una pregunta (ya reducida por image_picker).
class ChatImage {
  const ChatImage({required this.bytes, required this.filename});

  final List<int> bytes;
  final String filename;
}

/// Respuesta de POST /api/chat.
class ChatReply {
  ChatReply({required this.reply, required this.remainingToday});

  final String reply;
  final int? remainingToday;

  factory ChatReply.fromJson(Json json) => ChatReply(
        reply: asString(json['reply']) ?? '',
        remainingToday: asInt(json['remaining_today']),
      );
}

/*
|--------------------------------------------------------------------------
| Mi suscripción (GET /api/company/subscription)
|--------------------------------------------------------------------------
*/

/// Plan efectivo de la empresa con sus límites.
class PlanSummary {
  PlanSummary({required this.slug, required this.name, required this.limits});

  final String slug;
  final String name;

  /// max_greenhouses, max_zones_per_greenhouse, max_sensors_per_zone, max_users, max_additional_admins
  final Map<String, int> limits;

  factory PlanSummary.fromJson(Json json) => PlanSummary(
        slug: asString(json['slug']) ?? '',
        name: asString(json['name']) ?? '',
        limits: asMap(json['limits']).map((key, value) => MapEntry(key, asInt(value) ?? 0)),
      );
}

/// Periodo contratado (vigente o renovación programada).
class SubscriptionPeriod {
  SubscriptionPeriod({
    required this.planName,
    required this.billingPeriod,
    required this.amount,
    required this.currency,
    required this.startsAt,
    required this.endsAt,
  });

  final String? planName;

  /// monthly o yearly
  final String? billingPeriod;

  /// Importe como texto (DECIMAL de Laravel), sin redondeos.
  final String? amount;
  final String? currency;
  final DateTime? startsAt;
  final DateTime? endsAt;

  factory SubscriptionPeriod.fromJson(Json json) => SubscriptionPeriod(
        planName: asString(json['plan_name']),
        billingPeriod: asString(json['billing_period']),
        amount: asString(json['amount']),
        currency: asString(json['currency']),
        startsAt: asDate(json['starts_at']),
        endsAt: asDate(json['ends_at']),
      );
}

/// Catálogo actual de Pro.
class ProOffer {
  ProOffer({required this.available, this.priceMonthly, this.priceYearly, this.currency});

  final bool available;

  /// null = sin configurar (distinto de cero).
  final String? priceMonthly;
  final String? priceYearly;
  final String? currency;

  factory ProOffer.fromJson(Json json) => ProOffer(
        available: asBool(json['available']),
        priceMonthly: asString(json['price_monthly']),
        priceYearly: asString(json['price_yearly']),
        currency: asString(json['currency']),
      );
}

/// Cotización de Pro solicitada por el propietario.
class ProQuote {
  ProQuote({
    required this.id,
    required this.billingPeriod,
    required this.amount,
    required this.currency,
    required this.status,
    required this.issuedAt,
    required this.expiresAt,
    required this.contactUrl,
    required this.contractStartsAt,
    required this.contractEndsAt,
  });

  final int id;
  final String billingPeriod;
  final String? amount;
  final String? currency;

  /// pending, expired o confirmed
  final String status;
  final DateTime? issuedAt;
  final DateTime? expiresAt;

  /// mailto: para pedir instrucciones de pago (solo cotizaciones pendientes).
  final String? contactUrl;
  final DateTime? contractStartsAt;
  final DateTime? contractEndsAt;

  factory ProQuote.fromJson(Json json) {
    final contract = asMap(json['contract']);
    return ProQuote(
      id: asInt(json['id']) ?? 0,
      billingPeriod: asString(json['billing_period']) ?? '',
      amount: asString(json['amount']),
      currency: asString(json['currency']),
      status: asString(json['status']) ?? 'pending',
      issuedAt: asDate(json['issued_at']),
      expiresAt: asDate(json['expires_at']),
      contactUrl: asString(json['contact_url']),
      contractStartsAt: asDate(contract['starts_at']),
      contractEndsAt: asDate(contract['ends_at']),
    );
  }
}

/// Todo lo que muestra "Mi suscripción".
class SubscriptionInfo {
  SubscriptionInfo({
    required this.plan,
    required this.current,
    required this.renewals,
    required this.pro,
    required this.quotes,
  });

  final PlanSummary? plan;
  final SubscriptionPeriod? current;
  final List<SubscriptionPeriod> renewals;
  final ProOffer pro;
  final List<ProQuote> quotes;

  factory SubscriptionInfo.fromJson(Json json) => SubscriptionInfo(
        plan: json['plan'] == null ? null : PlanSummary.fromJson(asMap(json['plan'])),
        current: json['current'] == null ? null : SubscriptionPeriod.fromJson(asMap(json['current'])),
        renewals: asList(json['renewals']).map(SubscriptionPeriod.fromJson).toList(),
        pro: ProOffer.fromJson(asMap(json['pro'])),
        quotes: asList(json['quotes']).map(ProQuote.fromJson).toList(),
      );
}

/*
|--------------------------------------------------------------------------
| Humedad del suelo, últimas 24 h (GET /greenhouses/{id}/soil-moisture/history)
|--------------------------------------------------------------------------
*/

class SoilReading {
  SoilReading({required this.humidity, required this.recordedAt});

  final double? humidity;
  final DateTime? recordedAt;

  factory SoilReading.fromJson(Json json) => SoilReading(
        humidity: asDouble(json['humidity']),
        recordedAt: asDate(json['recorded_at']),
      );
}

/// Lecturas del primer sensor activo de humedad del suelo del invernadero
/// (mismo criterio que la web).
class SoilHistory {
  SoilHistory({
    required this.sensorName,
    required this.hasSensor,
    required this.totalReadings,
    required this.readings,
  });

  final String? sensorName;
  final bool hasSensor;
  final int totalReadings;

  /// En el orden de la API: de la más antigua a la más reciente.
  final List<SoilReading> readings;

  /// Para mostrar: la más reciente primero, como en la web.
  List<SoilReading> get newestFirst => readings.reversed.toList();

  factory SoilHistory.fromJson(Json json) {
    final data = asMap(json['data']);
    final rawReadings = asList(data['readings']);
    final readings = rawReadings.map(SoilReading.fromJson).toList();
    // Formato anterior: sensor_id/sensor_name en `data` (null = sin sensor).
    // Formato con IoT (LumaTek-Web PR #47): cada lectura trae su `sensor` y la
    // API ya no indica si falta el sensor; como la web, solo se distingue
    // «sin lecturas».
    final legacy = data.containsKey('sensor_id');
    final firstSensor = rawReadings.isEmpty ? <String, dynamic>{} : asMap(asMap(rawReadings.first)['sensor']);
    return SoilHistory(
      sensorName: asString(data['sensor_name']) ?? asString(firstSensor['name']),
      hasSensor: legacy ? data['sensor_id'] != null : true,
      totalReadings: asInt(data['total_readings']) ?? readings.length,
      readings: readings,
    );
  }
}
