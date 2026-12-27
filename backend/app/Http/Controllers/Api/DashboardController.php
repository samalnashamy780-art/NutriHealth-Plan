<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class DashboardController extends Controller
{
    public function show(): JsonResponse
    {
        $foodItemsTotal = DB::table('food_items')->count();
        $activeFoodItems = DB::table('food_items')->where('is_active', true)->count();
        $recipesTotal = DB::table('recipes')->count();
        $criteriaTotal = DB::table('nutrient_criteria')->count()
            + DB::table('indicator_criteria')->count();
        $releasesTotal = DB::table('data_releases')->count();
        $pendingReviews = DB::table('data_releases')
            ->where('release_status', 'in_review')
            ->count();
        $usersTotal = DB::table('app_users')->count();

        $foodsWithNutrients = DB::table('food_nutrient_values')
            ->distinct()
            ->count('food_item_id');
        $foodsWithPortions = DB::table('food_portions')
            ->distinct()
            ->count('food_item_id');
        $foodsWithAllergens = DB::table('food_allergens')
            ->distinct()
            ->count('food_item_id');

        $recipesPendingReview = DB::table('recipes')
            ->where('approval_status', 'in_review')
            ->count();

        return response()->json([
            'data' => [
                'counts' => [
                    'food_items' => $foodItemsTotal,
                    'active_food_items' => $activeFoodItems,
                    'recipes' => $recipesTotal,
                    'criteria' => $criteriaTotal,
                    'data_releases' => $releasesTotal,
                    'pending_reviews' => $pendingReviews,
                    'users' => $usersTotal,
                ],
                'quality' => [
                    'food_items_with_nutrients' => $foodsWithNutrients,
                    'food_items_with_portions' => $foodsWithPortions,
                    'food_items_with_allergens' => $foodsWithAllergens,
                    'food_items_missing_nutrients' => max(0, $foodItemsTotal - $foodsWithNutrients),
                    'food_items_missing_allergens' => max(0, $foodItemsTotal - $foodsWithAllergens),
                    'recipes_pending_review' => $recipesPendingReview,
                ],
            ],
        ]);
    }
}
