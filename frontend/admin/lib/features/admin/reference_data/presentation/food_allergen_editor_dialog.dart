import 'package:flutter/material.dart';

import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/food_item_repository.dart';
import '../domain/allergen.dart';
import '../domain/food_allergen_link.dart';
import '../domain/food_item.dart';

class FoodAllergenEditorDialog extends StatefulWidget {
  const FoodAllergenEditorDialog({
    required this.foodItem,
    required this.repository,
    required this.allergens,
    this.link,
    this.onSubmit,
    super.key,
  });

  final FoodItem foodItem;
  final FoodItemRepository repository;
  final List<Allergen> allergens;
  final FoodAllergenLink? link;
  final Future<bool> Function(Map<String, Object?> payload)? onSubmit;

  @override
  State<FoodAllergenEditorDialog> createState() =>
      _FoodAllergenEditorDialogState();
}

class _FoodAllergenEditorDialogState extends State<FoodAllergenEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  int? _allergenId;
  String _presenceType = 'contains';
  bool _saving = false;
  String? _error;

  List<Allergen> get _allergens {
    final allergens = [...widget.allergens];
    final current = widget.link?.allergen;
    if (current != null &&
        !allergens.any(
          (allergen) => allergen.allergenId == current.allergenId,
        )) {
      allergens.add(current);
    }
    return allergens;
  }

  @override
  void initState() {
    super.initState();
    _allergenId = widget.link?.allergenId;
    _presenceType = widget.link?.presenceType ?? 'contains';
    _notes.text = widget.link?.notes ?? '';
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || _allergenId == null) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final link = widget.link;
    final payload = <String, Object?>{
      'allergen_id': _allergenId,
      'presence_type': _presenceType,
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    };

    try {
      if (widget.onSubmit != null) {
        final staged = await widget.onSubmit!(payload);
        if (staged && mounted) Navigator.of(context).pop(true);
      } else {
        if (link == null) {
          await widget.repository.createAllergenLink(
            widget.foodItem.foodItemId,
            payload,
          );
        } else {
          await widget.repository.updateAllergenLink(
            widget.foodItem.foodItemId,
            link.foodAllergenId,
            payload,
          );
        }
        if (mounted) Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final link = widget.link;
    final allergens = _allergens;

    return AdminDialog(
      width: 640,
      title: Text(
        link == null ? 'Add allergen information' : 'Edit allergen information',
      ),
      icon: Icons.warning_amber_outlined,
      showCloseButton: true,
      actions: [
        AdminSecondaryButton(
          label: 'Cancel',
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        AdminPrimaryButton(
          label: _saving ? 'Saving...' : 'Save allergen',
          icon: Icons.save_outlined,
          onPressed: _saving || allergens.isEmpty ? null : _save,
        ),
      ],
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _allergenId,
                decoration: const InputDecoration(
                  labelText: 'Allergen',
                  prefixIcon: Icon(Icons.warning_amber_outlined),
                ),
                items: allergens
                    .map(
                      (allergen) => DropdownMenuItem<int>(
                        value: allergen.allergenId,
                        child: Text(
                          '${allergen.nameAr}${allergen.isActive ? '' : ' • inactive'}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _allergenId = value),
                validator: (value) => value == null ? 'Required' : null,
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              DropdownButtonFormField<String>(
                initialValue: _presenceType,
                decoration: const InputDecoration(
                  labelText: 'Presence type',
                  prefixIcon: Icon(Icons.fact_check_outlined),
                ),
                items: FoodAllergenLink.presenceTypes
                    .map(
                      (type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _presenceType = value);
                        }
                      },
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              TextFormField(
                controller: _notes,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
                maxLines: 3,
                maxLength: 16000,
              ),
              if (allergens.isEmpty) ...[
                const SizedBox(height: AdminTokens.spacingXs),
                const Text('No active allergens are available.'),
              ],
              if (_error != null) ...[
                const SizedBox(height: AdminTokens.spacingXs),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
