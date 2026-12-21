class NutrientCriterion {
  const NutrientCriterion({
    required this.nutrientCriterionId,
    required this.dataReleaseId,
    required this.releaseStatus,
    required this.releaseVersion,
    required this.sourceName,
    required this.criterionCode,
    required this.nutrientId,
    required this.nutrientCode,
    required this.nutrientNameAr,
    required this.nutrientNameEn,
    required this.healthConditionId,
    required this.healthConditionNameAr,
    required this.diseaseStageId,
    required this.diseaseStageCode,
    required this.intakeReferenceType,
    required this.relationshipType,
    required this.recommendationText,
    required this.valueMin,
    required this.targetValue,
    required this.valueMax,
    required this.upperLimitValue,
    required this.unitId,
    required this.unitSymbol,
    required this.valueBasis,
    required this.ageMinMonths,
    required this.ageMaxMonths,
    required this.sex,
    required this.physiologicalState,
    required this.conditionsMatch,
    required this.applicabilityConditions,
    required this.exceptionsAndCautions,
    required this.rationale,
    required this.sourceLocation,
    required this.evidenceGrade,
    required this.reviewStatus,
  });

  final int nutrientCriterionId;
  final int dataReleaseId;
  final String releaseStatus;
  final String releaseVersion;
  final String sourceName;
  final String criterionCode;
  final int nutrientId;
  final String nutrientCode;
  final String nutrientNameAr;
  final String? nutrientNameEn;
  final int? healthConditionId;
  final String? healthConditionNameAr;
  final int? diseaseStageId;
  final String? diseaseStageCode;
  final String? intakeReferenceType;
  final String? relationshipType;
  final String? recommendationText;
  final double? valueMin;
  final double? targetValue;
  final double? valueMax;
  final double? upperLimitValue;
  final int? unitId;
  final String? unitSymbol;
  final String? valueBasis;
  final int? ageMinMonths;
  final int? ageMaxMonths;
  final String? sex;
  final String? physiologicalState;
  final String conditionsMatch;
  final List<Map<String, dynamic>>? applicabilityConditions;
  final String? exceptionsAndCautions;
  final String? rationale;
  final String? sourceLocation;
  final String? evidenceGrade;
  final String reviewStatus;

  bool get isEditable => releaseStatus == 'draft';

  static NutrientCriterion fromJson(Map<String, dynamic> json) {
    final nutrient = _map(json['nutrient'], 'nutrient');
    final release = _map(json['data_release'], 'data_release');
    final source = _map(release['data_source'], 'data_release.data_source');
    final condition = json['health_condition'] == null
        ? null
        : _map(json['health_condition'], 'health_condition');
    final stage = json['disease_stage'] == null
        ? null
        : _map(json['disease_stage'], 'disease_stage');
    final unit = json['unit'] == null ? null : _map(json['unit'], 'unit');
    final rawConditions = json['applicability_conditions'];
    if (rawConditions != null && rawConditions is! List) {
      throw const FormatException('Invalid nutrient criterion conditions.');
    }

    return NutrientCriterion(
      nutrientCriterionId: _requiredInt(json, 'nutrient_criterion_id'),
      dataReleaseId: _requiredInt(json, 'data_release_id'),
      releaseStatus: _requiredString(release, 'release_status'),
      releaseVersion: _requiredString(release, 'version_label'),
      sourceName: _requiredString(source, 'source_name'),
      criterionCode: _requiredString(json, 'criterion_code'),
      nutrientId: _requiredInt(json, 'nutrient_id'),
      nutrientCode: _requiredString(nutrient, 'nutrient_code'),
      nutrientNameAr: _requiredString(nutrient, 'name_ar'),
      nutrientNameEn: nutrient['name_en'] as String?,
      healthConditionId: _nullableInt(condition?['health_condition_id']),
      healthConditionNameAr: condition?['name_ar'] as String?,
      diseaseStageId: _nullableInt(json['disease_stage_id']),
      diseaseStageCode: stage?['stage_code'] as String?,
      intakeReferenceType: json['intake_reference_type'] as String?,
      relationshipType: json['relationship_type'] as String?,
      recommendationText: json['recommendation_text'] as String?,
      valueMin: _nullableDouble(json['value_min']),
      targetValue: _nullableDouble(json['target_value']),
      valueMax: _nullableDouble(json['value_max']),
      upperLimitValue: _nullableDouble(json['upper_limit_value']),
      unitId: _nullableInt(json['unit_id']),
      unitSymbol: unit?['symbol'] as String?,
      valueBasis: json['value_basis'] as String?,
      ageMinMonths: _nullableInt(json['age_min_months']),
      ageMaxMonths: _nullableInt(json['age_max_months']),
      sex: json['sex'] as String?,
      physiologicalState: json['physiological_state'] as String?,
      conditionsMatch: _requiredString(json, 'conditions_match'),
      applicabilityConditions: rawConditions == null
          ? null
          : (rawConditions as List)
                .map((item) => _map(item, 'applicability_conditions item'))
                .toList(),
      exceptionsAndCautions: json['exceptions_and_cautions'] as String?,
      rationale: json['rationale'] as String?,
      sourceLocation: json['source_location'] as String?,
      evidenceGrade: json['evidence_grade'] as String?,
      reviewStatus: _requiredString(json, 'review_status'),
    );
  }
}

Map<String, dynamic> _map(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('Invalid nutrient criterion $field.');
  }
  return Map<String, dynamic>.from(value);
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Invalid nutrient criterion $key.');
  }
  return value;
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final value = _nullableInt(json[key]);
  if (value == null) {
    throw FormatException('Invalid nutrient criterion $key.');
  }
  return value;
}

int? _nullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _nullableDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
