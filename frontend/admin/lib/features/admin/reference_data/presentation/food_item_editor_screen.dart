import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
import '../domain/allergen.dart';
import '../domain/food_allergen_link.dart';
import '../data/food_item_repository.dart';
import '../domain/food_item.dart';
import '../domain/food_item_lookups.dart';
import '../domain/food_nutrient_value.dart';
import '../domain/food_portion.dart';
import '../domain/nutrient.dart';
import 'food_nutrient_value_editor_dialog.dart';
import 'food_allergen_editor_dialog.dart';
import 'food_portion_editor_dialog.dart';

class FoodItemEditorScreen extends StatefulWidget {
  const FoodItemEditorScreen({required this.repository, this.item, super.key});

  final FoodItemRepository repository;
  final FoodItem? item;

  @override
  State<FoodItemEditorScreen> createState() => _FoodItemEditorScreenState();
}

class _FoodItemEditorScreenState extends State<FoodItemEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  late final Future<FoodItemLookups> _lookups;
  Future<List<FoodPortion>>? _portions;
  Future<List<FoodNutrientValue>>? _nutrientValues;
  Future<List<Nutrient>>? _availableNutrients;
  Future<List<FoodAllergenLink>>? _allergenLinks;
  Future<List<Allergen>>? _availableAllergens;
  int? _foodGroupId;
  int? _releaseId;
  FoodItem? _currentItem;
  bool _isActive = true;
  bool _dirty = false;
  bool _saving = false;

  bool get _hasUnsavedChanges =>
      _dirty ||
      _pendingDeletedPortions.isNotEmpty ||
      _pendingDeletedNutrientValues.isNotEmpty ||
      _pendingDeletedAllergens.isNotEmpty ||
      _pendingPortionCreates.isNotEmpty ||
      _pendingPortionUpdates.isNotEmpty ||
      _pendingNutrientCreates.isNotEmpty ||
      _pendingNutrientUpdates.isNotEmpty ||
      _pendingAllergenCreates.isNotEmpty ||
      _pendingAllergenUpdates.isNotEmpty;

  void _markDirty() {
    if (!_dirty) {
      setState(() => _dirty = true);
    }
  }
  String? _error;
  String? _portionError;
  String? _allergenError;
  final Set<int> _pendingDeletedPortions = {};
  final Set<int> _pendingDeletedNutrientValues = {};
  final Set<int> _pendingDeletedAllergens = {};
  final List<Map<String, Object?>> _pendingPortionCreates = [];
  final Map<int, Map<String, Object?>> _pendingPortionUpdates = {};
  final List<Map<String, Object?>> _pendingNutrientCreates = [];
  final Map<int, Map<String, Object?>> _pendingNutrientUpdates = {};
  final List<Map<String, Object?>> _pendingAllergenCreates = [];
  final Map<int, Map<String, Object?>> _pendingAllergenUpdates = {};

  bool get _canEdit =>
      _currentItem == null || _currentItem!.releaseStatus == 'draft';

  @override
  void initState() {
    super.initState();
    _lookups = widget.repository.lookups();
    _lookups.then((lookups) {
      if (!mounted || widget.item != null) return;
      if (lookups.draftReleases.length == 1 && _releaseId == null) {
        setState(() => _releaseId = lookups.draftReleases.single.dataReleaseId);
      }
    });
    final item = widget.item;
    _currentItem = item;
    _portions = item == null
        ? null
        : widget.repository.portions(item.foodItemId);
    if (item != null) {
      _nutrientValues = widget.repository.nutrientValues(item.foodItemId);
      _availableNutrients = widget.repository.activeNutrients();
      _allergenLinks = widget.repository.allergenLinks(item.foodItemId);
      _availableAllergens = widget.repository.activeAllergens();
    }
    if (item != null) {
      _code.text = item.foodCode ?? '';
      _nameAr.text = item.nameAr;
      _nameEn.text = item.nameEn ?? '';
      _description.text = item.description ?? '';
      _foodGroupId = item.foodGroupId;
      _releaseId = item.dataReleaseId;
      _isActive = item.isActive;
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
    if (_currentItem == null && _releaseId == null) {
      setState(() => _error = 'Select a draft data release.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, Object?>{
      'food_code': _code.text.trim().isEmpty ? null : _code.text.trim(),
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'food_group_id': _foodGroupId,
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'is_active': _isActive,
      if (_currentItem == null) 'data_release_id': _releaseId,
    };

    try {
      if (_currentItem == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(_currentItem!.foodItemId, payload);
        await _applyPendingNestedDeletes(_currentItem!.foodItemId);
        await _applyPendingNestedWrites(_currentItem!.foodItemId);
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

  Future<void> _applyPendingNestedDeletes(int foodItemId) async {
    for (final portionId in _pendingDeletedPortions) {
      await widget.repository.deletePortion(foodItemId, portionId);
    }
    for (final valueId in _pendingDeletedNutrientValues) {
      await widget.repository.deleteNutrientValue(foodItemId, valueId);
    }
    for (final allergenId in _pendingDeletedAllergens) {
      await widget.repository.deleteAllergenLink(foodItemId, allergenId);
    }
    _pendingDeletedPortions.clear();
    _pendingDeletedNutrientValues.clear();
    _pendingDeletedAllergens.clear();
  }

  Future<void> _applyPendingNestedWrites(int foodItemId) async {
    for (final payload in _pendingPortionCreates) {
      await widget.repository.createPortion(foodItemId, payload);
    }
    for (final entry in _pendingPortionUpdates.entries) {
      await widget.repository.updatePortion(foodItemId, entry.key, entry.value);
    }
    for (final payload in _pendingNutrientCreates) {
      await widget.repository.createNutrientValue(foodItemId, payload);
    }
    for (final entry in _pendingNutrientUpdates.entries) {
      await widget.repository.updateNutrientValue(foodItemId, entry.key, entry.value);
    }
    for (final payload in _pendingAllergenCreates) {
      await widget.repository.createAllergenLink(foodItemId, payload);
    }
    for (final entry in _pendingAllergenUpdates.entries) {
      await widget.repository.updateAllergenLink(foodItemId, entry.key, entry.value);
    }
    _pendingPortionCreates.clear();
    _pendingPortionUpdates.clear();
    _pendingNutrientCreates.clear();
    _pendingNutrientUpdates.clear();
    _pendingAllergenCreates.clear();
    _pendingAllergenUpdates.clear();
  }

  Future<void> _saveAndContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_releaseId == null) {
      setState(() => _error = 'Select a draft data release.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, Object?>{
      'food_code': _code.text.trim().isEmpty ? null : _code.text.trim(),
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'food_group_id': _foodGroupId,
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'is_active': _isActive,
      'data_release_id': _releaseId,
    };
    try {
      final created = await widget.repository.create(payload);
      if (!mounted) return;
      setState(() {
        _currentItem = created;
        _portions = widget.repository.portions(created.foodItemId);
        _nutrientValues = widget.repository.nutrientValues(created.foodItemId);
        _availableNutrients = widget.repository.activeNutrients();
        _allergenLinks = widget.repository.allergenLinks(created.foodItemId);
        _availableAllergens = widget.repository.activeAllergens();
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = _currentItem != null;
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    return UnsavedChangesPopScope(
      hasUnsavedChanges: _canEdit && _hasUnsavedChanges,
      isBusy: _saving,
      child: Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit food item' : 'Create food item'),
      ),
      body: FutureBuilder<FoodItemLookups>(
        future: _lookups,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildLoadError(context, snapshot.error!);
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildForm(snapshot.data!, locale);
        },
      ),
    ),
    );
  }

  Widget _buildLoadError(BuildContext context, Object error) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(AdminTokens.spacingMd),
          child: AdminSurfaceCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AdminStatusBadge(
                  label: 'Could not load editor data',
                  icon: Icons.error_outline,
                  tone: AdminStatusTone.error,
                ),
                const SizedBox(height: AdminTokens.spacingMd),
                Text(error.toString()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPortionEditor(
    FoodItem item,
    FoodItemLookups lookups, {
    FoodPortion? portion,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => FoodPortionEditorDialog(
        foodItem: item,
        repository: widget.repository,
        lookups: lookups,
        portion: portion,
        onSubmit: (payload) async {
          setState(() {
            if (portion == null) {
              _pendingPortionCreates.add(payload);
            } else {
              _pendingPortionUpdates[portion.foodPortionId] = payload;
            }
          });
          return true;
        },
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _portions = widget.repository.portions(item.foodItemId);
      });
    }
  }

  Future<void> _setDefaultPortion(FoodItem item, FoodPortion portion) async {
    setState(() => _portionError = null);
    setState(() {
      for (final entry in _pendingPortionUpdates.entries) {
        if (entry.value['is_default'] == true) {
          _pendingPortionUpdates[entry.key] = {
            ...entry.value,
            'is_default': false,
          };
        }
      }
      _pendingPortionUpdates[portion.foodPortionId] = {
        ..._pendingPortionUpdates[portion.foodPortionId] ?? const {},
        'is_default': true,
      };
    });
  }

  Future<void> _openNutrientValueEditor(
    FoodItem item,
    List<Nutrient> nutrients, {
    FoodNutrientValue? value,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => FoodNutrientValueEditorDialog(
        foodItem: item,
        repository: widget.repository,
        nutrients: nutrients,
        value: value,
        onSubmit: (payload) async {
          setState(() {
            if (value == null) {
              _pendingNutrientCreates.add(payload);
            } else {
              _pendingNutrientUpdates[value.foodNutrientValueId] = payload;
            }
          });
          return true;
        },
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _nutrientValues = widget.repository.nutrientValues(item.foodItemId);
      });
    }
  }

  Future<void> _openAllergenEditor(
    FoodItem item,
    List<Allergen> allergens, {
    FoodAllergenLink? link,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => FoodAllergenEditorDialog(
        foodItem: item,
        repository: widget.repository,
        allergens: allergens,
        link: link,
        onSubmit: (payload) async {
          setState(() {
            if (link == null) {
              _pendingAllergenCreates.add(payload);
            } else {
              _pendingAllergenUpdates[link.foodAllergenId] = payload;
            }
          });
          return true;
        },
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _allergenLinks = widget.repository.allergenLinks(item.foodItemId);
        _allergenError = null;
      });
    }
  }

  Future<void> _deleteAllergenLink(FoodItem item, FoodAllergenLink link) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove allergen information?'),
        content: const Text(
          'This removes the link from the draft release and records the change in audit history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _allergenError = null;
      _pendingDeletedAllergens.add(link.foodAllergenId);
    });
  }

  Widget _buildNutrientValues(FoodItem item) {
    return FutureBuilder<List<Nutrient>>(
      future: _availableNutrients,
      builder: (context, nutrientSnapshot) {
        final nutrients = nutrientSnapshot.data ?? const <Nutrient>[];
        return FutureBuilder<List<FoodNutrientValue>>(
          future: _nutrientValues,
          builder: (context, valueSnapshot) {
            final visibleValues =
                (valueSnapshot.data ?? const <FoodNutrientValue>[]).where(
                  (value) => !_pendingDeletedNutrientValues.contains(
                    value.foodNutrientValueId,
                  ),
                ).toList();
            return AdminSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminSectionHeader(
                    title: 'Nutrient values',
                    action: _canEdit
                        ? AdminSecondaryButton(
                            label: 'Add value',
                            icon: Icons.add,
                            onPressed: nutrients.isEmpty
                                ? null
                                : () =>
                                      _openNutrientValueEditor(item, nutrients),
                          )
                        : null,
                  ),
                  if (valueSnapshot.connectionState != ConnectionState.done ||
                      nutrientSnapshot.connectionState !=
                          ConnectionState.done) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    const Center(child: CircularProgressIndicator()),
                  ] else if (valueSnapshot.hasError) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    Text(
                      valueSnapshot.error.toString(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ] else if (nutrientSnapshot.hasError) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    Text(
                      nutrientSnapshot.error.toString(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ] else if (visibleValues.isEmpty) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    const Text('No nutrient values recorded.'),
                  ] else ...[
                    const SizedBox(height: AdminTokens.spacingSm),
                    ...visibleValues.asMap().entries.map((entry) {
                      final index = entry.key;
                      final value = entry.value;
                      return Column(
                        children: [
                          if (index > 0)
                            const Divider(height: AdminTokens.spacingLg),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      value.nutrient.nameAr,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    const SizedBox(
                                      height: AdminTokens.spacingXxs,
                                    ),
                                    Text(
                                      '${value.nutrientAmount} '
                                      '${value.nutrient.measurementUnit.symbol} '
                                      'per ${value.basisG} g • '
                                      '${value.foodState} • '
                                      '${value.dataSourceName} '
                                      '(${value.dataReleaseVersion})',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    if (value.qualityNote != null &&
                                        value.qualityNote!.isNotEmpty) ...[
                                      const SizedBox(
                                        height: AdminTokens.spacingXxs,
                                      ),
                                      Text(
                                        value.qualityNote!,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (_canEdit)
                                IconButton(
                                  tooltip: 'Edit nutrient value',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _openNutrientValueEditor(
                                    item,
                                    nutrients,
                                    value: value,
                                  ),
                                ),
                              if (_canEdit)
                                IconButton(
                                  tooltip: 'Delete nutrient value',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () =>
                                      _deleteNutrientValue(item, value),
                                ),
                            ],
                          ),
                        ],
                      );
                    }),
                  ],
                  if (nutrientSnapshot.connectionState ==
                          ConnectionState.done &&
                      !nutrientSnapshot.hasError &&
                      nutrients.isEmpty) ...[
                    const SizedBox(height: AdminTokens.spacingSm),
                    const Text('No active nutrients are available.'),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _deleteNutrientValue(
    FoodItem item,
    FoodNutrientValue value,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete nutrient value?'),
        content: const Text(
          'This removes the nutrient value from the draft release and records the change.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(
      () => _pendingDeletedNutrientValues.add(value.foodNutrientValueId),
    );
  }

  Widget _buildAllergenLinks(FoodItem item) {
    return FutureBuilder<List<Allergen>>(
      future: _availableAllergens,
      builder: (context, allergenSnapshot) {
        final allergens = allergenSnapshot.data ?? const <Allergen>[];
        return FutureBuilder<List<FoodAllergenLink>>(
          future: _allergenLinks,
          builder: (context, linkSnapshot) {
            final visibleLinks =
                (linkSnapshot.data ?? const <FoodAllergenLink>[]).where(
                  (link) => !_pendingDeletedAllergens.contains(
                    link.foodAllergenId,
                  ),
                ).toList();
            return AdminSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminSectionHeader(
                    title: 'Allergen information',
                    action: _canEdit
                        ? AdminSecondaryButton(
                            label: 'Add allergen',
                            icon: Icons.add,
                            onPressed:
                                allergenSnapshot.connectionState ==
                                        ConnectionState.done &&
                                    allergens.isNotEmpty
                                ? () => _openAllergenEditor(item, allergens)
                                : null,
                          )
                        : null,
                  ),
                  const SizedBox(height: AdminTokens.spacingXs),
                  const Text(
                    'No recorded link means unknown; it does not mean allergen-free.',
                  ),
                  if (linkSnapshot.connectionState != ConnectionState.done ||
                      allergenSnapshot.connectionState !=
                          ConnectionState.done) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    const Center(child: CircularProgressIndicator()),
                  ] else if (linkSnapshot.hasError) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    Text(
                      linkSnapshot.error.toString(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ] else if (allergenSnapshot.hasError) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    Text(
                      allergenSnapshot.error.toString(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ] else if (visibleLinks.isEmpty) ...[
                    const SizedBox(height: AdminTokens.spacingMd),
                    const Text('No allergen information recorded.'),
                  ] else ...[
                    const SizedBox(height: AdminTokens.spacingSm),
                    ...visibleLinks.asMap().entries.map((entry) {
                      final index = entry.key;
                      final link = entry.value;
                      return Column(
                        children: [
                          if (index > 0)
                            const Divider(height: AdminTokens.spacingLg),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      link.allergen.nameAr,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    const SizedBox(
                                      height: AdminTokens.spacingXxs,
                                    ),
                                    Text(
                                      '${link.presenceType} • '
                                      '${link.dataSourceName} '
                                      '(${link.dataReleaseVersion})',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    if (link.notes != null &&
                                        link.notes!.isNotEmpty) ...[
                                      const SizedBox(
                                        height: AdminTokens.spacingXxs,
                                      ),
                                      Text(
                                        link.notes!,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (_canEdit) ...[
                                IconButton(
                                  tooltip: 'Edit allergen information',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _openAllergenEditor(
                                    item,
                                    allergens,
                                    link: link,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove allergen information',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () =>
                                      _deleteAllergenLink(item, link),
                                ),
                              ],
                            ],
                          ),
                        ],
                      );
                    }),
                  ],
                  if (allergenSnapshot.connectionState ==
                          ConnectionState.done &&
                      !allergenSnapshot.hasError &&
                      allergens.isEmpty) ...[
                    const SizedBox(height: AdminTokens.spacingSm),
                    const Text('No active allergens are available.'),
                  ],
                  if (_allergenError != null) ...[
                    const SizedBox(height: AdminTokens.spacingSm),
                    Text(
                      _allergenError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPortions(FoodItem item, FoodItemLookups lookups) {
    return FutureBuilder<List<FoodPortion>>(
      future: _portions,
      builder: (context, snapshot) {
        final visiblePortions =
            (snapshot.data ?? const <FoodPortion>[]).where(
              (portion) =>
                  !_pendingDeletedPortions.contains(portion.foodPortionId),
            ).toList();
        return AdminSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminSectionHeader(
                title: 'Food portions',
                action: _canEdit
                    ? AdminSecondaryButton(
                        label: 'Add portion',
                        icon: Icons.add,
                        onPressed: lookups.measurementUnits.isEmpty
                            ? null
                            : () => _openPortionEditor(item, lookups),
                      )
                    : null,
              ),
              if (snapshot.connectionState != ConnectionState.done) ...[
                const SizedBox(height: AdminTokens.spacingMd),
                const Center(child: CircularProgressIndicator()),
              ] else if (snapshot.hasError) ...[
                const SizedBox(height: AdminTokens.spacingMd),
                Text(
                  snapshot.error.toString(),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ] else if (visiblePortions.isEmpty) ...[
                const SizedBox(height: AdminTokens.spacingMd),
                const Text('No portions recorded.'),
              ] else ...[
                const SizedBox(height: AdminTokens.spacingSm),
                ...visiblePortions.asMap().entries.map((entry) {
                  final index = entry.key;
                  final portion = entry.value;
                  return Column(
                    children: [
                      if (index > 0)
                        const Divider(height: AdminTokens.spacingLg),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  portion.portionLabelAr,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: AdminTokens.spacingXxs),
                                Text(
                                  '${portion.portionQuantity} '
                                  '${portion.measurementUnit.symbol} • '
                                  '${portion.foodState} • '
                                  '${portion.gramsEquivalent} g',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (portion.isDefault) ...[
                                  const SizedBox(height: AdminTokens.spacingXs),
                                  const AdminStatusBadge(
                                    label: 'Default',
                                    icon: Icons.star_outline,
                                    tone: AdminStatusTone.success,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (_canEdit && !portion.isDefault)
                            IconButton(
                              tooltip: 'Set as default',
                              icon: const Icon(Icons.star_outline),
                              onPressed: () =>
                                  _setDefaultPortion(item, portion),
                            ),
                          if (_canEdit)
                            IconButton(
                              tooltip: 'Edit portion',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openPortionEditor(
                                item,
                                lookups,
                                portion: portion,
                              ),
                            ),
                          if (_canEdit)
                            IconButton(
                              tooltip: 'Delete portion',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deletePortion(item, portion),
                            ),
                        ],
                      ),
                    ],
                  );
                }),
              ],
              if (lookups.measurementUnits.isEmpty) ...[
                const SizedBox(height: AdminTokens.spacingSm),
                const Text('No measurement units are available.'),
              ],
              if (_portionError != null) ...[
                const SizedBox(height: AdminTokens.spacingSm),
                Text(
                  _portionError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _deletePortion(
    FoodItem item,
    FoodPortion portion,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete food portion?'),
        content: const Text(
          'This removes the portion from the draft release and records the change.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _portionError = null;
      _pendingDeletedPortions.add(portion.foodPortionId);
    });
  }

  Widget _buildForm(FoodItemLookups lookups, AdminLocale locale) {
    final item = _currentItem;
    final compact = AdminTokens.isCompact(context);
    final sectionGap = compact ? AdminTokens.spacingMd : AdminTokens.spacingLg;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.all(sectionGap),
            children: [
              if (!_canEdit) ...[
                AdminSurfaceCard(
                  child: Wrap(
                    spacing: AdminTokens.spacingSm,
                    runSpacing: AdminTokens.spacingXs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const AdminStatusBadge(
                        label: 'Read only',
                        icon: Icons.lock_outline,
                        tone: AdminStatusTone.warning,
                      ),
                      Text(
                        'This item belongs to a non-draft release and is read-only.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: sectionGap),
              ],
              AdminSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminSectionHeader(title: 'Food item details'),
                    const SizedBox(height: AdminTokens.spacingSm),
                    TextFormField(
                      controller: _code,
                      enabled: _canEdit,
                      decoration: const InputDecoration(
                        labelText: 'Food code',
                        prefixIcon: Icon(Icons.qr_code_2),
                      ),
                    ),
                    const SizedBox(height: AdminTokens.spacingSm),
                    TextFormField(
                      controller: _nameAr,
                      enabled: _canEdit,
                      decoration: const InputDecoration(
                        labelText: 'Arabic name',
                        prefixIcon: Icon(Icons.translate),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Required'
                          : null,
                    ),
                    const SizedBox(height: AdminTokens.spacingSm),
                    TextFormField(
                      controller: _nameEn,
                      enabled: _canEdit,
                      decoration: const InputDecoration(
                        labelText: 'English name',
                        prefixIcon: Icon(Icons.language),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: sectionGap),
              AdminSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminSectionHeader(
                      title: 'Classification and release',
                    ),
                    const SizedBox(height: AdminTokens.spacingSm),
                    DropdownButtonFormField<int?>(
                      initialValue: _foodGroupId,
                      decoration: const InputDecoration(
                        labelText: 'Food group',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Unassigned'),
                        ),
                        ...lookups.foodGroups.map(
                          (group) => DropdownMenuItem<int?>(
                            value: group.foodGroupId,
                            child: Text(group.nameAr),
                          ),
                        ),
                      ],
                      onChanged: _canEdit
                          ? (value) => setState(() => _foodGroupId = value)
                          : null,
                    ),
                    const SizedBox(height: AdminTokens.spacingSm),
                    if (item == null)
                      DropdownButtonFormField<int>(
                        initialValue: _releaseId,
                        decoration: const InputDecoration(
                          labelText: 'Draft data release',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        hint: lookups.draftReleases.isEmpty
                            ? const Text('No draft data releases')
                            : null,
                        items: lookups.draftReleases
                            .map(
                              (release) => DropdownMenuItem<int>(
                                value: release.dataReleaseId,
                                child: Text(
                                  '${release.sourceName} • ${release.versionLabel}',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: lookups.draftReleases.isEmpty
                            ? null
                            : (value) => setState(() => _releaseId = value),
                        validator: (value) => value == null
                            ? 'Select a draft data release.'
                            : null,
                      )
                    else
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Data release',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        child: Text(
                          '${item.dataReleaseVersion} • ${item.releaseStatus}',
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: sectionGap),
              AdminSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminSectionHeader(title: 'Additional information'),
                    const SizedBox(height: AdminTokens.spacingSm),
                    TextFormField(
                      controller: _description,
                      enabled: _canEdit,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: AdminTokens.spacingXs),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: _isActive,
                      onChanged: _canEdit
                          ? (value) => setState(() => _isActive = value)
                          : null,
                    ),
                  ],
                ),
              ),
              if (item == null) ...[
                SizedBox(height: sectionGap),
                Align(
                  alignment: Alignment.centerRight,
                  child: AdminSecondaryButton(
                    label: _saving ? 'Saving...' : 'Save & add details',
                    icon: Icons.save_outlined,
                    onPressed: _saving ? null : _saveAndContinue,
                  ),
                ),
              ],
              if (item != null) ...[
                SizedBox(height: sectionGap),
                _buildPortions(item, lookups),
                SizedBox(height: sectionGap),
                _buildNutrientValues(item),
                SizedBox(height: sectionGap),
                _buildAllergenLinks(item),
              ] else ...[
                SizedBox(height: sectionGap),
                const AdminSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AdminSectionHeader(title: 'Food portions'),
                      Text('Save the food item first, then manage portions.'),
                      SizedBox(height: AdminTokens.spacingSm),
                      AdminSectionHeader(title: 'Nutrient values'),
                      Text('Save the food item first, then manage nutrient values.'),
                      SizedBox(height: AdminTokens.spacingSm),
                      AdminSectionHeader(title: 'Allergen information'),
                      Text('Save the food item first, then manage allergen information.'),
                    ],
                  ),
                ),
              ],
              if (item == null && lookups.draftReleases.isEmpty) ...[
                SizedBox(height: sectionGap),
                const AdminSurfaceCard(
                  child: Wrap(
                    spacing: AdminTokens.spacingSm,
                    runSpacing: AdminTokens.spacingXs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AdminStatusBadge(
                        label: 'Unavailable',
                        icon: Icons.info_outline,
                        tone: AdminStatusTone.warning,
                      ),
                      Text('No draft data releases are available.'),
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                SizedBox(height: sectionGap),
                AdminSurfaceCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: AdminTokens.spacingSm),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: sectionGap),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final navigator = Navigator.of(context);
                            if (_hasUnsavedChanges &&
                                _canEdit &&
                                !await confirmDiscardChanges(context, locale)) {
                              return;
                            }
                            if (!mounted) return;
                            navigator.pop();
                          },
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AdminTokens.spacingSm),
                  AdminPrimaryButton(
                    label: _saving ? 'Saving...' : 'Save',
                    icon: Icons.save_outlined,
                    onPressed:
                        _saving ||
                            !_canEdit ||
                            (lookups.draftReleases.isEmpty && item == null)
                        ? null
                        : _save,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
