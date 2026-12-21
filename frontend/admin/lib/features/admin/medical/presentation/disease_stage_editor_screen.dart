import 'package:flutter/material.dart';

import '../../reference_data/data/data_source_repository.dart';
import '../data/health_condition_repository.dart';
import '../domain/health_condition.dart';

class DiseaseStageEditorScreen extends StatefulWidget {
  const DiseaseStageEditorScreen({
    required this.repository,
    required this.conditionRepository,
    required this.sourceRepository,
    this.stage,
    super.key,
  });

  final DiseaseStageRepository repository;
  final HealthConditionRepository conditionRepository;
  final DataSourceRepository sourceRepository;
  final DiseaseStage? stage;

  @override
  State<DiseaseStageEditorScreen> createState() =>
      _DiseaseStageEditorScreenState();
}

class _DiseaseStageEditorScreenState extends State<DiseaseStageEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _classification = TextEditingController();
  final _stageCode = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _notes = TextEditingController();
  final _order = TextEditingController(text: '0');
  int? _conditionId;
  int? _sourceId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final stage = widget.stage;
    if (stage != null) {
      _conditionId = stage.healthConditionId;
      _sourceId = stage.dataSourceId;
      _classification.text = stage.classificationSystem;
      _stageCode.text = stage.stageCode;
      _nameAr.text = stage.nameAr;
      _nameEn.text = stage.nameEn ?? '';
      _notes.text = stage.stageDefinitionNotes ?? '';
      _order.text = stage.displayOrder.toString();
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_conditionId == null || _sourceId == null) {
      setState(() => _error = 'Select a health condition and source.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, Object?>{
      'health_condition_id': _conditionId,
      'classification_system': _classification.text.trim(),
      'stage_code': _stageCode.text.trim(),
      'name_ar': _nameAr.text.trim(),
      'name_en': _nameEn.text.trim().isEmpty ? null : _nameEn.text.trim(),
      'stage_definition_notes': _notes.text.trim().isEmpty
          ? null
          : _notes.text.trim(),
      'display_order': int.tryParse(_order.text.trim()) ?? 0,
      'data_source_id': _sourceId,
    };
    try {
      if (widget.stage == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(widget.stage!.diseaseStageId, payload);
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
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          widget.stage == null ? 'Create disease stage' : 'Edit disease stage',
        ),
      ),
      body: FutureBuilder(
        future: Future.wait([
          widget.conditionRepository.listAll(),
          widget.sourceRepository.listAll(),
        ]),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final conditions = snapshot.data![0] as List<HealthCondition>;
          final sources = snapshot.data![1];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: _conditionId,
                      decoration: const InputDecoration(
                        labelText: 'Health condition',
                      ),
                      items: conditions
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.healthConditionId,
                              child: Text(c.nameAr),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _conditionId = value),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      initialValue: _sourceId,
                      decoration: const InputDecoration(
                        labelText: 'Data source',
                      ),
                      items: (sources as List)
                          .map(
                            (source) => DropdownMenuItem(
                              value: (source as dynamic).dataSourceId as int,
                              child: Text(
                                (source as dynamic).sourceName as String,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _sourceId = value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _classification,
                      decoration: const InputDecoration(
                        labelText: 'Classification system',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _stageCode,
                      decoration: const InputDecoration(
                        labelText: 'Stage code',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameAr,
                      decoration: const InputDecoration(
                        labelText: 'Arabic name',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameEn,
                      decoration: const InputDecoration(
                        labelText: 'English name',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _order,
                      decoration: const InputDecoration(
                        labelText: 'Display order',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notes,
                      decoration: const InputDecoration(labelText: 'Notes'),
                      maxLines: 3,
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
}
