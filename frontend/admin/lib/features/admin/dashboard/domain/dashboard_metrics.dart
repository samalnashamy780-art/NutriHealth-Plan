class DashboardMetrics {
  const DashboardMetrics({
    required this.foodItems,
    required this.activeFoodItems,
    required this.recipes,
    required this.criteria,
    required this.dataReleases,
    required this.pendingReviews,
    required this.users,
    required this.foodItemsWithNutrients,
    required this.foodItemsWithPortions,
    required this.foodItemsWithAllergens,
    required this.foodItemsMissingNutrients,
    required this.foodItemsMissingAllergens,
    required this.recipesPendingReview,
  });

  final int foodItems;
  final int activeFoodItems;
  final int recipes;
  final int criteria;
  final int dataReleases;
  final int pendingReviews;
  final int users;
  final int foodItemsWithNutrients;
  final int foodItemsWithPortions;
  final int foodItemsWithAllergens;
  final int foodItemsMissingNutrients;
  final int foodItemsMissingAllergens;
  final int recipesPendingReview;

  double get nutrientsCompletionRatio =>
      foodItems == 0 ? 0 : (foodItemsWithNutrients / foodItems).clamp(0, 1);

  double get portionsCompletionRatio =>
      foodItems == 0 ? 0 : (foodItemsWithPortions / foodItems).clamp(0, 1);

  double get allergensCompletionRatio =>
      foodItems == 0 ? 0 : (foodItemsWithAllergens / foodItems).clamp(0, 1);

  factory DashboardMetrics.fromJson(Map<String, dynamic> json) {
    final counts = Map<String, dynamic>.from(json['counts'] as Map);
    final quality = Map<String, dynamic>.from(json['quality'] as Map);
    return DashboardMetrics(
      foodItems: (counts['food_items'] as num).toInt(),
      activeFoodItems: (counts['active_food_items'] as num).toInt(),
      recipes: (counts['recipes'] as num).toInt(),
      criteria: (counts['criteria'] as num).toInt(),
      dataReleases: (counts['data_releases'] as num).toInt(),
      pendingReviews: (counts['pending_reviews'] as num).toInt(),
      users: (counts['users'] as num).toInt(),
      foodItemsWithNutrients: (quality['food_items_with_nutrients'] as num)
          .toInt(),
      foodItemsWithPortions: (quality['food_items_with_portions'] as num)
          .toInt(),
      foodItemsWithAllergens: (quality['food_items_with_allergens'] as num)
          .toInt(),
      foodItemsMissingNutrients: (quality['food_items_missing_nutrients'] as num)
          .toInt(),
      foodItemsMissingAllergens: (quality['food_items_missing_allergens'] as num)
          .toInt(),
      recipesPendingReview: (quality['recipes_pending_review'] as num).toInt(),
    );
  }
}
