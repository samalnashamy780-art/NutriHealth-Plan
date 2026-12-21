import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../shared/validation/catalog_code.dart';
import '../data/allergen_repository.dart';
import '../domain/allergen.dart';

class AllergenEditorScreen extends StatefulWidget {
  const AllergenEditorScreen({
    required this.repository,
    this.allergen,
    super.key,
  });

  final AllergenRepository repository;
  final Allergen? allergen;

  @override
  State<AllergenEditorScreen> createState() => _AllergenEditorScreenState();
}

class _AllergenEditorScreenState extends State<AllergenEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final allergen = widget.allergen;
    if (allergen != null) {
      _code.text = allergen.allergenCode ?? '';
      _nameAr.text = allergen.nameAr;
      _nameEn.text = allergen.nameEn ?? '';
      _description.text = allergen.description ?? '';
      _isActive = allergen.isActive;
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, Object?>{
      if (_code.text.trim().isNotEmpty) 'allergen_code': _code.text.trim(),
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'is_active': _isActive,
    };
    try {
      if (widget.allergen == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(widget.allergen!.allergenId, payload);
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
          tooltip: 'Back',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/allergens');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          widget.allergen == null ? 'Create allergen' : 'Edit allergen',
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
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 4,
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
      ),
    );
  }
}
