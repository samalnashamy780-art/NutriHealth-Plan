import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../shared/validation/catalog_code.dart';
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
        ),
        title: Text(
          widget.condition == null
              ? 'Create health condition'
              : 'Edit health condition',
        ),
      ),
      body: Center(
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
                    if (value == null || value.trim().isEmpty) return null;
                    return hasValidCatalogCodeFormat(value)
                        ? null
                        : AdminStrings.invalidCatalogCodeFormat(locale);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameAr,
                  decoration: const InputDecoration(labelText: 'Arabic name'),
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameEn,
                  decoration: const InputDecoration(labelText: 'English name'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _category = value ?? 'other'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
                SwitchListTile(
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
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
      ),
    );
  }
}
