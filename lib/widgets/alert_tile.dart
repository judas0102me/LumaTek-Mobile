import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../theme.dart';
import 'common.dart';

class AlertTile extends StatelessWidget {
  const AlertTile({super.key, required this.alert, this.dense = false, this.trailing});

  final AlertItem alert;
  final bool dense;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tone = Tone.forSeverity(alert.severity);
    final place = [alert.greenhouseName, alert.zoneName].whereType<String>().join(' · ');

    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: dense ? 0 : 6),
      leading: CircleAvatar(
        backgroundColor: tone.colors.$2,
        child: Icon(Icons.warning_amber_rounded, color: tone.colors.$1),
      ),
      title: Text(
        alert.typeLabel,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!dense) Text(alert.message),
          Text(
            [
              if (alert.value != null) 'Lectura: ${formatValue(alert.value, alert.unit)}',
              if (place.isNotEmpty) place,
            ].join(' · '),
            style: const TextStyle(fontSize: 12, color: LumaColors.muted),
          ),
          Text(
            formatDateTime(alert.createdAt),
            style: const TextStyle(fontSize: 12, color: LumaColors.muted),
          ),
        ],
      ),
      isThreeLine: true,
      trailing: trailing ??
          StatusChip(label: alert.statusLabel, tone: Tone.forAlertStatus(alert.status)),
    );
  }
}
