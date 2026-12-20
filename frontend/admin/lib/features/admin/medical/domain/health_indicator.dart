class HealthIndicator {
  const HealthIndicator({
    required this.healthIndicatorId,
    required this.indicatorCode,
    required this.nameAr,
    required this.nameEn,
    required this.indicatorType,
    required this.defaultUnitId,
    required this.valueKind,
    required this.description,
    required this.isActive,
  });

  final int healthIndicatorId;
  final String indicatorCode;
  final String nameAr;
  final String? nameEn;
  final String indicatorType;
  final int? defaultUnitId;
  final String valueKind;
  final String? description;
  final bool isActive;

  static HealthIndicator fromJson(Map<String, dynamic> json) {
    return HealthIndicator(
      healthIndicatorId: json['health_indicator_id'] as int,
      indicatorCode: json['indicator_code'] as String,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String?,
      indicatorType: json['indicator_type'] as String,
      defaultUnitId: json['default_unit_id'] as int?,
      valueKind: json['value_kind'] as String,
      description: json['description'] as String?,
      isActive: json['is_active'] as bool,
    );
  }
}

class HealthIndicatorPage {
  const HealthIndicatorPage({
    required this.indicators,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<HealthIndicator> indicators;
  final int currentPage;
  final int lastPage;
  final int total;
}
