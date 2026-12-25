import 'package:flutter/material.dart';

import '../data/food_group_repository.dart';
import '../domain/food_group.dart';

class FoodGroupEditorScreen extends StatefulWidget {
  const FoodGroupEditorScreen({
    required this.repository,
    this.group,
    super.key,
  });

  final FoodGroupRepository repository;
  final FoodGroup? group;

  @override
  State<FoodGroupEditorScreen> createState() => _FoodGroupEditorScreenState();
}

class _FoodGroupEditorScreenState extends State<FoodGroupEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  final _displayOrder = TextEditingController(text: '0');
  bool _isActive = true;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final group = widget.group;
    if (group != null) {
      _code.text = group.groupCode;
      _nameAr.text = group.nameAr;
      _nameEn.text = group.nameEn ?? '';
      _description.text = group.description ?? '';
      _displayOrder.text = group.displayOrder.toString();
      _isActive = group.isActive;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _nameAr.dispose();
    _nameEn.dispose();
    _description.dispose();
    _displayOrder.dispose();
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
      'display_order': int.parse(_displayOrder.text.trim()),
      'is_active': _isActive,
    };
    try {
      if (widget.group == null) {
        await widget.repository.create({
          'group_code': _code.text.trim(),
          ...payload,
        });
      } else {
        await widget.repository.update(widget.group!.foodGroupId, payload);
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
    final editing = widget.group != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit food group' : 'Create food group'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _code,
              enabled: !editing,
              decoration: const InputDecoration(labelText: 'Group code'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            TextFormField(
              controller: _nameAr,
              decoration: const InputDecoration(labelText: 'Arabic name'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            TextFormField(
              controller: _nameEn,
              decoration: const InputDecoration(labelText: 'English name'),
            ),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
            TextFormField(
              controller: _displayOrder,
              decoration: const InputDecoration(labelText: 'Display order'),
              keyboardType: TextInputType.number,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _isActive,
              onChanged: (value) => setState(() => _isActive = value),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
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
    );
  }
}
