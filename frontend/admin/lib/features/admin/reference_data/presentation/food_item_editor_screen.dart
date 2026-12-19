import 'package:flutter/material.dart';

import '../data/food_item_repository.dart';
import '../domain/food_item.dart';
import '../domain/food_item_lookups.dart';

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
  int? _foodGroupId;
  int? _releaseId;
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  bool get _canEdit =>
      widget.item == null || widget.item!.releaseStatus == 'draft';

  @override
  void initState() {
    super.initState();
    _lookups = widget.repository.lookups();
    final item = widget.item;
    if (item != null) {
      _code.text = item.foodCode ?? '';
      _nameAr.text = item.nameAr;
      _nameEn.text = item.nameEn ?? '';
      _description.text = item.description ?? '';
      _foodGroupId = item.foodGroupId;
      _releaseId = item.dataReleaseId;
      _isActive = item.isActive;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _nameAr.dispose();
    _nameEn.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (widget.item == null && _releaseId == null) {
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
      if (widget.item == null) 'data_release_id': _releaseId,
    };

    try {
      if (widget.item == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(widget.item!.foodItemId, payload);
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
    final editing = widget.item != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit food item' : 'Create food item'),
      ),
      body: FutureBuilder<FoodItemLookups>(
        future: _lookups,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildForm(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildForm(FoodItemLookups lookups) {
    final item = widget.item;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (!_canEdit)
            const Text(
              'This item belongs to a non-draft release and is read-only.',
            ),
          TextFormField(
            controller: _code,
            enabled: _canEdit,
            decoration: const InputDecoration(labelText: 'Food code'),
          ),
          TextFormField(
            controller: _nameAr,
            enabled: _canEdit,
            decoration: const InputDecoration(labelText: 'Arabic name'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null,
          ),
          TextFormField(
            controller: _nameEn,
            enabled: _canEdit,
            decoration: const InputDecoration(labelText: 'English name'),
          ),
          DropdownButtonFormField<int?>(
            initialValue: _foodGroupId,
            decoration: const InputDecoration(labelText: 'Food group'),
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
          if (item == null)
            DropdownButtonFormField<int>(
              initialValue: _releaseId,
              decoration: const InputDecoration(
                labelText: 'Draft data release',
              ),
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
              onChanged: (value) => setState(() => _releaseId = value),
            )
          else
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Data release'),
              child: Text('${item.dataReleaseVersion} • ${item.releaseStatus}'),
            ),
          TextFormField(
            controller: _description,
            enabled: _canEdit,
            decoration: const InputDecoration(labelText: 'Description'),
            maxLines: 3,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Active'),
            value: _isActive,
            onChanged: _canEdit
                ? (value) => setState(() => _isActive = value)
                : null,
          ),
          if (item == null && lookups.draftReleases.isEmpty)
            const Text('No draft data releases are available.'),
          const SizedBox(height: 16),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          FilledButton(
            onPressed:
                _saving ||
                    !_canEdit ||
                    lookups.draftReleases.isEmpty && item == null
                ? null
                : _save,
            child: Text(_saving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
    );
  }
}
