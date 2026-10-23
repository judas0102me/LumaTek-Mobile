import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../theme.dart';

/// Muestra carga, error con "Reintentar" o el contenido de un Future.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
  });

  final Future<T> future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorState(message: errorMessage(snapshot.error), onRetry: onRetry);
        }
        return builder(context, snapshot.data as T);
      },
    );
  }
}

String errorMessage(Object? error) =>
    error is ApiException ? error.message : 'Ocurrió un error inesperado.';

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: LumaColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(160, 44)),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Icon(icon, size: 44, color: LumaColors.muted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: LumaColors.muted),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Chip de color según el estado (normal, alta, crítica, etc.).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = tone.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

enum Tone {
  good,
  warning,
  critical,
  info,
  neutral;

  (Color, Color) get colors => switch (this) {
        Tone.good => (LumaColors.green, LumaColors.greenSoft),
        Tone.warning => (LumaColors.warning, LumaColors.warningBg),
        Tone.critical => (LumaColors.critical, LumaColors.criticalBg),
        Tone.info => (LumaColors.info, LumaColors.infoBg),
        Tone.neutral => (LumaColors.muted, const Color(0xFFEEF1EF)),
      };

  /// Estado de una métrica: normal, low, high, no_data.
  static Tone forMetric(String status) => switch (status) {
        'normal' => Tone.good,
        'low' || 'high' => Tone.warning,
        _ => Tone.neutral,
      };

  static Tone forSeverity(String severity) => switch (severity) {
        'critical' => Tone.critical,
        'warning' => Tone.warning,
        _ => Tone.info,
      };

  static Tone forAlertStatus(String status) => switch (status) {
        'active' => Tone.critical,
        'acknowledged' => Tone.warning,
        _ => Tone.good,
      };

  static Tone forIrrigation(String status) => switch (status) {
        'started' => Tone.info,
        'completed' => Tone.good,
        'failed' => Tone.critical,
        _ => Tone.neutral,
      };
}

IconData metricIcon(String type) => switch (type) {
      'temperature' => Icons.thermostat_rounded,
      'soil_humidity' => Icons.grass_rounded,
      'ambient_humidity' => Icons.water_drop_rounded,
      _ => Icons.sensors_rounded,
    };

/// Número grande con etiqueta, para los resúmenes.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, required this.icon, this.tone});

  final String label;
  final String value;
  final IconData icon;
  final Tone? tone;

  @override
  Widget build(BuildContext context) {
    final color = tone?.colors.$1 ?? Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            Text(label, style: const TextStyle(color: LumaColors.muted, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/*
|--------------------------------------------------------------------------
| Ayudas para acciones
|--------------------------------------------------------------------------
*/

void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? LumaColors.critical : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Ejecuta una acción de la API y muestra el resultado.
/// Devuelve true si salió bien.
Future<bool> runAction(BuildContext context, Future<String> Function() action) async {
  try {
    final message = await action();
    if (context.mounted) showMessage(context, message);
    return true;
  } catch (error) {
    if (context.mounted) showMessage(context, errorMessage(error), error: true);
    return false;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmar',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Primer error de validación de un campo, para mostrarlo bajo el input.
String? fieldError(Object? error, String field) {
  if (error is! ApiException) return null;
  final errors = error.fieldErrors[field];
  return errors == null || errors.isEmpty ? null : errors.first;
}

/// Caja de mensaje (error o éxito) como la de la web.
class MessageBox extends StatelessWidget {
  const MessageBox({super.key, required this.message, this.success = false});

  final String message;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = success ? Tone.good.colors : Tone.critical.colors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(message, style: TextStyle(color: fg)),
    );
  }
}

/// Etiqueta para elementos bloqueados por los límites del plan (plan_restricted).
class PlanRestrictedChip extends StatelessWidget {
  const PlanRestrictedChip({super.key});

  @override
  Widget build(BuildContext context) =>
      const StatusChip(label: 'Restringido por el plan', tone: Tone.warning);
}

/// Aviso en el detalle de un elemento restringido por el plan.
class PlanRestrictedNotice extends StatelessWidget {
  const PlanRestrictedNotice({super.key, required this.what});

  /// Por ejemplo "Esta zona" o "Este invernadero".
  final String what;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = Tone.warning.colors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        '$what excede los límites de tu plan, así que no se puede modificar ni regar. '
        'El propietario puede solicitar Pro en Más → Mi suscripción.',
        style: TextStyle(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}
