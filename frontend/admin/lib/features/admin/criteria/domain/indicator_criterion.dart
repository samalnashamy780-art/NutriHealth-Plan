class IndicatorCriterion {
  const IndicatorCriterion({
    required this.indicatorCriterionId,
    required this.dataReleaseId,
    required this.releaseStatus,
    required this.releaseVersion,
    required this.sourceName,
    required this.criterionCode,
    required this.healthConditionId,
    required this.healthConditionNameAr,
    required this.diseaseStageId,
    required this.diseaseStageCode,
    required this.healthIndicatorId,
    required this.indicatorCode,
    required this.indicatorNameAr,
    required this.valueKind,
    required this.indicatorPurpose,
    required this.valueMin,
    required this.minInclusive,
    required this.valueMax,
    required this.maxInclusive,
    required this.expectedText,
    required this.unitId,
    required this.unitSymbol,
    required this.ageMinMonths,
    required this.ageMaxMonths,
    required this.sex,
    required this.physiologicalState,
    required this.exceptionsAndCautions,
    required this.rationale,
    required this.sourceLocation,
    required this.evidenceGrade,
    required this.reviewStatus,
  });

  final int indicatorCriterionId;
  final int dataReleaseId;
  final String releaseStatus;
  final String releaseVersion;
  final String sourceName;
  final String criterionCode;
  final int? healthConditionId;
  final String? healthConditionNameAr;
  final int? diseaseStageId;
  final String? diseaseStageCode;
  final int healthIndicatorId;
  final String indicatorCode;
  final String indicatorNameAr;
  final String valueKind;
  final String indicatorPurpose;
  final double? valueMin;
  final bool minInclusive;
  final double? valueMax;
  final bool maxInclusive;
  final String? expectedText;
  final int? unitId;
  final String? unitSymbol;
  final int? ageMinMonths;
  final int? ageMaxMonths;
  final String? sex;
  final String? physiologicalState;
  final String? exceptionsAndCautions;
  final String? rationale;
  final String? sourceLocation;
  final String? evidenceGrade;
  final String reviewStatus;

  bool get isEditable => releaseStatus == 'draft';

  static IndicatorCriterion fromJson(Map<String, dynamic> json) {
    final condition = json['health_condition'] == null
        ? null
        : _map(json['health_condition'], 'health_condition');
    final indicator = _map(json['health_indicator'], 'health_indicator');
    final release = _map(json['data_release'], 'data_release');
    final source = _map(release['data_source'], 'data_release.data_source');
    final stage = json['disease_stage'] == null
        ? null
        : _map(json['disease_stage'], 'disease_stage');
    final unit = json['unit'] == null ? null : _map(json['unit'], 'unit');

    return IndicatorCriterion(
      indicatorCriterionId: _requiredInt(json, 'indicator_criterion_id'),
      dataReleaseId: _requiredInt(json, 'data_release_id'),
      releaseStatus: _requiredString(release, 'release_status'),
      releaseVersion: _requiredString(release, 'version_label'),
      sourceName: _requiredString(source, 'source_name'),
      criterionCode: _requiredString(json, 'criterion_code'),
      healthConditionId: _nullableInt(condition?['health_condition_id']),
      healthConditionNameAr: condition?['name_ar'] as String?,
      diseaseStageId: _nullableInt(json['disease_stage_id']),
      diseaseStageCode: stage?['stage_code'] as String?,
      healthIndicatorId: _requiredInt(json, 'health_indicator_id'),
      indicatorCode: _requiredString(indicator, 'indicator_code'),
      indicatorNameAr: _requiredString(indicator, 'name_ar'),
      valueKind: _requiredString(json, 'value_kind'),
      indicatorPurpose: _requiredString(json, 'indicator_purpose'),
      valueMin: _nullableDouble(json['value_min']),
      minInclusive: json['min_inclusive'] as bool,
      valueMax: _nullableDouble(json['value_max']),
      maxInclusive: json['max_inclusive'] as bool,
      expectedText: json['expected_text'] as String?,
      unitId: _nullableInt(json['unit_id']),
      unitSymbol: unit?['symbol'] as String?,
      ageMinMonths: _nullableInt(json['age_min_months']),
      ageMaxMonths: _nullableInt(json['age_max_months']),
      sex: json['sex'] as String?,
      physiologicalState: json['physiological_state'] as String?,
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
    throw FormatException('Invalid indicator criterion $field.');
  }
  return Map<String, dynamic>.from(value);
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Invalid indicator criterion $key.');
  }
  return value;
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final value = _nullableInt(json[key]);
  if (value == null) {
    throw FormatException('Invalid indicator criterion $key.');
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
