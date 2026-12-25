class MeasurementUnit {
  const MeasurementUnit({
    required this.unitId,
    required this.unitCode,
    required this.nameAr,
    required this.nameEn,
    required this.symbol,
    required this.dimension,
    required this.factorToBase,
    required this.baseUnitCode,
    required this.isActive,
  });

  final int unitId;
  final String unitCode;
  final String nameAr;
  final String? nameEn;
  final String symbol;
  final String dimension;
  final String factorToBase;
  final String baseUnitCode;
  final bool isActive;

  static MeasurementUnit fromJson(Map<String, dynamic> map) {
    return MeasurementUnit(
      unitId: map['unit_id'] as int,
      unitCode: map['unit_code'] as String,
      nameAr: map['name_ar'] as String,
      nameEn: map['name_en'] as String?,
      symbol: map['symbol'] as String,
      dimension: map['dimension'] as String,
      factorToBase: map['factor_to_base'] as String,
      baseUnitCode: map['base_unit_code'] as String,
      isActive: _parseBool(map['is_active']),
    );
  }

  static bool _parseBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return false;
  }
}
