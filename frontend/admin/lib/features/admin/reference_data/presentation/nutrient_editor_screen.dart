import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/validation/catalog_code.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/nutrient_repository.dart';
import '../domain/measurement_unit.dart';
import '../domain/nutrient.dart';

class NutrientEditorScreen extends StatefulWidget {
  const NutrientEditorScreen({
    required this.repository,
    this.nutrient,
    super.key,
  });

  final NutrientRepository repository;
  final Nutrient? nutrient;

  @override
  State<NutrientEditorScreen> createState() => _NutrientEditorScreenState();
}

class _NutrientEditorScreenState extends State<NutrientEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  late final Future<List<MeasurementUnit>> _lookups;
  String? _group;
  int? _unitId;
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lookups = widget.repository.lookups();
    final nutrient = widget.nutrient;
    if (nutrient != null) {
      _code.text = nutrient.nutrientCode;
      _nameAr.text = nutrient.nameAr;
      _nameEn.text = nutrient.nameEn ?? '';
      _description.text = nutrient.description ?? '';
      _group = nutrient.nutrientGroup;
      _unitId = nutrient.unitId;
      _isActive = nutrient.isActive;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _nameAr.dispose();
    _nameEn.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final nutrient = widget.nutrient;
    final payload = <String, Object?>{
      'nutrient_code': _code.text.trim(),
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'nutrient_group': _group,
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'is_active': _isActive,
      if (nutrient == null || _unitId != nutrient.unitId) 'unit_id': _unitId,
    };

    try {
      if (nutrient == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(nutrient.nutrientId, payload);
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
    final editing = widget.nutrient != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          editing
              ? AdminStrings.nutrientEdit(locale)
              : AdminStrings.nutrientCreate(locale),
        ),
      ),
      body: FutureBuilder<List<MeasurementUnit>>(
        future: _lookups,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AdminTokens.spacingMd),
                child: AdminSurfaceCard(child: Text(snapshot.error.toString())),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final units = [...snapshot.data!];
          final currentUnit = widget.nutrient?.measurementUnit;
          if (currentUnit != null &&
              !units.any((unit) => unit.unitId == currentUnit.unitId)) {
            units.add(currentUnit);
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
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
                            controller: _code,
                            decoration: InputDecoration(
                              labelText: AdminStrings.nutrientCode(locale),
                              helperText: AdminStrings.catalogCodeFormatHint(
                                locale,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return AdminStrings.required(locale);
                              }
                              if (!hasValidCatalogCodeFormat(value)) {
                                return AdminStrings.invalidCatalogCodeFormat(
                                  locale,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          TextFormField(
                            controller: _nameAr,
                            decoration: InputDecoration(
                              labelText: AdminStrings.arabicName(locale),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? AdminStrings.required(locale)
                                : null,
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          TextFormField(
                            controller: _nameEn,
                            decoration: InputDecoration(
                              labelText: AdminStrings.englishName(locale),
                            ),
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          DropdownButtonFormField<String>(
                            initialValue: _group,
                            decoration: InputDecoration(
                              labelText: AdminStrings.nutrientGroup(locale),
                            ),
                            items: Nutrient.groups
                                .map(
                                  (group) => DropdownMenuItem(
                                    value: group,
                                    child: Text(
                                      AdminStrings.nutrientGroupName(
                                        locale,
                                        group,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _group = value),
                            validator: (value) => value == null
                                ? AdminStrings.required(locale)
                                : null,
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          DropdownButtonFormField<int>(
                            initialValue: _unitId,
                            decoration: InputDecoration(
                              labelText: AdminStrings.measurementUnit(locale),
                            ),
                            items: units
                                .map(
                                  (unit) => DropdownMenuItem(
                                    value: unit.unitId,
                                    child: Text(
                                      '${unit.nameAr} (${unit.symbol})'
                                      '${unit.isActive ? '' : ' • ${AdminStrings.inactive(locale)}'}',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _unitId = value),
                            validator: (value) => value == null
                                ? AdminStrings.required(locale)
                                : null,
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          TextFormField(
                            controller: _description,
                            decoration: InputDecoration(
                              labelText: AdminStrings.description(locale),
                            ),
                            maxLines: 3,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(AdminStrings.active(locale)),
                            value: _isActive,
                            onChanged: (value) =>
                                setState(() => _isActive = value),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: AdminTokens.spacingMd),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: AdminTokens.spacingMd),
                          Row(
                            children: [
                              OutlinedButton(
                                onPressed: _saving
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                child: Text(
                                  locale == AdminLocale.ar ? 'إلغاء' : 'Cancel',
                                ),
                              ),
                              const SizedBox(width: 12),
                              FilledButton(
                                onPressed: _saving ? null : _save,
                                child: Text(
                                  _saving
                                      ? (locale == AdminLocale.ar
                                            ? 'جارٍ الحفظ...'
                                            : 'Saving...')
                                      : (locale == AdminLocale.ar
                                            ? 'حفظ'
                                            : 'Save'),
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
          );
        },
      ),
    );
  }
}
