import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../shared/validation/catalog_code.dart';
import '../../reference_data/data/measurement_unit_repository.dart';
import '../../reference_data/domain/measurement_unit.dart';
import '../data/health_indicator_repository.dart';
import '../domain/health_indicator.dart';

class HealthIndicatorEditorScreen extends StatefulWidget {
  const HealthIndicatorEditorScreen({
    required this.repository,
    required this.unitRepository,
    this.indicator,
    super.key,
  });

  final HealthIndicatorRepository repository;
  final MeasurementUnitRepository unitRepository;
  final HealthIndicator? indicator;

  @override
  State<HealthIndicatorEditorScreen> createState() =>
      _HealthIndicatorEditorScreenState();
}

class _HealthIndicatorEditorScreenState
    extends State<HealthIndicatorEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  String _indicatorType = 'other';
  String _valueKind = 'text';
  int? _unitId;
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final indicator = widget.indicator;
    if (indicator != null) {
      _code.text = indicator.indicatorCode;
      _nameAr.text = indicator.nameAr;
      _nameEn.text = indicator.nameEn ?? '';
      _description.text = indicator.description ?? '';
      _indicatorType = indicator.indicatorType;
      _valueKind = indicator.valueKind;
      _unitId = indicator.defaultUnitId;
      _isActive = indicator.isActive;
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_valueKind == 'numeric' && _unitId == null) {
      setState(() => _error = 'Numeric indicators require a unit.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, Object?>{
      'indicator_code': _code.text.trim(),
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'indicator_type': _indicatorType,
      'value_kind': _valueKind,
      'default_unit_id': _valueKind == 'numeric' ? _unitId : null,
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'is_active': _isActive,
    };
    try {
      if (widget.indicator == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(
          widget.indicator!.healthIndicatorId,
          payload,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
        ),
        title: Text(
          widget.indicator == null
              ? 'Create health indicator'
              : 'Edit health indicator',
        ),
      ),
      body: FutureBuilder<List<MeasurementUnit>>(
        future: widget.unitRepository.list(perPage: 100),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final units = snapshot.data!;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    TextFormField(
                      controller: _code,
                      decoration: InputDecoration(
                        labelText: 'Code',
                        helperText: AdminStrings.catalogCodeFormatHint(locale),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return AdminStrings.required(locale);
                        }
                        return hasValidCatalogCodeFormat(value)
                            ? null
                            : AdminStrings.invalidCatalogCodeFormat(locale);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameAr,
                      decoration: const InputDecoration(
                        labelText: 'Arabic name',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameEn,
                      decoration: const InputDecoration(
                        labelText: 'English name',
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _indicatorType,
                      decoration: const InputDecoration(
                        labelText: 'Indicator type',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'laboratory',
                          child: Text('Laboratory'),
                        ),
                        DropdownMenuItem(
                          value: 'vital_sign',
                          child: Text('Vital sign'),
                        ),
                        DropdownMenuItem(
                          value: 'anthropometric',
                          child: Text('Anthropometric'),
                        ),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                      ],
                      onChanged: (value) =>
                          setState(() => _indicatorType = value ?? 'other'),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _valueKind,
                      decoration: const InputDecoration(
                        labelText: 'Value kind',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'numeric',
                          child: Text('Numeric'),
                        ),
                        DropdownMenuItem(value: 'text', child: Text('Text')),
                      ],
                      onChanged: (value) => setState(() {
                        _valueKind = value ?? 'text';
                        if (_valueKind == 'text') _unitId = null;
                      }),
                    ),
                    if (_valueKind == 'numeric') ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: _unitId,
                        decoration: const InputDecoration(
                          labelText: 'Default unit',
                        ),
                        items: units
                            .map(
                              (unit) => DropdownMenuItem<int>(
                                value: unit.unitId,
                                child: Text(unit.symbol),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _unitId = value),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _description,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                      maxLines: 3,
                    ),
                    SwitchListTile(
                      value: _isActive,
                      onChanged: (value) => setState(() => _isActive = value),
                      title: const Text('Active'),
                    ),
                    if (_error != null)
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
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
            ),
          );
        },
      ),
    );
  }
}
