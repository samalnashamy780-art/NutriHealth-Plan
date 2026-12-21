class Recipe {
  const Recipe({
    required this.recipeId,
    required this.dishId,
    required this.recipeTitleAr,
    required this.recipeTitleEn,
    required this.versionNo,
    required this.yieldServings,
    required this.yieldWeightG,
    required this.preparationText,
    required this.dataReleaseId,
    required this.approvalStatus,
    required this.isActive,
  });

  final int recipeId;
  final int dishId;
  final String recipeTitleAr;
  final String? recipeTitleEn;
  final int versionNo;
  final num yieldServings;
  final num? yieldWeightG;
  final String? preparationText;
  final int dataReleaseId;
  final String approvalStatus;
  final bool isActive;

  static num _number(dynamic value) {
    if (value is num) return value;
    return num.parse(value as String);
  }

  static Recipe fromJson(Map<String, dynamic> json) => Recipe(
    recipeId: json['recipe_id'] as int,
    dishId: json['dish_id'] as int,
    recipeTitleAr: json['recipe_title_ar'] as String,
    recipeTitleEn: json['recipe_title_en'] as String?,
    versionNo: json['version_no'] as int,
    yieldServings: _number(json['yield_servings']),
    yieldWeightG: json['yield_weight_g'] == null
        ? null
        : _number(json['yield_weight_g']),
    preparationText: json['preparation_text'] as String?,
    dataReleaseId: json['data_release_id'] as int,
    approvalStatus: json['approval_status'] as String,
    isActive: json['is_active'] == null ? true : json['is_active'] as bool,
  );
}
