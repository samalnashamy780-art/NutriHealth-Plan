import 'package:flutter/material.dart';

import '../data/measurement_unit_repository.dart';

class MeasurementUnitImportScreen extends StatefulWidget {
  const MeasurementUnitImportScreen({required this.repository, super.key});

  final MeasurementUnitRepository repository;

  @override
  State<MeasurementUnitImportScreen> createState() =>
      _MeasurementUnitImportScreenState();
}

class _MeasurementUnitImportScreenState
    extends State<MeasurementUnitImportScreen> {
  final _path = TextEditingController();
  String? _result;
  String? _error;
  bool _importing = false;

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    setState(() {
      _importing = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await widget.repository.importCsv(_path.text.trim());
      if (!mounted) return;
      setState(() {
        _result =
            'Accepted ${result['accepted_rows']}, inserted ${result['inserted_rows']}, updated ${result['updated_rows']}, rejected ${result['rejected_rows']}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _importing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import measurement units')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the local CSV path. Required headers: unit_code,name_ar,name_en,symbol,dimension,factor_to_base,base_unit_code,is_active',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _path,
              decoration: const InputDecoration(labelText: 'CSV file path'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _importing ? null : _import,
              child: Text(_importing ? 'Importing...' : 'Import'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            if (_result != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_result!),
              ),
          ],
        ),
      ),
    );
  }
}
