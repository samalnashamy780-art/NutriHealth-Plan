class Dish {
  const Dish({
    required this.dishId,
    required this.dishCode,
    required this.nameAr,
    required this.nameEn,
    required this.description,
    required this.isActive,
    required this.ratingCount,
    required this.ratingSum,
    required this.ratingAverage,
  });

  final int dishId;
  final String? dishCode;
  final String nameAr;
  final String? nameEn;
  final String? description;
  final bool isActive;
  final int ratingCount;
  final int ratingSum;
  final double? ratingAverage;

  static Dish fromJson(Map<String, dynamic> json) {
    return Dish(
      dishId: json['dish_id'] as int,
      dishCode: json['dish_code'] as String?,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String?,
      description: json['description'] as String?,
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : json['is_active']?.toString() == '1',
      ratingCount: json['rating_count'] as int,
      ratingSum: json['rating_sum'] as int,
      ratingAverage: (json['rating_average'] as num?)?.toDouble(),
    );
  }
}
