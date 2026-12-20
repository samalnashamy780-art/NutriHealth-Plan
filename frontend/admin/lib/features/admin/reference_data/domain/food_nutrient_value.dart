import 'nutrient.dart';

class FoodNutrientValue {
  const FoodNutrientValue({
    required this.foodNutrientValueId,
    required this.foodItemId,
    required this.nutrientId,
    required this.nutrient,
    required this.foodState,
    required this.nutrientAmount,
    required this.basisG,
    required this.dataReleaseId,
    required this.dataReleaseVersion,
    required this.dataSourceName,
    required this.qualityNote,
  });

  static const foodStates = [
    'raw',
    'cooked',
    'dried',
    'frozen',
    'canned',
    'other',
  ];

  final int foodNutrientValueId;
  final int foodItemId;
  final int nutrientId;
  final Nutrient nutrient;
  final String foodState;
  final String nutrientAmount;
  final String basisG;
  final int dataReleaseId;
  final String dataReleaseVersion;
  final String dataSourceName;
  final String? qualityNote;

  static FoodNutrientValue fromJson(Map<String, dynamic> json) {
    final nutrient = json['nutrient'];
    if (nutrient is! Map) {
      throw const FormatException('Food nutrient value has no nutrient.');
    }
    final release = json['data_release'];
    if (release is! Map || release['data_source'] is! Map) {
      throw const FormatException('Food nutrient value has no source release.');
    }
    final source = Map<String, dynamic>.from(release['data_source'] as Map);

    return FoodNutrientValue(
      foodNutrientValueId: json['food_nutrient_value_id'] as int,
      foodItemId: json['food_item_id'] as int,
      nutrientId: json['nutrient_id'] as int,
      nutrient: Nutrient.fromJson(Map<String, dynamic>.from(nutrient)),
      foodState: json['food_state'] as String,
      nutrientAmount: _decimalString(json['nutrient_amount']),
      basisG: _decimalString(json['basis_g']),
      dataReleaseId: json['data_release_id'] as int,
      dataReleaseVersion: release['version_label'] as String,
      dataSourceName: source['source_name'] as String,
      qualityNote: json['quality_note'] as String?,
    );
  }

  static String _decimalString(Object? value) {
    if (value is String) return value;
    if (value is num) return value.toString();
    throw const FormatException('Food nutrient value decimal is invalid.');
  }
}
