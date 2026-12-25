class FoodItem {
  const FoodItem({
    required this.foodItemId,
    required this.foodCode,
    required this.nameAr,
    required this.nameEn,
    required this.foodGroupId,
    required this.foodGroupNameAr,
    required this.description,
    required this.dataReleaseId,
    required this.dataReleaseVersion,
    required this.releaseStatus,
    required this.isActive,
  });

  final int foodItemId;
  final String? foodCode;
  final String nameAr;
  final String? nameEn;
  final int? foodGroupId;
  final String? foodGroupNameAr;
  final String? description;
  final int dataReleaseId;
  final String dataReleaseVersion;
  final String releaseStatus;
  final bool isActive;

  static FoodItem fromJson(Map<String, dynamic> json) {
    final group = json['food_group'] as Map<String, dynamic>?;
    final release = json['data_release'] as Map<String, dynamic>?;
    if (release == null) {
      throw const FormatException('Food item response has no data release.');
    }

    return FoodItem(
      foodItemId: json['food_item_id'] as int,
      foodCode: json['food_code'] as String?,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String?,
      foodGroupId: json['food_group_id'] as int?,
      foodGroupNameAr: group?['name_ar'] as String?,
      description: json['description'] as String?,
      dataReleaseId: json['data_release_id'] as int,
      dataReleaseVersion: release['version_label'] as String,
      releaseStatus: release['release_status'] as String,
      isActive: _parseBool(json['is_active']),
    );
  }

  static bool _parseBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return false;
  }
}
