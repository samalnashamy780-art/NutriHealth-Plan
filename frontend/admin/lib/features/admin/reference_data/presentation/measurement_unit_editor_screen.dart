import 'package:flutter/material.dart';

import '../data/measurement_unit_repository.dart';
import '../domain/measurement_unit.dart';

class MeasurementUnitEditorScreen extends StatefulWidget {
  const MeasurementUnitEditorScreen({
    required this.repository,
    this.unit,
    super.key,
  });

  final MeasurementUnitRepository repository;
  final MeasurementUnit? unit;

  @override
  State<MeasurementUnitEditorScreen> createState() =>
      _MeasurementUnitEditorScreenState();
}

class _MeasurementUnitEditorScreenState
    extends State<MeasurementUnitEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _unitCode = TextEditingController();
  final _nameAr = TextEditingController();
  final _symbol = TextEditingController();
  final _dimension = TextEditingController(text: 'mass');
  final _factor = TextEditingController(text: '1');
  final _baseUnitCode = TextEditingController();
  bool _isActive = true;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final unit = widget.unit;
    if (unit != null) {
      _unitCode.text = unit.unitCode;
      _nameAr.text = unit.nameAr;
      _symbol.text = unit.symbol;
      _dimension.text = unit.dimension;
      _factor.text = unit.factorToBase;
      _baseUnitCode.text = unit.baseUnitCode;
      _isActive = unit.isActive;
    }
  }

  @override
  void dispose() {
    _unitCode.dispose();
    _nameAr.dispose();
    _symbol.dispose();
    _dimension.dispose();
    _factor.dispose();
    _baseUnitCode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = {
        'name_ar': _nameAr.text.trim(),
        'symbol': _symbol.text.trim(),
        'dimension': _dimension.text.trim(),
        'factor_to_base': num.parse(_factor.text.trim()),
        'base_unit_code': _baseUnitCode.text.trim(),
        'is_active': _isActive,
      };
      if (widget.unit == null) {
        await widget.repository.create({
          'unit_code': _unitCode.text.trim(),
          ...payload,
        });
      } else {
        await widget.repository.update(widget.unit!.unitId, payload);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.unit == null
              ? 'Create measurement unit'
              : 'Edit measurement unit',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _unitCode,
              decoration: const InputDecoration(labelText: 'Unit code'),
              enabled: widget.unit == null,
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Required' : null,
            ),
            TextFormField(
              controller: _nameAr,
              decoration: const InputDecoration(labelText: 'Arabic name'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Required' : null,
            ),
            TextFormField(
              controller: _symbol,
              decoration: const InputDecoration(labelText: 'Symbol'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Required' : null,
            ),
            TextFormField(
              controller: _dimension,
              decoration: const InputDecoration(labelText: 'Dimension'),
            ),
            TextFormField(
              controller: _factor,
              decoration: const InputDecoration(labelText: 'Factor to base'),
            ),
            TextFormField(
              controller: _baseUnitCode,
              decoration: const InputDecoration(labelText: 'Base unit code'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Required' : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _isActive,
              onChanged: (value) => setState(() => _isActive = value),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving...' : 'Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
