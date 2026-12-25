import 'package:flutter/material.dart';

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
  bool _saving = false;
  String? _error;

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
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit dish' : 'Create dish')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _code,
              enabled: !editing,
              decoration: const InputDecoration(labelText: 'Dish code'),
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
