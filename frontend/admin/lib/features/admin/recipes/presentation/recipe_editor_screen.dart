import 'package:flutter/material.dart';

import '../../../../core/api/api_consumer.dart';
import '../data/recipe_repository.dart';
import '../domain/recipe.dart';

class RecipeEditorScreen extends StatefulWidget {
  const RecipeEditorScreen({
    required this.repository,
    required this.apiConsumer,
    this.recipeId,
    super.key,
  });

  final RecipeRepository repository;
  final ApiConsumer apiConsumer;
  final int? recipeId;

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleAr = TextEditingController();
  final _titleEn = TextEditingController();
  final _servings = TextEditingController(text: '1');
  final _version = TextEditingController(text: '1');
  final _weight = TextEditingController();
  final _preparation = TextEditingController();
  int? _dishId;
  int? _releaseId;
  final List<_IngredientDraft> _ingredients = [];
  bool _saving = false;
  bool _isActive = true;
  bool _loading = true;
  String? _error;

  bool get _editing => widget.recipeId != null;

  @override
  void initState() {
    super.initState();
    _loadExistingRecipe();
  }

  Future<void> _loadExistingRecipe() async {
    if (widget.recipeId == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final response = await widget.apiConsumer.send(
        ApiRequest(path: '/staff/recipes/${widget.recipeId}'),
      );
      if (response.statusCode != 200 ||
          response.body is! Map ||
          (response.body as Map)['data'] is! Map) {
        throw StateError('Recipe request failed: ${response.statusCode}');
      }
      final data = Map<String, dynamic>.from(
        (response.body as Map)['data'] as Map,
      );
      final recipe = Recipe.fromJson(data);
      _dishId = recipe.dishId;
      _releaseId = recipe.dataReleaseId;
      _titleAr.text = recipe.recipeTitleAr;
      _titleEn.text = recipe.recipeTitleEn ?? '';
      _servings.text = recipe.yieldServings.toString();
      _version.text = recipe.versionNo.toString();
      _weight.text = recipe.yieldWeightG?.toString() ?? '';
      _preparation.text = recipe.preparationText ?? '';
      _isActive = recipe.isActive;
      _ingredients
        ..clear()
        ..addAll(
          ((data['ingredients'] as List? ?? const [])).map((item) {
            final ingredient = Map<String, dynamic>.from(item as Map);
            return _IngredientDraft(
              sequenceNo: ingredient['sequence_no'] as int,
              foodItemId: ingredient['food_item_id'] as int?,
              unitId: ingredient['unit_id'] as int?,
              quantity: ingredient['quantity']?.toString() ?? '',
              weightG: ingredient['weight_g']?.toString() ?? '',
              foodState: ingredient['food_state'] as String? ?? 'raw',
              note: ingredient['preparation_note']?.toString() ?? '',
            );
          }),
        );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Map<String, dynamic>> _lookups() async {
    final dishes = await widget.apiConsumer.send(
      const ApiRequest(path: '/staff/reference/dishes?per_page=100'),
    );
    final releases = await widget.apiConsumer.send(
      const ApiRequest(
        path:
            '/staff/governance/data-releases?release_status=draft&per_page=100',
      ),
    );
    final foods = await widget.apiConsumer.send(
      const ApiRequest(path: '/staff/reference/food-items?per_page=100'),
    );
    final units = await widget.apiConsumer.send(
      const ApiRequest(path: '/staff/reference/measurement-units?per_page=100'),
    );
    if (dishes.statusCode != 200 ||
        releases.statusCode != 200 ||
        foods.statusCode != 200 ||
        units.statusCode != 200) {
      throw StateError('Could not load recipe lookups.');
    }
    return {
      'dishes': (dishes.body as Map)['data'] as List,
      'releases': (releases.body as Map)['data'] as List,
      'foods': (foods.body as Map)['data'] as List,
      'units': (units.body as Map)['data'] as List,
    };
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_dishId == null || _releaseId == null) {
      setState(() => _error = 'Select a dish and draft release.');
      return;
    }
    for (final ingredient in _ingredients) {
      if (ingredient.foodItemId == null ||
          ingredient.unitId == null ||
          num.tryParse(ingredient.quantity.text) == null ||
          num.tryParse(ingredient.weightG.text) == null) {
        setState(
          () => _error =
              'Complete food item, unit, quantity, and weight for every ingredient.',
        );
        return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, Object?>{
      'dish_id': _dishId,
      'recipe_title_ar': _titleAr.text.trim(),
      'recipe_title_en': _titleEn.text.trim().isEmpty
          ? null
          : _titleEn.text.trim(),
      'version_no': int.tryParse(_version.text) ?? 1,
      'yield_servings': num.tryParse(_servings.text),
      'yield_weight_g': num.tryParse(_weight.text),
      'preparation_text': _preparation.text.trim().isEmpty
          ? null
          : _preparation.text.trim(),
      'data_release_id': _releaseId,
      'is_active': _isActive,
      'ingredients': _ingredients
          .map(
            (ingredient) => <String, Object?>{
              'sequence_no': ingredient.sequenceNo,
              'food_item_id': ingredient.foodItemId,
              'quantity': num.tryParse(ingredient.quantity.text),
              'unit_id': ingredient.unitId,
              'weight_g': num.tryParse(ingredient.weightG.text),
              'food_state': ingredient.foodState,
              'preparation_note': ingredient.note.text.trim().isEmpty
                  ? null
                  : ingredient.note.text.trim(),
            },
          )
          .toList(),
    };
    if (_editing) {
      payload.remove('dish_id');
      payload.remove('data_release_id');
    }
    try {
      if (_editing) {
        await widget.repository.update(widget.recipeId!, payload);
      } else {
        await widget.repository.create(payload);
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
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(_editing ? 'Edit recipe' : 'Create recipe'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _lookups(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final dishes = snapshot.data!['dishes'] as List;
          final releases = snapshot.data!['releases'] as List;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: _dishId,
                      decoration: const InputDecoration(labelText: 'Dish'),
                      items: dishes.map((d) {
                        final dish = d as Map;
                        return DropdownMenuItem<int>(
                          value: dish['dish_id'] as int,
                          child: Text(dish['name_ar'] as String),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => _dishId = value),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      initialValue: _releaseId,
                      decoration: const InputDecoration(
                        labelText: 'Draft data release',
                      ),
                      items: releases.map((r) {
                        final release = r as Map;
                        return DropdownMenuItem<int>(
                          value: release['data_release_id'] as int,
                          child: Text(release['version_label'] as String),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => _releaseId = value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleAr,
                      decoration: const InputDecoration(
                        labelText: 'Arabic title',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleEn,
                      decoration: const InputDecoration(
                        labelText: 'English title',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _version,
                      decoration: const InputDecoration(labelText: 'Version'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _servings,
                      decoration: const InputDecoration(
                        labelText: 'Yield servings',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _weight,
                      decoration: const InputDecoration(
                        labelText: 'Yield weight (g)',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _preparation,
                      decoration: const InputDecoration(
                        labelText: 'Preparation',
                      ),
                      maxLines: 4,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: _isActive,
                      onChanged: (value) => setState(() => _isActive = value),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Ingredients',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Add ingredient',
                          onPressed: () => setState(() {
                            _ingredients.add(
                              _IngredientDraft(
                                sequenceNo: _ingredients.length + 1,
                              ),
                            );
                          }),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    for (var index = 0; index < _ingredients.length; index++)
                      _ingredientEditor(
                        index,
                        _ingredients[index],
                        snapshot.data!['foods'] as List,
                        snapshot.data!['units'] as List,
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
          );
        },
      ),
    );
  }

  Widget _ingredientEditor(
    int index,
    _IngredientDraft ingredient,
    List<dynamic> foods,
    List<dynamic> units,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Ingredient ${index + 1}')),
                IconButton(
                  tooltip: 'Remove ingredient',
                  onPressed: () => setState(() {
                    _ingredients.removeAt(index);
                    for (var i = 0; i < _ingredients.length; i++) {
                      _ingredients[i].sequenceNo = i + 1;
                    }
                  }),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            DropdownButtonFormField<int>(
              initialValue: ingredient.foodItemId,
              decoration: const InputDecoration(labelText: 'Food item'),
              items: foods.map((food) {
                final item = food as Map;
                return DropdownMenuItem<int>(
                  value: item['food_item_id'] as int,
                  child: Text(item['name_ar'] as String),
                );
              }).toList(),
              onChanged: (value) =>
                  setState(() => ingredient.foodItemId = value),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: ingredient.unitId,
              decoration: const InputDecoration(labelText: 'Unit'),
              items: units.map((unit) {
                final item = unit as Map;
                return DropdownMenuItem<int>(
                  value: item['unit_id'] as int,
                  child: Text(item['unit_code'] as String),
                );
              }).toList(),
              onChanged: (value) => setState(() => ingredient.unitId = value),
            ),
            TextFormField(
              controller: ingredient.quantity,
              decoration: const InputDecoration(labelText: 'Quantity'),
              keyboardType: TextInputType.number,
            ),
            TextFormField(
              controller: ingredient.weightG,
              decoration: const InputDecoration(labelText: 'Weight g'),
              keyboardType: TextInputType.number,
            ),
            DropdownButtonFormField<String>(
              initialValue: ingredient.foodState,
              decoration: const InputDecoration(labelText: 'Food state'),
              items: const [
                DropdownMenuItem(value: 'raw', child: Text('Raw')),
                DropdownMenuItem(value: 'cooked', child: Text('Cooked')),
                DropdownMenuItem(value: 'dried', child: Text('Dried')),
                DropdownMenuItem(value: 'frozen', child: Text('Frozen')),
                DropdownMenuItem(value: 'canned', child: Text('Canned')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (value) =>
                  setState(() => ingredient.foodState = value ?? 'raw'),
            ),
            TextFormField(
              controller: ingredient.note,
              decoration: const InputDecoration(labelText: 'Preparation note'),
            ),
          ],
        ),
      ),
    );
  }
}

class _IngredientDraft {
  _IngredientDraft({
    required this.sequenceNo,
    this.foodItemId,
    this.unitId,
    String quantity = '1',
    String weightG = '100',
    this.foodState = 'raw',
    String note = '',
  })  : quantity = TextEditingController(text: quantity),
        weightG = TextEditingController(text: weightG),
        note = TextEditingController(text: note);

  int sequenceNo;
  int? foodItemId;
  int? unitId;
  final TextEditingController quantity;
  final TextEditingController weightG;
  String foodState;
  final TextEditingController note;
}
