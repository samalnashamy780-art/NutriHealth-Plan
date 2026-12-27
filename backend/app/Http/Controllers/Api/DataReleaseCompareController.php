<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DataReleaseCompareController extends Controller
{
    public function compare(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'base_release_id' => ['required', 'integer', 'exists:data_releases,data_release_id'],
            'target_release_id' => ['required', 'integer', 'exists:data_releases,data_release_id', 'different:base_release_id'],
        ]);

        $baseId = (int) $validated['base_release_id'];
        $targetId = (int) $validated['target_release_id'];

        $base = DB::table('data_releases')->where('data_release_id', $baseId)->first();
        $target = DB::table('data_releases')->where('data_release_id', $targetId)->first();

        if ($base->data_source_id !== $target->data_source_id) {
            return response()->json([
                'message' => 'Both releases must belong to the same data source.',
            ], 422);
        }

        $foodsDiff = $this->diffRecords(
            baseRows: DB::table('food_items')
                ->where('data_release_id', $baseId)
                ->get(['food_code', 'name_ar', 'name_en', 'food_group_id', 'is_active'])
                ->all(),
            targetRows: DB::table('food_items')
                ->where('data_release_id', $targetId)
                ->get(['food_code', 'name_ar', 'name_en', 'food_group_id', 'is_active'])
                ->all(),
            keyResolver: fn (object $row): string => trim((string) ($row->name_en ?: $row->name_ar)),
            fields: ['food_code', 'name_ar', 'name_en', 'food_group_id', 'is_active'],
        );

        $criteriaDiff = $this->diffRecords(
            baseRows: DB::table('nutrient_criteria')
                ->where('data_release_id', $baseId)
                ->get(['criterion_code', 'target_value', 'value_min', 'value_max', 'upper_limit_value'])
                ->all(),
            targetRows: DB::table('nutrient_criteria')
                ->where('data_release_id', $targetId)
                ->get(['criterion_code', 'target_value', 'value_min', 'value_max', 'upper_limit_value'])
                ->all(),
            keyResolver: fn (object $row): string => (string) $row->criterion_code,
            fields: ['target_value', 'value_min', 'value_max', 'upper_limit_value'],
        );

        return response()->json([
            'data' => [
                'base_release' => [
                    'data_release_id' => (int) $base->data_release_id,
                    'version_label' => $base->version_label,
                    'release_status' => $base->release_status,
                ],
                'target_release' => [
                    'data_release_id' => (int) $target->data_release_id,
                    'version_label' => $target->version_label,
                    'release_status' => $target->release_status,
                ],
                'summary' => [
                    'added' => count($foodsDiff['added']) + count($criteriaDiff['added']),
                    'modified' => count($foodsDiff['modified']) + count($criteriaDiff['modified']),
                    'removed' => count($foodsDiff['removed']) + count($criteriaDiff['removed']),
                ],
                'food_items' => $foodsDiff,
                'nutrient_criteria' => $criteriaDiff,
            ],
        ]);
    }

    /**
     * @param  array<int, object>  $baseRows
     * @param  array<int, object>  $targetRows
     * @param  callable(object): string  $keyResolver
     * @param  array<int, string>  $fields
     * @return array{added: array<int, string>, removed: array<int, string>, modified: array<int, array<string, mixed>>}
     */
    private function diffRecords(array $baseRows, array $targetRows, callable $keyResolver, array $fields): array
    {
        $baseMap = [];
        foreach ($baseRows as $row) {
            $baseMap[$keyResolver($row)] = $row;
        }

        $targetMap = [];
        foreach ($targetRows as $row) {
            $targetMap[$keyResolver($row)] = $row;
        }

        $added = [];
        $removed = [];
        $modified = [];

        foreach ($targetMap as $key => $targetRow) {
            if (! array_key_exists($key, $baseMap)) {
                $added[] = $key;

                continue;
            }
            $baseRow = $baseMap[$key];
            $changes = [];
            foreach ($fields as $field) {
                $before = $baseRow->{$field};
                $after = $targetRow->{$field};
                if ((string) $before !== (string) $after) {
                    $changes[] = [
                        'field' => $field,
                        'before' => $before,
                        'after' => $after,
                    ];
                }
            }
            if ($changes !== []) {
                $modified[] = [
                    'key' => $key,
                    'changes' => $changes,
                ];
            }
        }

        foreach (array_keys($baseMap) as $key) {
            if (! array_key_exists($key, $targetMap)) {
                $removed[] = $key;
            }
        }

        return [
            'added' => $added,
            'removed' => $removed,
            'modified' => $modified,
        ];
    }
}
