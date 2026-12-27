<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class LibraryExportController extends Controller
{
    /**
     * @var array<int, string>
     */
    private const TABLES = [
        'data_sources',
        'data_releases',
        'measurement_units',
        'nutrients',
        'food_groups',
        'allergens',
        'health_conditions',
        'disease_stages',
        'health_indicators',
        'food_items',
        'food_portions',
        'food_nutrient_values',
        'food_allergens',
        'dishes',
        'recipes',
        'recipe_ingredients',
        'nutrient_criteria',
        'indicator_criteria',
    ];

    public function export(Request $request): JsonResponse
    {
        $section = $request->query('section');
        if (is_string($section) && $section !== '') {
            if (! in_array($section, self::TABLES, true)) {
                return response()->json([
                    'message' => 'Unknown library section.',
                    'allowed_sections' => self::TABLES,
                ], 422);
            }
            $tables = [$section];
        } else {
            $tables = self::TABLES;
        }

        $library = [];
        foreach ($tables as $table) {
            $library[$table] = DB::table($table)->get()->all();
        }

        return response()->json([
            'data' => [
                'exported_at' => now()->toISOString(),
                'sections' => $tables,
                'library' => $library,
            ],
        ]);
    }
}
