import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
import '../data/dish_repository.dart';
import '../domain/dish.dart';

class DishEditorScreen extends StatefulWidget {
  const DishEditorScreen({required this.repository, this.dish, super.key});

  final DishRepository repository;
  final Dish? dish;

  @override
  State<DishEditorScreen> createState() => _DishEditorScreenState();
}

class _DishEditorScreenState extends State<DishEditorScreen> {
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
    final dish = widget.dish;
    if (dish != null) {
      _code.text = dish.dishCode ?? '';
      _nameAr.text = dish.nameAr;
      _nameEn.text = dish.nameEn ?? '';
      _description.text = dish.description ?? '';
      _isActive = dish.isActive;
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
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'is_active': _isActive,
    };
    try {
      if (widget.dish == null) {
        await widget.repository.create({
          'dish_code': _code.text.trim().isEmpty ? null : _code.text.trim(),
          ...payload,
        });
      } else {
        await widget.repository.update(widget.dish!.dishId, payload);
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
    final editing = widget.dish != null;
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
                ? (locale == AdminLocale.ar ? 'تعديل طبق' : 'Edit dish')
                : (locale == AdminLocale.ar ? 'إضافة طبق' : 'Create dish'),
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
                          enabled: !editing,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: locale == AdminLocale.ar
                                ? 'رمز الطبق'
                                : 'Dish code',
                          ),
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
                          maxLines: 3,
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
