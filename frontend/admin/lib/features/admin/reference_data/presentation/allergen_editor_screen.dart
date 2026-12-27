import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/validation/catalog_code.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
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
  bool _dirty = false;
  bool _saving = false;
  String? _error;

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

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
              if (_dirty && !await confirmDiscardChanges(context, locale)) {
                return;
              }
              if (!context.mounted) return;
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/allergens');
              }
            },
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            widget.allergen == null
                ? (locale == AdminLocale.ar
                      ? 'إضافة مسبب حساسية'
                      : 'Create allergen')
                : (locale == AdminLocale.ar
                      ? 'تعديل مسبب حساسية'
                      : 'Edit allergen'),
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
                        TextFormField(
                          controller: _description,
                          decoration: InputDecoration(
                            labelText: AdminStrings.commonDescription(locale),
                          ),
                          maxLines: 4,
                        ),
                        const SizedBox(height: AdminTokens.spacingXs),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _isActive,
                          onChanged: (value) => setState(() {
                            _isActive = value;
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
