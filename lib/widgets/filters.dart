import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/lumatek_api.dart';

/// Selector de invernadero (con opción "Todos" si [allowAll]).
class GreenhouseDropdown extends StatefulWidget {
  const GreenhouseDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowAll = true,
  });

  final int? value;
  final ValueChanged<Greenhouse?> onChanged;
  final bool allowAll;

  @override
  State<GreenhouseDropdown> createState() => _GreenhouseDropdownState();
}

class _GreenhouseDropdownState extends State<GreenhouseDropdown> {
  late final Future<List<Greenhouse>> _future = context.read<LumatekApi>().greenhouses();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Greenhouse>>(
      future: _future,
      builder: (context, snapshot) {
        final greenhouses = snapshot.data ?? [];

        // Si no se permite "Todos", selecciona el primero en cuanto cargan.
        if (!widget.allowAll && widget.value == null && greenhouses.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) => widget.onChanged(greenhouses.first));
        }

        return DropdownButtonFormField<int?>(
          // La key hace que el campo muestre el valor cuando cambia desde afuera.
          key: ValueKey('${widget.value}-${greenhouses.length}'),
          initialValue: widget.value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Invernadero',
            helperText: snapshot.hasError ? errorText(snapshot.error) : null,
          ),
          items: [
            if (widget.allowAll) const DropdownMenuItem(value: null, child: Text('Todos')),
            for (final g in greenhouses) DropdownMenuItem(value: g.id, child: Text(g.name)),
          ],
          onChanged: (id) => widget.onChanged(
            id == null ? null : greenhouses.firstWhere((g) => g.id == id),
          ),
        );
      },
    );
  }

  String errorText(Object? error) => 'No se pudieron cargar los invernaderos.';
}

/// Botón que muestra el periodo y abre el selector de fechas.
class DateRangeButton extends StatelessWidget {
  const DateRangeButton({super.key, required this.range, required this.onChanged});

  final DateTimeRange range;
  final ValueChanged<DateTimeRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final picked = await showDateRangePicker(
          context: context,
          initialDateRange: range,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Periodo',
          suffixIcon: Icon(Icons.date_range),
        ),
        child: Text('${formatDate(range.start)} – ${formatDate(range.end)}'),
      ),
    );
  }
}

/// Últimos 7 días, igual que el valor por defecto de la API.
DateTimeRange lastWeek() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTimeRange(start: today.subtract(const Duration(days: 7)), end: today);
}
