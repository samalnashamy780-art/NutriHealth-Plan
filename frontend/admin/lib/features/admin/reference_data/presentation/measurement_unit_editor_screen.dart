import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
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
  bool _dirty = false;
  String? _error;
  bool _saving = false;

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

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
    _unitCode.addListener(_markDirty);
    _nameAr.addListener(_markDirty);
    _symbol.addListener(_markDirty);
    _dimension.addListener(_markDirty);
    _factor.addListener(_markDirty);
    _baseUnitCode.addListener(_markDirty);
  }

  @override
  void dispose() {
    _unitCode.removeListener(_markDirty);
    _nameAr.removeListener(_markDirty);
    _symbol.removeListener(_markDirty);
    _dimension.removeListener(_markDirty);
    _factor.removeListener(_markDirty);
    _baseUnitCode.removeListener(_markDirty);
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
      _dirty = false;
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
    final editing = widget.unit != null;
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final colorScheme = Theme.of(context).colorScheme;

    return UnsavedChangesPopScope(
      hasUnsavedChanges: _dirty,
      isBusy: _saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            editing
                ? (locale == AdminLocale.ar
                      ? 'تعديل وحدة قياس'
                      : 'Edit measurement unit')
                : (locale == AdminLocale.ar
                      ? 'إضافة وحدة قياس'
                      : 'Create measurement unit'),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AdminTokens.spacingLg),
                children: [
                  AdminSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _unitCode,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: locale == AdminLocale.ar
                                ? 'رمز الوحدة'
                                : 'Unit code',
                          ),
                          enabled: !editing,
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? AdminStrings.required(locale)
                              : null,
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _nameAr,
                          decoration: InputDecoration(
                            labelText: AdminStrings.commonArabicName(locale),
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? AdminStrings.required(locale)
                              : null,
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _symbol,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: locale == AdminLocale.ar
                                ? 'الرمز المختصر'
                                : 'Symbol',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? AdminStrings.required(locale)
                              : null,
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _dimension,
                          decoration: InputDecoration(
                            labelText: locale == AdminLocale.ar
                                ? 'البُعد'
                                : 'Dimension',
                          ),
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _factor,
                          textDirection: TextDirection.ltr,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: locale == AdminLocale.ar
                                ? 'معامل التحويل للوحدة الأساس'
                                : 'Factor to base',
                          ),
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _baseUnitCode,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: locale == AdminLocale.ar
                                ? 'رمز الوحدة الأساس'
                                : 'Base unit code',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().isEmpty)
                              ? AdminStrings.required(locale)
                              : null,
                        ),
                        const SizedBox(height: AdminTokens.spacingXs),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(AdminStrings.commonActive(locale)),
                          value: _isActive,
                          onChanged: (value) => setState(() {
                            _isActive = value;
                            _dirty = true;
                          }),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: AdminTokens.spacingSm),
                          Text(
                            _error!,
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: AdminTokens.spacingMd),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () async {
                                      final navigator = Navigator.of(context);
                                      if (_dirty &&
                                          !await confirmDiscardChanges(
                                            context,
                                            locale,
                                          )) {
                                        return;
                                      }
                                      if (!mounted) return;
                                      navigator.pop();
                                    },
                              child: Text(AdminStrings.cancel(locale)),
                            ),
                            const SizedBox(width: AdminTokens.spacingSm),
                            FilledButton(
                              onPressed: _saving ? null : _save,
                              child: Text(
                                _saving
                                    ? AdminStrings.commonSaving(locale)
                                    : AdminStrings.commonSave(locale),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
