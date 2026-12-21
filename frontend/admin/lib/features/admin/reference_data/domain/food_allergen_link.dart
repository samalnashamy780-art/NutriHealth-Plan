import 'allergen.dart';

class FoodAllergenLink {
  const FoodAllergenLink({
    required this.foodAllergenId,
    required this.foodItemId,
    required this.allergenId,
    required this.allergen,
    required this.presenceType,
    required this.dataReleaseId,
    required this.dataReleaseVersion,
    required this.dataSourceName,
    required this.notes,
  });

  static const presenceTypes = ['contains', 'may_contain', 'derived_from'];

  final int foodAllergenId;
  final int foodItemId;
  final int allergenId;
  final Allergen allergen;
  final String presenceType;
  final int dataReleaseId;
  final String dataReleaseVersion;
  final String dataSourceName;
  final String? notes;

  static FoodAllergenLink fromJson(Map<String, dynamic> json) {
    final allergen = json['allergen'];
    if (allergen is! Map) {
      throw const FormatException('Food allergen link has no allergen.');
    }
    final release = json['data_release'];
    if (release is! Map || release['data_source'] is! Map) {
      throw const FormatException('Food allergen link has no source release.');
    }
    final source = Map<String, dynamic>.from(release['data_source'] as Map);

    return FoodAllergenLink(
      foodAllergenId: json['food_allergen_id'] as int,
      foodItemId: json['food_item_id'] as int,
      allergenId: json['allergen_id'] as int,
      allergen: Allergen.fromJson(Map<String, dynamic>.from(allergen)),
      presenceType: json['presence_type'] as String,
      dataReleaseId: json['data_release_id'] as int,
      dataReleaseVersion: release['version_label'] as String,
      dataSourceName: source['source_name'] as String,
      notes: json['notes'] as String?,
    );
  }
}
