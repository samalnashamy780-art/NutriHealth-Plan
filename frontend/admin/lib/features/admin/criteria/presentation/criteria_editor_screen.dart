import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../medical/data/health_condition_repository.dart';
import '../../medical/data/health_indicator_repository.dart';
import '../../medical/domain/health_condition.dart';
import '../../medical/domain/health_indicator.dart';
import '../../reference_data/data/data_release_repository.dart';
import '../../reference_data/data/nutrient_repository.dart';
import '../../reference_data/domain/data_release.dart';
import '../../reference_data/domain/measurement_unit.dart';
import '../../reference_data/domain/nutrient.dart';
import '../data/criteria_repository.dart';
import '../domain/indicator_criterion.dart';
import '../domain/nutrient_criterion.dart';

enum CriterionKind { nutrient, indicator }

class CriteriaEditorScreen extends StatefulWidget {
  const CriteriaEditorScreen({
    required this.kind,
    required this.repository,
    required this.releaseRepository,
    required this.nutrientRepository,
    required this.healthIndicatorRepository,
    required this.healthConditionRepository,
    required this.stageRepository,
    this.nutrientCriterion,
    this.indicatorCriterion,
    this.nutrientCriterionId,
    this.indicatorCriterionId,
    super.key,
  }) : assert(
         kind == CriterionKind.nutrient
             ? indicatorCriterion == null
             : nutrientCriterion == null,
       );

  final CriterionKind kind;
  final CriteriaRepository repository;
  final DataReleaseRepository releaseRepository;
  final NutrientRepository nutrientRepository;
  final HealthIndicatorRepository healthIndicatorRepository;
  final HealthConditionRepository healthConditionRepository;
  final DiseaseStageRepository stageRepository;
  final NutrientCriterion? nutrientCriterion;
  final IndicatorCriterion? indicatorCriterion;
  final int? nutrientCriterionId;
  final int? indicatorCriterionId;

  @override
  State<CriteriaEditorScreen> createState() => _CriteriaEditorScreenState();
}

