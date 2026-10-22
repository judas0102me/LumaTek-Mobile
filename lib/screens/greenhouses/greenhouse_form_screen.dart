import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/models.dart';
import '../../services/lumatek_api.dart';
import '../../widgets/common.dart';

/// Crear o editar un invernadero (mismos campos que StoreGreenhouseRequest).
class GreenhouseFormScreen extends StatefulWidget {
  const GreenhouseFormScreen({super.key, this.greenhouse});

  final Greenhouse? greenhouse;

  @override
  State<GreenhouseFormScreen> createState() => _GreenhouseFormScreenState();
}

class _GreenhouseFormScreenState extends State<GreenhouseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.greenhouse?.name);
  late final _crop = TextEditingController(text: widget.greenhouse?.cropType);
  late final _area = TextEditingController(text: _num(widget.greenhouse?.area));
  late final _location = TextEditingController(text: widget.greenhouse?.location);
  late final _flow = TextEditingController(text: _num(widget.greenhouse?.nominalFlow));
  late DateTime? _plantingDate = widget.greenhouse?.plantingDate;

  bool _saving = false;
  Object? _error;

  static String? _num(double? value) =>
      value == null ? null : (value % 1 == 0 ? value.toInt().toString() : value.toString());

  @override
  void dispose() {
    for (final c in [_name, _crop, _area, _location, _flow]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _plantingDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _plantingDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_plantingDate == null) {
      showMessage(context, 'Selecciona la fecha de siembra.', error: true);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final api = context.read<LumatekApi>();

    try {
      final message = await api.saveGreenhouse(
        {
          'name': _name.text.trim(),
          'crop_type': _crop.text.trim(),
          'area': double.parse(_area.text),
          'location': _location.text.trim(),
          'planting_date': apiDate(_plantingDate!),
          'nominal_flow': double.parse(_flow.text),
        },
        id: widget.greenhouse?.id,
      );
      if (!mounted) return;
      showMessage(context, message);
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio.' : null;

  String? _positive(String? v) {
    final n = double.tryParse(v ?? '');
    return (n == null || n <= 0) ? 'Ingresa un número mayor que 0.' : null;
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.greenhouse != null;

    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Editar invernadero' : 'Nuevo invernadero')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null) MessageBox(message: errorMessage(_error)),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: 'Nombre', errorText: fieldError(_error, 'name')),
              validator: _required,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _crop,
              decoration: InputDecoration(
                labelText: 'Tipo de cultivo',
                hintText: 'Ej. Jitomate',
                errorText: fieldError(_error, 'crop_type'),
              ),
              validator: _required,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _area,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Área (m²)',
                      errorText: fieldError(_error, 'area'),
                    ),
                    validator: _positive,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _flow,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Caudal (L/min)',
                      errorText: fieldError(_error, 'nominal_flow'),
                    ),
                    validator: _positive,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _location,
              decoration: InputDecoration(
                labelText: 'Ubicación',
                errorText: fieldError(_error, 'location'),
              ),
              validator: _required,
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Fecha de siembra',
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                  errorText: fieldError(_error, 'planting_date'),
                ),
                child: Text(_plantingDate == null ? 'Seleccionar' : formatDate(_plantingDate)),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Guardando...' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
