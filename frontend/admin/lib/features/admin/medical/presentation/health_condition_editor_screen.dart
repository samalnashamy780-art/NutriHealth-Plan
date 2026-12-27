import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/validation/catalog_code.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
import '../data/health_condition_repository.dart';
import '../domain/health_condition.dart';

class HealthConditionEditorScreen extends StatefulWidget {
  const HealthConditionEditorScreen({
    required this.repository,
    this.condition,
    super.key,
  });

  final HealthConditionRepository repository;
  final HealthCondition? condition;

  @override
  State<HealthConditionEditorScreen> createState() =>
      _HealthConditionEditorScreenState();
}

class _HealthConditionEditorScreenState
    extends State<HealthConditionEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  String _category = 'other';
  bool _active = true;
  bool _dirty = false;
  bool _saving = false;
  String? _error;

  static const categories = [
    'allergy',
    'metabolic',
    'endocrine',
    'cardiovascular',
    'renal',
    'hepatic',
    'gastrointestinal',
    'musculoskeletal',
    'hematological',
    'oncological',
    'nutritional_deficiency',
    'other',
  ];

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  @override
  void initState() {
    super.initState();
    final condition = widget.condition;
    if (condition != null) {
      _code.text = condition.conditionCode ?? '';
      _nameAr.text = condition.nameAr;
      _nameEn.text = condition.nameEn ?? '';
      _description.text = condition.description ?? '';
      _category = condition.conditionCategory;
      _active = condition.isActive;
    }
    _code.addListener(_markDirty);
    _nameAr.addListener(_markDirty);
    _nameEn.addListener(_markDirty);
    _description.addListener(_markDirty);
  }

  @override
  void dispose() {
    _code.removeListener(_markDirty);
    _nameAr.removeListener(_markDirty);
    _nameEn.removeListener(_markDirty);
    _description.removeListener(_markDirty);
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
    final payload = <String, Object?>{
      'condition_code': _code.text.trim().isEmpty ? null : _code.text.trim(),
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'condition_category': _category,
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'is_active': _active,
    };
    try {
      if (widget.condition == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(
          widget.condition!.healthConditionId,
          payload,
        );
      }
      if (!mounted) return;
      _dirty = false;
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
    final colorScheme = Theme.of(context).colorScheme;

    return UnsavedChangesPopScope(
      hasUnsavedChanges: _dirty,
      isBusy: _saving,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: locale == AdminLocale.ar ? 'رجوع' : 'Back',
            onPressed: () async {
              final navigator = Navigator.of(context);
              if (_dirty && !await confirmDiscardChanges(context, locale)) {
                return;
              }
              if (!mounted) return;
              navigator.pop();
            },
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            widget.condition == null
                ? (locale == AdminLocale.ar
                      ? 'إضافة حالة صحية'
                      : 'Create health condition')
                : (locale == AdminLocale.ar
                      ? 'تعديل حالة صحية'
                      : 'Edit health condition'),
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
                          controller: _code,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: AdminStrings.dataSourceColumnCode(locale),
                            helperText: AdminStrings.catalogCodeFormatHint(
                              locale,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return null;
                            }
                            return hasValidCatalogCodeFormat(value)
                                ? null
                                : AdminStrings.invalidCatalogCodeFormat(locale);
                          },
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _nameAr,
                          decoration: InputDecoration(
                            labelText: AdminStrings.commonArabicName(locale),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? AdminStrings.required(locale)
                              : null,
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _nameEn,
                          decoration: InputDecoration(
                            labelText: AdminStrings.commonEnglishName(locale),
                          ),
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        DropdownButtonFormField<String>(
                          initialValue: _category,
                          decoration: InputDecoration(
                            labelText: locale == AdminLocale.ar
                                ? 'التصنيف'
                                : 'Category',
                          ),
                          items: categories
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(() {
                            _category = value ?? 'other';
                            _dirty = true;
                          }),
                        ),
                        const SizedBox(height: AdminTokens.spacingSm),
                        TextFormField(
                          controller: _description,
                          decoration: InputDecoration(
                            labelText: AdminStrings.commonDescription(locale),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: AdminTokens.spacingXs),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _active,
                          onChanged: (value) => setState(() {
                            _active = value;
                            _dirty = true;
                          }),
                          title: Text(AdminStrings.commonActive(locale)),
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
