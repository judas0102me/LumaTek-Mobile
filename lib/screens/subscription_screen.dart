import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../widgets/common.dart';

/// Abre un enlace externo (el correo para pedir instrucciones de pago).
typedef UrlOpener = Future<bool> Function(String url);

Future<bool> _openExternal(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

const _ownerOnly = 'Solo el propietario de la empresa puede gestionar la suscripción.';

String _periodLabel(String? period) => switch (period) {
      'monthly' => 'Mensual',
      'yearly' => 'Anual',
      _ => 'Modalidad no registrada',
    };

String _money(String? amount, String? currency) =>
    amount == null ? 'Sin configurar' : '$amount ${currency ?? ''}'.trim();

/// Mi suscripción: plan, periodos, solicitud de Pro y cotizaciones.
/// Equivale a la página web /subscription (solo el propietario de la empresa).
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, this.api, this.openUrl});

  final SubscriptionApi? api;
  final UrlOpener? openUrl;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late final SubscriptionApi _api = widget.api ?? context.read<LumatekApi>();
  late Future<SubscriptionInfo> _future = _load();

  /// Una llave por modalidad: si la solicitud falla, reintentar con la misma
  /// llave recupera la misma cotización en vez de crear otra.
  final Map<String, String> _requestKeys = {};
  bool _requesting = false;

  Future<SubscriptionInfo> _load() => _api.subscription().catchError(
        (Object error) => throw ApiException(_ownerOnly, statusCode: 403),
        test: (error) => error is ApiException && error.statusCode == 403,
      );

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  String _newKey() {
    final random = Random.secure();
    return 'mobile-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<void> _requestPro(ProOffer pro) async {
    final period = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Elige la modalidad de Pro'),
            ),
            for (final (value, price) in [('monthly', pro.priceMonthly), ('yearly', pro.priceYearly)])
              ListTile(
                enabled: price != null,
                title: Text('${_periodLabel(value)} · ${_money(price, pro.currency)}'),
                onTap: () => Navigator.pop(context, value),
              ),
          ],
        ),
      ),
    );

    if (period == null || !mounted) return;

    final key = _requestKeys.putIfAbsent(period, _newKey);
    setState(() => _requesting = true);

    try {
      final id = await _api.requestProQuote(period, key);
      _requestKeys.remove(period);

      if (!mounted) return;
      showMessage(
        context,
        'Cotización #$id solicitada. Solicitarla no activa Pro: '
        'se activa cuando se verifica el pago.',
      );
      _reload();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  Future<void> _contact(String url) async {
    final opened = await (widget.openUrl ?? _openExternal)(url);

    if (!opened && mounted) {
      showMessage(context, 'No fue posible abrir la app de correo.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi suscripción')),
      body: AsyncBody<SubscriptionInfo>(
        future: _future,
        onRetry: _reload,
        builder: (context, info) => RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _future;
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _PlanCard(plan: info.plan, current: info.current),
              if (info.renewals.isNotEmpty) ...[
                const SectionTitle('Renovaciones programadas'),
                Card(
                  child: Column(
                    children: [
                      for (final renewal in info.renewals)
                        ListTile(
                          title: Text(
                            '${_periodLabel(renewal.billingPeriod)} · ${_money(renewal.amount, renewal.currency)}',
                          ),
                          subtitle: Text(
                            'Del ${formatDateTime(renewal.startsAt)} al ${formatDateTime(renewal.endsAt)}',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SectionTitle('Solicitar Pro'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        info.pro.available
                            ? 'Pide una cotización de Pro. Es válida por 48 horas y '
                                'Pro se activa cuando se verifica tu pago externo.'
                            : 'Pro no está disponible para nuevas solicitudes.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: info.pro.available && !_requesting ? () => _requestPro(info.pro) : null,
                        child: const Text('Solicitar Pro'),
                      ),
                    ],
                  ),
                ),
              ),
              const SectionTitle('Mis cotizaciones'),
              if (info.quotes.isEmpty)
                const Card(
                  child: ListTile(title: Text('Aún no has solicitado cotizaciones.')),
                )
              else
                for (final quote in info.quotes) _QuoteCard(quote: quote, onContact: _contact),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.current});

  final PlanSummary? plan;
  final SubscriptionPeriod? current;

  static const _limitLabels = {
    'max_greenhouses': 'invernaderos',
    'max_zones_per_greenhouse': 'zonas por invernadero',
    'max_sensors_per_zone': 'sensores por zona',
    'max_users': 'usuarios',
    'max_additional_admins': 'administradores adicionales',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plan == null ? 'Plan no disponible' : 'Plan ${plan!.name}',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (current != null) ...[
              Text('Periodo ${_periodLabel(current!.billingPeriod)} · ${_money(current!.amount, current!.currency)}'),
              Text(
                'Del ${formatDateTime(current!.startsAt)} al ${formatDateTime(current!.endsAt)}',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ] else
              Text(
                'Sin periodo Pro vigente.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            if (plan != null) ...[
              const Divider(height: 24),
              for (final entry in _limitLabels.entries)
                if (plan!.limits.containsKey(entry.key))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('Hasta ${plan!.limits[entry.key]} ${entry.value}'),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.onContact});

  final ProQuote quote;
  final void Function(String url) onContact;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (quote.status) {
      'confirmed' => ('Confirmada', Tone.good),
      'expired' => ('Vencida', Tone.neutral),
      _ => ('Pendiente', Tone.warning),
    };
    final muted = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Cotización #${quote.id} · ${_periodLabel(quote.billingPeriod)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                StatusChip(label: label, tone: tone),
              ],
            ),
            const SizedBox(height: 6),
            Text(_money(quote.amount, quote.currency)),
            Text('Emitida el ${formatDateTime(quote.issuedAt)}', style: muted),
            if (quote.status == 'pending') Text('Vence el ${formatDateTime(quote.expiresAt)}', style: muted),
            if (quote.contractStartsAt != null)
              Text(
                'Periodo del ${formatDateTime(quote.contractStartsAt)} al ${formatDateTime(quote.contractEndsAt)}',
                style: muted,
              ),
            if (quote.contactUrl != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.mail_outline),
                label: const Text('Pedir instrucciones de pago'),
                onPressed: () => onContact(quote.contactUrl!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
