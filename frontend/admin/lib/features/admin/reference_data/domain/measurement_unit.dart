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
}
