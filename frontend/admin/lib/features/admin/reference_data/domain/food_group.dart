class FoodGroup {
  const FoodGroup({
    required this.foodGroupId,
    required this.parentGroupId,
    required this.groupCode,
    required this.nameAr,
    required this.nameEn,
    required this.description,
    required this.displayOrder,
    required this.isActive,
  });

  final int foodGroupId;
  final int? parentGroupId;
  final String groupCode;
  final String nameAr;
  final String? nameEn;
  final String? description;
  final int displayOrder;
  final bool isActive;

  static FoodGroup fromJson(Map<String, dynamic> json) {
    return FoodGroup(
      foodGroupId: json['food_group_id'] as int,
      parentGroupId: json['parent_group_id'] as int?,
      groupCode: json['group_code'] as String,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String?,
      description: json['description'] as String?,
      displayOrder: json['display_order'] as int,
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : json['is_active']?.toString() == '1',
    );
  }
}
