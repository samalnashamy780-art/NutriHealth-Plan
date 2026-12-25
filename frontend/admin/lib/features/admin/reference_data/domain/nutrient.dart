import 'measurement_unit.dart';

class Nutrient {
  const Nutrient({
    required this.nutrientId,
    required this.nutrientCode,
    required this.nameAr,
    required this.nameEn,
    required this.nutrientGroup,
    required this.unitId,
    required this.measurementUnit,
    required this.description,
    required this.isActive,
  });

  static const groups = [
    'energy',
    'protein',
    'carbohydrate',
    'fat',
    'fiber',
    'vitamin',
    'mineral',
    'electrolyte',
    'water_fluid',
    'other',
  ];

  final int nutrientId;
  final String nutrientCode;
  final String nameAr;
  final String? nameEn;
  final String nutrientGroup;
  final int unitId;
  final MeasurementUnit measurementUnit;
  final String? description;
  final bool isActive;

  static Nutrient fromJson(Map<String, dynamic> json) {
    final unit = json['measurement_unit'];
    if (unit is! Map) {
      throw const FormatException('Missing nutrient measurement unit.');
    }

    return Nutrient(
      nutrientId: json['nutrient_id'] as int,
      nutrientCode: json['nutrient_code'] as String,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String?,
      nutrientGroup: json['nutrient_group'] as String,
      unitId: json['unit_id'] as int,
      measurementUnit: MeasurementUnit.fromJson(
        Map<String, dynamic>.from(unit),
      ),
      description: json['description'] as String?,
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : json['is_active']?.toString() == '1' ||
                json['is_active']?.toString().toLowerCase() == 'true',
    );
  }
}

class NutrientPage {
  const NutrientPage({
    required this.nutrients,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<Nutrient> nutrients;
  final int currentPage;
  final int lastPage;
  final int total;
}