class _CriteriaEditorScreenState extends State<CriteriaEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  late final Future<_CriteriaLookups> _lookups;
  bool _saving = false;
  String? _error;
  NutrientCriterion? _nutrientCriterion;
  IndicatorCriterion? _indicatorCriterion;
  int? _releaseId;
  int? _nutrientId;
  int? _stageId;
  int? _indicatorId;
  int? _unitId;
  String? _referenceType;
  String? _relationshipType;
  String? _valueBasis;
  String? _indicatorPurpose;
  String? _valueKind;
  String? _sex;
  String? _physiologicalState;
  String _conditionsMatch = 'all';
  bool _minInclusive = true;
  bool _maxInclusive = true;
  String? _evidenceGrade;

  bool get _isNutrient => widget.kind == CriterionKind.nutrient;
  bool get _isReadOnly => _isNutrient
      ? _nutrientCriterion?.isEditable == false
      : _indicatorCriterion?.isEditable == false;

  bool get _isEditing => _isNutrient
      ? widget.nutrientCriterionId != null || _nutrientCriterion != null
      : widget.indicatorCriterionId != null || _indicatorCriterion != null;

  @override
  void initState() {
    super.initState();
    _nutrientCriterion = widget.nutrientCriterion;
    _indicatorCriterion = widget.indicatorCriterion;
    _initializeValues();

    _lookups = _isReadOnly
        ? Future.value(_CriteriaLookups.empty())
        : _loadLookups();
  }

  void _initializeValues() {
    final nutrient = _nutrientCriterion;
    final indicator = _indicatorCriterion;
    final initial = <String, String>{
      'code': nutrient?.criterionCode ?? indicator?.criterionCode ?? '',
      'recommendation': nutrient?.recommendationText ?? '',
      'minimum':
          nutrient?.valueMin?.toString() ??
          indicator?.valueMin?.toString() ??
          '',
      'target': nutrient?.targetValue?.toString() ?? '',
      'maximum':
          nutrient?.valueMax?.toString() ??
          indicator?.valueMax?.toString() ??
          '',
      'upper_limit': nutrient?.upperLimitValue?.toString() ?? '',
      'expected_text': indicator?.expectedText ?? '',
      'min_age':
          nutrient?.ageMinMonths?.toString() ??
          indicator?.ageMinMonths?.toString() ??
          '',
      'max_age':
          nutrient?.ageMaxMonths?.toString() ??
          indicator?.ageMaxMonths?.toString() ??
          '',
      'conditions': nutrient?.applicabilityConditions == null
          ? ''
          : jsonEncode(nutrient!.applicabilityConditions),
      'exceptions':
          nutrient?.exceptionsAndCautions ??
          indicator?.exceptionsAndCautions ??
          '',
      'rationale': nutrient?.rationale ?? indicator?.rationale ?? '',
      'source_location':
          nutrient?.sourceLocation ?? indicator?.sourceLocation ?? '',
    };
    for (final entry in initial.entries) {
      final controller = _controllers.putIfAbsent(
        entry.key,
        () => TextEditingController(),
      );
      controller.text = entry.value;
    }

    _releaseId = nutrient?.dataReleaseId ?? indicator?.dataReleaseId;
    _nutrientId = nutrient?.nutrientId;
    _stageId = nutrient?.diseaseStageId ?? indicator?.diseaseStageId;
    _indicatorId = indicator?.healthIndicatorId;
    _unitId = nutrient?.unitId ?? indicator?.unitId;
    _referenceType = nutrient?.intakeReferenceType;
    _relationshipType = nutrient?.relationshipType;
    _valueBasis = nutrient?.valueBasis;
    _indicatorPurpose = indicator?.indicatorPurpose;
    _valueKind = indicator?.valueKind;
    _sex = nutrient?.sex ?? indicator?.sex;
    _physiologicalState =
        nutrient?.physiologicalState ?? indicator?.physiologicalState;
    _conditionsMatch = nutrient?.conditionsMatch ?? 'all';
    _minInclusive = indicator?.minInclusive ?? true;
    _maxInclusive = indicator?.maxInclusive ?? true;
    _evidenceGrade = nutrient?.evidenceGrade ?? indicator?.evidenceGrade;
  }

  Future<_CriteriaLookups> _loadLookups() async {
    if (_isNutrient &&
        _nutrientCriterion == null &&
        widget.nutrientCriterionId != null) {
      _nutrientCriterion = await widget.repository.getNutrient(
        widget.nutrientCriterionId!,
      );
    } else if (!_isNutrient &&
        _indicatorCriterion == null &&
        widget.indicatorCriterionId != null) {
      _indicatorCriterion = await widget.repository.getIndicator(
        widget.indicatorCriterionId!,
      );
    }
    _initializeValues();
    if (_isReadOnly) return _CriteriaLookups.empty();

    final releases = <DataRelease>[];
    var page = 1;
    var lastPage = 1;
    do {
      final result = await widget.releaseRepository.list(
        page: page,
        perPage: 100,
        releaseStatus: 'draft',
      );
      releases.addAll(result.releases);
      page++;
      lastPage = result.lastPage;
    } while (page <= lastPage);

    final nutrients = await widget.nutrientRepository.listAll();
    final conditions = await widget.healthConditionRepository.listAll();
    final stages = await widget.stageRepository.listAll();
    final indicators = <HealthIndicator>[];
    var indicatorPage = 1;
    var indicatorLastPage = 1;
    do {
      final result = await widget.healthIndicatorRepository.list(
        page: indicatorPage,
        perPage: 100,
      );
      indicators.addAll(result.indicators);
      indicatorPage++;
      indicatorLastPage = result.lastPage;
    } while (indicatorPage <= indicatorLastPage);
    final units = await widget.nutrientRepository.lookups();

    return _CriteriaLookups(
      releases: releases,
      nutrients: nutrients,
      conditions: conditions,
      stages: stages,
      indicators: indicators,
      units: units,
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final kind = _isNutrient ? 'nutrient' : 'indicator';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isReadOnly
              ? AdminStrings.criteriaKind(locale, kind)
              : _isEditing
              ? AdminStrings.criteriaEdit(locale, kind)
              : AdminStrings.criteriaCreate(locale, kind),
        ),
      ),
      body: _isReadOnly
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AdminStrings.criteriaLabel(locale, 'read_only'),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : FutureBuilder<_CriteriaLookups>(
              future: _lookups,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(snapshot.error.toString()),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_isReadOnly) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        AdminStrings.criteriaLabel(locale, 'read_only'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (snapshot.data!.releases.isEmpty && _releaseId == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        AdminStrings.criteriaLabel(locale, 'no_draft_releases'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return _form(snapshot.data!, locale);
              },
            ),
    );
  }

  Widget _form(_CriteriaLookups lookups, AdminLocale locale) {
    final nutrients = lookups.nutrients
        .where(
          (nutrient) => nutrient.isActive || nutrient.nutrientId == _nutrientId,
        )
        .toList();
    final indicators = lookups.indicators
        .where(
          (indicator) =>
              indicator.isActive || indicator.healthIndicatorId == _indicatorId,
        )
        .toList();
    final stages = lookups.stages;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _textField(
                    locale,
                    'code',
                    requiredField: true,
                    validator: _validateCode,
                  ),
                  const SizedBox(height: 12),
                  _dropdown<int>(
                    locale,
                    'release',
                    value: _releaseId ?? 0,
                    items: [
                      _item(0, AdminStrings.criteriaLabel(locale, 'none')),
                      ...lookups.releases.map(
                        (release) => _item(
                          release.dataReleaseId,
                          '${release.sourceName} • ${release.versionLabel}',
                        ),
                      ),
                    ],
                    onChanged: (value) =>
                        _releaseId = value == 0 ? null : value,
                    requiredField: true,
                  ),
                  const SizedBox(height: 20),
                  if (_isNutrient) ...[
                    _dropdown<int>(
                      locale,
                      'nutrient',
                      value: _nutrientId ?? 0,
                      items: [
                        _item(0, AdminStrings.criteriaLabel(locale, 'none')),
                        ...nutrients.map(
                          (nutrient) => _item(
                            nutrient.nutrientId,
                            '${nutrient.nutrientCode} • ${nutrient.nameAr}',
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          _nutrientId = value == 0 ? null : value,
                      requiredField: true,
                    ),
                    const SizedBox(height: 12),
                    _stageDropdown(locale, stages, lookups.conditions),
                    const SizedBox(height: 12),
                    _dropdown<String>(
                      locale,
                      'reference',
                      value: _referenceType,
                      items: _stringItems(locale, 'reference', const [
                        'ear',
                        'rda',
                        'ai',
                        'ul',
                        'amdr',
                        'guideline_target',
                        'guideline_limit',
                        'other',
                      ]),
                      onChanged: _applyReferenceType,
                    ),
                    const SizedBox(height: 12),
                    _dropdown<String>(
                      locale,
                      'relationship',
                      value: _relationshipType,
                      items: _stringItems(locale, 'relationship', const [
                        'increase_or_ensure_adequacy',
                        'limit_or_reduce',
                        'modify_type_source_or_distribution',
                        'monitor',
                        'no_specific_recommendation',
                        'insufficient_or_conflicting_evidence',
                      ]),
                      onChanged: (value) => _relationshipType = value,
                    ),
                    const SizedBox(height: 12),
                    _textField(locale, 'recommendation', maxLines: 3),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _textField(
                            locale,
                            'minimum',
                            number: true,
                            enabled: _referenceType != 'ul',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _textField(
                            locale,
                            'target',
                            number: true,
                            enabled: _referenceType != 'ul',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _textField(
                            locale,
                            'maximum',
                            number: true,
                            enabled: _referenceType != 'ul',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _textField(
                            locale,
                            'upper_limit',
                            number: true,
                            enabled: _referenceType == 'ul',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _unitDropdown(locale, lookups.units),
                    const SizedBox(height: 12),
                    _dropdown<String>(
                      locale,
                      'basis',
                      value: _valueBasis,
                      items: _stringItems(locale, 'basis', const [
                        'per_day',
                        'per_week',
                        'per_kg_body_weight_per_day',
                        'percent_of_total_energy',
                        'per_1000_kcal',
                        'per_meal',
                        'per_test',
                        'other',
                      ]),
                      onChanged: (value) => _valueBasis = value,
                    ),
                    const SizedBox(height: 12),
                    _dropdown<String>(
                      locale,
                      'conditions_match',
                      value: _conditionsMatch,
                      items: [
                        _item('all', AdminStrings.criteriaLabel(locale, 'all')),
                        _item('any', AdminStrings.criteriaLabel(locale, 'any')),
                      ],
                      onChanged: (value) => _conditionsMatch = value ?? 'all',
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      locale,
                      'applicability_conditions',
                      maxLines: 4,
                      validator: _validateConditions,
                    ),
                  ] else ...[
                    _stageDropdown(locale, stages, lookups.conditions),
                    const SizedBox(height: 12),
                    _dropdown<int>(
                      locale,
                      'indicator',
                      value: _indicatorId ?? 0,
                      items: [
                        _item(0, AdminStrings.criteriaLabel(locale, 'none')),
                        ...indicators.map(
                          (indicator) => _item(
                            indicator.healthIndicatorId,
                            '${indicator.indicatorCode} • ${indicator.nameAr}',
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        _indicatorId = value == 0 ? null : value;
                        HealthIndicator? indicator;
                        for (final item in indicators) {
                          if (item.healthIndicatorId == value) {
                            indicator = item;
                            break;
                          }
                        }
                        _valueKind = indicator?.valueKind;
                        if (indicator?.valueKind == 'numeric') {
                          _unitId = indicator?.defaultUnitId ?? _unitId;
                        } else {
                          _unitId = null;
                        }
                      },
                      requiredField: true,
                    ),
                    const SizedBox(height: 12),
                    _dropdown<String>(
                      locale,
                      'purpose',
                      value: _indicatorPurpose,
                      items: _stringItems(locale, 'purpose', const [
                        'diagnosis',
                        'staging',
                        'monitoring',
                        'target_range',
                        'recommendation_modifier',
                      ]),
                      onChanged: (value) => _indicatorPurpose = value,
                      requiredField: true,
                    ),
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: AdminStrings.criteriaLabel(
                          locale,
                          'value_kind',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      child: Text(
                        _valueKind == null
                            ? AdminStrings.criteriaLabel(locale, 'none')
                            : AdminStrings.criteriaLabel(locale, _valueKind!),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_valueKind == 'text') ...[
                      _textField(locale, 'expected_text', requiredField: true),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _textField(locale, 'minimum', number: true),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _textField(locale, 'maximum', number: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _unitDropdown(locale, lookups.units),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AdminStrings.criteriaLabel(locale, 'min_inclusive'),
                        ),
                        value: _minInclusive,
                        onChanged: (value) =>
                            setState(() => _minInclusive = value),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AdminStrings.criteriaLabel(locale, 'max_inclusive'),
                        ),
                        value: _maxInclusive,
                        onChanged: (value) =>
                            setState(() => _maxInclusive = value),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _textField(locale, 'min_age', number: true),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _textField(locale, 'max_age', number: true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _dropdown<String>(
                    locale,
                    'sex',
                    value: _sex,
                    items: [
                      _item('', AdminStrings.criteriaLabel(locale, 'none')),
                      _item(
                        'female',
                        AdminStrings.criteriaLabel(locale, 'female'),
                      ),
                      _item('male', AdminStrings.criteriaLabel(locale, 'male')),
                    ],
                    onChanged: (value) => _sex = value == '' ? null : value,
                  ),
                  const SizedBox(height: 12),
                  _dropdown<String>(
                    locale,
                    'physiological_state',
                    value: _physiologicalState,
                    items: [
                      _item('', AdminStrings.criteriaLabel(locale, 'none')),
                      _item(
                        'pregnancy',
                        AdminStrings.criteriaLabel(locale, 'pregnancy'),
                      ),
                      _item(
                        'lactation',
                        AdminStrings.criteriaLabel(locale, 'lactation'),
                      ),
                    ],
                    onChanged: (value) =>
                        _physiologicalState = value == '' ? null : value,
                  ),
                  const SizedBox(height: 12),
                  _textField(locale, 'exceptions', maxLines: 3),
                  const SizedBox(height: 12),
                  _textField(locale, 'rationale', maxLines: 3),
                  const SizedBox(height: 12),
                  _textField(locale, 'source_location'),
                  const SizedBox(height: 12),
                  _dropdown<String>(
                    locale,
                    'evidence_grade',
                    value: _evidenceValue,
                    items: _stringItems(locale, 'evidence_grade', const [
                      'high',
                      'moderate',
                      'low',
                      'very_low',
                      'expert_consensus',
                    ]),
                    onChanged: (value) => _evidenceGrade = value,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : () => _save(locale),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(AdminStrings.criteriaLabel(locale, 'save')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? get _evidenceValue => _evidenceGrade;

  Widget _stageDropdown(
    AdminLocale locale,
    List<DiseaseStage> stages,
    List<HealthCondition> conditions,
  ) {
    final conditionNames = {
      for (final condition in conditions)
        condition.healthConditionId: condition.nameAr,
    };
    return _dropdown<int>(
      locale,
      'stage',
      value: _stageId ?? 0,
      items: [
        _item(0, AdminStrings.criteriaLabel(locale, 'none')),
        ...stages.map(
          (stage) => _item(
            stage.diseaseStageId,
            '${conditionNames[stage.healthConditionId] ?? ''} • '
            '${stage.stageCode} • ${stage.nameAr}',
          ),
        ),
      ],
      onChanged: (value) => _stageId = value == 0 ? null : value,
    );
  }

  Widget _unitDropdown(AdminLocale locale, List<MeasurementUnit> units) {
    final activeUnits = units.where(
      (unit) => unit.isActive || unit.unitId == _unitId,
    );
    return _dropdown<int>(
      locale,
      'unit',
      value: _unitId ?? 0,
      items: [
        _item(0, AdminStrings.criteriaLabel(locale, 'none')),
        ...activeUnits.map(
          (unit) => _item(unit.unitId, '${unit.symbol} • ${unit.nameAr}'),
        ),
      ],
      onChanged: (value) => _unitId = value == 0 ? null : value,
    );
  }

  Widget _textField(
    AdminLocale locale,
    String key, {
    bool requiredField = false,
    bool number = false,
    int maxLines = 1,
    bool enabled = true,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: _controllers[key],
      enabled: enabled,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: AdminStrings.criteriaLabel(locale, key),
        border: const OutlineInputBorder(),
        helperText: key == 'code'
            ? AdminStrings.criteriaCodeHint(locale)
            : key == 'applicability_conditions'
            ? AdminStrings.criteriaLabel(locale, 'json_hint')
            : null,
      ),
      validator:
          validator ??
          (requiredField
              ? (value) => value == null || value.trim().isEmpty
                    ? AdminStrings.required(locale)
                    : null
              : number
              ? (key == 'min_age' || key == 'max_age'
                    ? _validateOptionalInteger
                    : _validateOptionalNumber)
              : null),
    );
  }

  void _applyReferenceType(String? value) {
    _referenceType = value;
    if (value == 'ul') {
      _controllers['minimum']?.clear();
      _controllers['target']?.clear();
      _controllers['maximum']?.clear();
    } else {
      _controllers['upper_limit']?.clear();
    }
  }

  Widget _dropdown<T>(
    AdminLocale locale,
    String label, {
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    bool requiredField = false,
  }) {
    final currentValue = items.any((item) => item.value == value)
        ? value
        : null;
    return DropdownButtonFormField<T>(
      initialValue: currentValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: AdminStrings.criteriaLabel(locale, label),
        border: const OutlineInputBorder(),
      ),
      items: items,
      onChanged: (next) => setState(() => onChanged(next)),
      validator: requiredField
          ? (value) => value == null || value == 0 || value == ''
                ? AdminStrings.required(locale)
                : null
          : null,
    );
  }

  List<DropdownMenuItem<String>> _stringItems(
    AdminLocale locale,
    String field,
    List<String> values,
  ) {
    return [
      DropdownMenuItem<String>(
        value: null,
        child: Text(AdminStrings.criteriaLabel(locale, 'none')),
      ),
      ...values.map((value) => _item(value, _optionName(locale, value))),
    ];
  }

  String _optionName(AdminLocale locale, String value) {
    if (locale == AdminLocale.ar) {
      return switch (value) {
        'ear' => 'EAR',
        'rda' => 'RDA',
        'ai' => 'AI',
        'ul' => 'UL',
        'amdr' => 'AMDR',
        'guideline_target' => 'هدف إرشادي',
        'guideline_limit' => 'حد إرشادي',
        'increase_or_ensure_adequacy' => 'زيادة أو ضمان الكفاية',
        'limit_or_reduce' => 'الحد أو التقليل',
        'modify_type_source_or_distribution' =>
          'تعديل النوع أو المصدر أو التوزيع',
        'monitor' => 'مراقبة',
        'no_specific_recommendation' => 'لا توجد توصية محددة',
        'insufficient_or_conflicting_evidence' => 'أدلة غير كافية أو متعارضة',
        'diagnosis' => 'تشخيص',
        'staging' => 'تصنيف المرحلة',
        'monitoring' => 'متابعة',
        'target_range' => 'نطاق مستهدف',
        'recommendation_modifier' => 'تعديل التوصية',
        'per_day' => 'يوميًا',
        'per_week' => 'أسبوعيًا',
        'per_kg_body_weight_per_day' => 'لكل كغ من وزن الجسم يوميًا',
        'percent_of_total_energy' => 'نسبة من إجمالي الطاقة',
        'per_1000_kcal' => 'لكل 1000 سعرة حرارية',
        'per_meal' => 'لكل وجبة',
        'per_test' => 'لكل فحص',
        'expert_consensus' => 'إجماع الخبراء',
        'very_low' => 'منخفض جدًا',
        'high' => 'عالٍ',
        'moderate' => 'متوسط',
        'low' => 'منخفض',
        'other' => 'أخرى',
        _ => value,
      };
    }
    return value.replaceAll('_', ' ');
  }

  DropdownMenuItem<T> _item<T>(T value, String label) {
    return DropdownMenuItem<T>(value: value, child: Text(label));
  }

  String? _validateCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AdminStrings.required(
        Localizations.localeOf(context).languageCode == 'ar'
            ? AdminLocale.ar
            : AdminLocale.en,
      );
    }
    if (!RegExp(r'^[A-Z0-9][A-Z0-9_-]{0,99}$').hasMatch(value.trim())) {
      return AdminStrings.criteriaCodeHint(
        Localizations.localeOf(context).languageCode == 'ar'
            ? AdminLocale.ar
            : AdminLocale.en,
      );
    }
    return null;
  }

  String? _validateOptionalNumber(String? value) {
    if (value == null ||
        value.trim().isEmpty ||
        double.tryParse(value) != null) {
      return null;
    }
    return AdminStrings.criteriaLabel(
      Localizations.localeOf(context).languageCode == 'ar'
          ? AdminLocale.ar
          : AdminLocale.en,
      'invalid_number',
    );
  }

  String? _validateOptionalInteger(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = int.tryParse(value);
    if (parsed != null && parsed >= 0) return null;
    return AdminStrings.criteriaLabel(
      Localizations.localeOf(context).languageCode == 'ar'
          ? AdminLocale.ar
          : AdminLocale.en,
      'invalid_integer',
    );
  }

  String? _validateConditions(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      if (decoded is List) return null;
    } on FormatException {
      // The API returns field-level validation details for the full condition shape.
    }
    return AdminStrings.criteriaLabel(
      Localizations.localeOf(context).languageCode == 'ar'
          ? AdminLocale.ar
          : AdminLocale.en,
      'invalid_json_array',
    );
  }

  String? get _referenceTypeForPayload => _referenceType;
  String? get _relationshipTypeForPayload => _relationshipType;
  String? get _basisForPayload => _valueBasis;

  Future<void> _save(AdminLocale locale) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    String? optionalText(String key) {
      final value = _controllers[key]!.text.trim();
      return value.isEmpty ? null : value;
    }

    double? optionalNumber(String key) {
      final value = optionalText(key);
      return value == null ? null : double.parse(value);
    }

    int? optionalInteger(String key) {
      final value = optionalText(key);
      return value == null ? null : int.parse(value);
    }

    try {
      if (_isNutrient) {
        final conditionsText = optionalText('conditions');
        final conditions = conditionsText == null
            ? null
            : jsonDecode(conditionsText) as List<dynamic>;
        final payload = <String, Object?>{
          if (_nutrientCriterion == null) 'data_release_id': _releaseId,
          'criterion_code': optionalText('code'),
          'nutrient_id': _nutrientId,
          'disease_stage_id': _stageId,
          'intake_reference_type': _referenceTypeForPayload,
          'relationship_type': _relationshipTypeForPayload,
          'recommendation_text': optionalText('recommendation'),
          'value_min': optionalNumber('minimum'),
          'target_value': optionalNumber('target'),
          'value_max': optionalNumber('maximum'),
          'upper_limit_value': optionalNumber('upper_limit'),
          'unit_id': _unitId,
          'value_basis': _basisForPayload,
          'age_min_months': optionalInteger('min_age'),
          'age_max_months': optionalInteger('max_age'),
          'sex': _sex,
          'physiological_state': _physiologicalState,
          'conditions_match': _conditionsMatch,
          'applicability_conditions': conditions,
          'exceptions_and_cautions': optionalText('exceptions'),
          'rationale': optionalText('rationale'),
          'source_location': optionalText('source_location'),
        };
        final criterion = _nutrientCriterion;
        if (criterion == null) {
          await widget.repository.createNutrient(payload);
        } else {
          await widget.repository.updateNutrient(
            criterion.nutrientCriterionId,
            payload,
          );
        }
      } else {
        final payload = <String, Object?>{
          if (_indicatorCriterion == null) 'data_release_id': _releaseId,
          'criterion_code': optionalText('code'),
          'disease_stage_id': _stageId,
          'health_indicator_id': _indicatorId,
          'value_kind': _valueKind,
          'indicator_purpose': _indicatorPurpose,
          'value_min': _valueKind == 'numeric'
              ? optionalNumber('minimum')
              : null,
          'min_inclusive': _minInclusive,
          'value_max': _valueKind == 'numeric'
              ? optionalNumber('maximum')
              : null,
          'max_inclusive': _maxInclusive,
          'expected_text': _valueKind == 'text'
              ? optionalText('expected_text')
              : null,
          'unit_id': _valueKind == 'numeric' ? _unitId : null,
          'age_min_months': optionalInteger('min_age'),
          'age_max_months': optionalInteger('max_age'),
          'sex': _sex,
          'physiological_state': _physiologicalState,
          'exceptions_and_cautions': optionalText('exceptions'),
          'rationale': optionalText('rationale'),
          'source_location': optionalText('source_location'),
        };
        final criterion = _indicatorCriterion;
        if (criterion == null) {
          await widget.repository.createIndicator(payload);
        } else {
          await widget.repository.updateIndicator(
            criterion.indicatorCriterionId,
            payload,
          );
        }
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _CriteriaLookups {
  const _CriteriaLookups({
    required this.releases,
    required this.nutrients,
    required this.conditions,
    required this.stages,
    required this.indicators,
    required this.units,
  });

  factory _CriteriaLookups.empty() => const _CriteriaLookups(
    releases: [],
    nutrients: [],
    conditions: [],
    stages: [],
    indicators: [],
    units: [],
  );

  final List<DataRelease> releases;
  final List<Nutrient> nutrients;
  final List<HealthCondition> conditions;
  final List<DiseaseStage> stages;
  final List<HealthIndicator> indicators;
  final List<MeasurementUnit> units;
}
