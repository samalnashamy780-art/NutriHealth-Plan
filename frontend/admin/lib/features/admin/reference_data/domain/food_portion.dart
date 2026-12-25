class FoodPortionUnit {
  const FoodPortionUnit({
    required this.unitId,
    required this.unitCode,
    required this.nameAr,
    required this.symbol,
    required this.dimension,
  });

  final int unitId;
  final String unitCode;
  final String nameAr;
  final String symbol;
  final String dimension;

  static FoodPortionUnit fromJson(Map<String, dynamic> json) {
    return FoodPortionUnit(
      unitId: json['unit_id'] as int,
      unitCode: json['unit_code'] as String,
      nameAr: json['name_ar'] as String,
      symbol: json['symbol'] as String,
      dimension: json['dimension'] as String,
    );
  }
}

class FoodPortion {
  const FoodPortion({
    required this.foodPortionId,
    required this.foodItemId,
    required this.unitId,
    required this.measurementUnit,
    required this.portionLabelAr,
    required this.portionLabelEn,
    required this.portionQuantity,
    required this.foodState,
    required this.gramsEquivalent,
    required this.dataReleaseId,
    required this.isDefault,
  });

  final int foodPortionId;
  final int foodItemId;
  final int unitId;
  final FoodPortionUnit measurementUnit;
  final String portionLabelAr;
  final String? portionLabelEn;
  final double portionQuantity;
  final String foodState;
  final double gramsEquivalent;
  final int dataReleaseId;
  final bool isDefault;

  static FoodPortion fromJson(Map<String, dynamic> json) {
    final unit = json['measurement_unit'];
    if (unit is! Map) {
      throw const FormatException(
        'Food portion response has no measurement unit.',
      );
    }

    return FoodPortion(
      foodPortionId: json['food_portion_id'] as int,
      foodItemId: json['food_item_id'] as int,
      unitId: json['unit_id'] as int,
      measurementUnit: FoodPortionUnit.fromJson(
        Map<String, dynamic>.from(unit),
      ),
      portionLabelAr: json['portion_label_ar'] as String,
      portionLabelEn: json['portion_label_en'] as String?,
      portionQuantity: _parseDecimal(json['portion_quantity']),
      foodState: json['food_state'] as String,
      gramsEquivalent: _parseDecimal(json['grams_equivalent']),
      dataReleaseId: json['data_release_id'] as int,
      isDefault: _parseBool(json['is_default']),
    );
  }

  static double _parseDecimal(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.parse(value);
    throw const FormatException('Food portion decimal value is invalid.');
  }

  static bool _parseBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return false;
  }
}
