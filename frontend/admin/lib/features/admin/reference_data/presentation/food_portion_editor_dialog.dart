import 'package:flutter/material.dart';

import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/food_item_repository.dart';
import '../domain/food_item.dart';
import '../domain/food_item_lookups.dart';
import '../domain/food_portion.dart';

class FoodPortionEditorDialog extends StatefulWidget {
  const FoodPortionEditorDialog({
    required this.foodItem,
    required this.repository,
    required this.lookups,
    this.portion,
    this.onSubmit,
    super.key,
  });

  final FoodItem foodItem;
  final FoodItemRepository repository;
  final FoodItemLookups lookups;
  final FoodPortion? portion;
  final Future<bool> Function(Map<String, Object?> payload)? onSubmit;

  @override
  State<FoodPortionEditorDialog> createState() =>
      _FoodPortionEditorDialogState();
}

class _FoodPortionEditorDialogState extends State<FoodPortionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _labelAr = TextEditingController();
  final _labelEn = TextEditingController();
  final _quantity = TextEditingController();
  final _gramsEquivalent = TextEditingController();
  int? _unitId;
  String _foodState = 'raw';
  bool _isDefault = false;
  bool _saving = false;
  String? _error;

  static const _foodStates = [
    'raw',
    'cooked',
    'dried',
    'frozen',
    'canned',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    final portion = widget.portion;
    if (portion == null) return;
    _labelAr.text = portion.portionLabelAr;
    _labelEn.text = portion.portionLabelEn ?? '';
    _quantity.text = _decimalLabel(portion.portionQuantity);
    _gramsEquivalent.text = _decimalLabel(portion.gramsEquivalent);
    _unitId = portion.unitId;
    _foodState = portion.foodState;
    _isDefault = portion.isDefault;
  }

  @override
  void dispose() {
    _labelAr.dispose();
    _labelEn.dispose();
    _quantity.dispose();
    _gramsEquivalent.dispose();
    super.dispose();
  }

  String _decimalLabel(double value) {
    final text = value.toStringAsFixed(4);
    return text.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String? _validatePositiveDecimal(String? value) {
    final number = double.tryParse(value ?? '');
    if (number == null || number <= 0 || number > 99999999.9999) {
      return 'Enter a positive value.';
    }
    final parts = (value ?? '').split('.');
    final decimalPlaces = parts.length > 1 ? parts[1].length : 0;
    if (decimalPlaces > 4) {
      return 'Use no more than 4 decimal places.';
    }
    final wholeDigits = parts.first.replaceAll('-', '').length;
    if (wholeDigits > 8) return 'Value is too large.';
    return null;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_unitId == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, Object?>{
      'unit_id': _unitId,
      'portion_label_ar': _labelAr.text.trim(),
      'portion_label_en': _labelEn.text.trim().isEmpty
          ? null
          : _labelEn.text.trim(),
      'portion_quantity': double.parse(_quantity.text.trim()),
      'food_state': _foodState,
      'grams_equivalent': double.parse(_gramsEquivalent.text.trim()),
      'is_default': _isDefault,
    };

    try {
      final portion = widget.portion;
      if (widget.onSubmit != null) {
        final staged = await widget.onSubmit!(payload);
        if (staged && mounted) Navigator.of(context).pop(true);
      } else {
        if (portion == null) {
          await widget.repository.createPortion(
            widget.foodItem.foodItemId,
            payload,
          );
        } else {
          await widget.repository.updatePortion(
            widget.foodItem.foodItemId,
            portion.foodPortionId,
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
    final portion = widget.portion;
    return AdminDialog(
      width: 640,
      title: Text(portion == null ? 'Add food portion' : 'Edit food portion'),
      icon: Icons.scale_outlined,
      showCloseButton: true,
      actions: [
        AdminSecondaryButton(
          label: 'Cancel',
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        AdminPrimaryButton(
          label: _saving ? 'Saving...' : 'Save portion',
          icon: Icons.save_outlined,
          onPressed: _saving || widget.lookups.measurementUnits.isEmpty
              ? null
              : _save,
        ),
      ],
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _labelAr,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Arabic portion label',
                  prefixIcon: Icon(Icons.translate),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              TextFormField(
                controller: _labelEn,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'English portion label',
                  prefixIcon: Icon(Icons.language),
                ),
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              DropdownButtonFormField<int>(
                initialValue: _unitId,
                decoration: const InputDecoration(
                  labelText: 'Measurement unit',
                  prefixIcon: Icon(Icons.straighten),
                ),
                items: widget.lookups.measurementUnits
                    .map(
                      (unit) => DropdownMenuItem<int>(
                        value: unit.unitId,
                        child: Text('${unit.nameAr} (${unit.symbol})'),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _unitId = value),
                validator: (value) => value == null ? 'Required' : null,
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              TextFormField(
                controller: _quantity,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Portion quantity',
                  prefixIcon: Icon(Icons.numbers),
                ),
                validator: _validatePositiveDecimal,
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              DropdownButtonFormField<String>(
                initialValue: _foodState,
                decoration: const InputDecoration(
                  labelText: 'Food state',
                  prefixIcon: Icon(Icons.restaurant_outlined),
                ),
                items: _foodStates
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
                controller: _gramsEquivalent,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Grams equivalent',
                  helperText: 'Weight represented by this portion, in grams.',
                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                ),
                validator: _validatePositiveDecimal,
              ),
              const SizedBox(height: AdminTokens.spacingXs),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Default portion'),
                value: _isDefault,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _isDefault = value),
              ),
              if (widget.lookups.measurementUnits.isEmpty) ...[
                const SizedBox(height: AdminTokens.spacingXs),
                const Text('No measurement units are available.'),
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
