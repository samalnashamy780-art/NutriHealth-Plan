import 'package:flutter/material.dart';

import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/food_item_repository.dart';
import '../domain/food_item.dart';
import '../domain/food_nutrient_value.dart';
import '../domain/nutrient.dart';

class FoodNutrientValueEditorDialog extends StatefulWidget {
  const FoodNutrientValueEditorDialog({
    required this.foodItem,
    required this.repository,
    required this.nutrients,
    this.value,
    this.onSubmit,
    super.key,
  });

  final FoodItem foodItem;
  final FoodItemRepository repository;
  final List<Nutrient> nutrients;
  final FoodNutrientValue? value;
  final Future<bool> Function(Map<String, Object?> payload)? onSubmit;

  @override
  State<FoodNutrientValueEditorDialog> createState() =>
      _FoodNutrientValueEditorDialogState();
}

class _FoodNutrientValueEditorDialogState
    extends State<FoodNutrientValueEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _basis = TextEditingController();
  final _qualityNote = TextEditingController();
  int? _nutrientId;
  String _foodState = 'raw';
  bool _saving = false;
  String? _error;

  List<Nutrient> get _nutrients {
    final nutrients = [...widget.nutrients];
    final current = widget.value?.nutrient;
    if (current != null &&
        !nutrients.any(
          (nutrient) => nutrient.nutrientId == current.nutrientId,
        )) {
      nutrients.add(current);
    }
    return nutrients;
  }

  @override
  void initState() {
    super.initState();
    final value = widget.value;
    _nutrientId = value?.nutrientId;
    _foodState = value?.foodState ?? 'raw';
    _amount.text = value?.nutrientAmount ?? '';
    _basis.text = value?.basisG ?? '100';
    _qualityNote.text = value?.qualityNote ?? '';
  }

  @override
  void dispose() {
    _amount.dispose();
    _basis.dispose();
    _qualityNote.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d{1,10}(?:\.\d{1,8})?$').hasMatch(text)) {
      return 'Enter a non-negative value with up to 8 decimal places.';
    }
    final amount = double.tryParse(text);
    if (amount == null || amount < 0 || amount > 9999999999.99999999) {
      return 'Enter a valid nutrient amount.';
    }
    return null;
  }

  String? _validateBasis(String? value) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d{1,7}(?:\.\d{1,3})?$').hasMatch(text)) {
      return 'Enter a positive basis with up to 3 decimal places.';
    }
    final basis = double.tryParse(text);
    if (basis == null || basis <= 0 || basis > 9999999.999) {
      return 'Enter a valid gram basis.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || _nutrientId == null) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final value = widget.value;
    final payload = <String, Object?>{
      if (value == null || _nutrientId != value.nutrientId)
        'nutrient_id': _nutrientId,
      'food_state': _foodState,
      'nutrient_amount': _amount.text.trim(),
      'basis_g': _basis.text.trim(),
      'quality_note': _qualityNote.text.trim().isEmpty
          ? null
          : _qualityNote.text.trim(),
    };

    try {
      if (widget.onSubmit != null) {
        final staged = await widget.onSubmit!(payload);
        if (staged && mounted) Navigator.of(context).pop(true);
      } else {
        if (value == null) {
          await widget.repository.createNutrientValue(
            widget.foodItem.foodItemId,
            payload,
          );
        } else {
          await widget.repository.updateNutrientValue(
            widget.foodItem.foodItemId,
            value.foodNutrientValueId,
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
    final value = widget.value;
    final nutrients = _nutrients;

    return AdminDialog(
      width: 640,
      title: Text(value == null ? 'Add nutrient value' : 'Edit nutrient value'),
      icon: Icons.science_outlined,
      showCloseButton: true,
      actions: [
        AdminSecondaryButton(
          label: 'Cancel',
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        AdminPrimaryButton(
          label: _saving ? 'Saving...' : 'Save value',
          icon: Icons.save_outlined,
          onPressed: _saving || nutrients.isEmpty ? null : _save,
        ),
      ],
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _nutrientId,
                decoration: const InputDecoration(
                  labelText: 'Nutrient',
                  prefixIcon: Icon(Icons.science_outlined),
                ),
                items: nutrients
                    .map(
                      (nutrient) => DropdownMenuItem<int>(
                        value: nutrient.nutrientId,
                        child: Text(
                          '${nutrient.nameAr} (${nutrient.measurementUnit.symbol})'
                          '${nutrient.isActive ? '' : ' • inactive'}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _nutrientId = value),
                validator: (value) => value == null ? 'Required' : null,
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              DropdownButtonFormField<String>(
                initialValue: _foodState,
                decoration: const InputDecoration(
                  labelText: 'Food state',
                  prefixIcon: Icon(Icons.restaurant_outlined),
                ),
                items: FoodNutrientValue.foodStates
                    .map(
                      (state) => DropdownMenuItem<String>(
                        value: state,
                        child: Text(state),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) setState(() => _foodState = value);
                      },
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              TextFormField(
                controller: _amount,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Nutrient amount',
                  helperText: 'Enter 0 only when the measured value is zero.',
                  prefixIcon: Icon(Icons.numbers),
                ),
                validator: _validateAmount,
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              TextFormField(
                controller: _basis,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Basis (g)',
                  helperText: 'Amount is expressed per this many grams.',
                  prefixIcon: Icon(Icons.scale_outlined),
                ),
                validator: _validateBasis,
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              TextFormField(
                controller: _qualityNote,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Quality note',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
                maxLines: 3,
              ),
              if (nutrients.isEmpty) ...[
                const SizedBox(height: AdminTokens.spacingXs),
                const Text('No active nutrients are available.'),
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
