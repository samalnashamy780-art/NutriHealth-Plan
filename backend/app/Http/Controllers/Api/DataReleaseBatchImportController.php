<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DataReleaseBatchImportController extends Controller
{
    public function import(Request $request, int $data_release_id): JsonResponse
    {
        $release = DB::table('data_releases')
            ->where('data_release_id', $data_release_id)
            ->first();

        abort_if($release === null, 404);

        if ($release->release_status !== 'draft') {
            return response()->json([
                'message' => 'Batch import is allowed only for draft releases.',
            ], 409);
        }

        $rows = $request->input('food_items');
        if (! is_array($rows) || $rows === []) {
            return response()->json([
                'message' => 'Provide a non-empty food_items array.',
                'blocking_errors' => [
                    ['row' => 0, 'field' => 'food_items', 'message' => 'Must be a non-empty array.'],
                ],
                'warnings' => [],
            ], 422);
        }

        $existingCodes = DB::table('food_items')
            ->whereNotNull('food_code')
            ->pluck('food_code')
            ->map(fn ($c) => (string) $c)
            ->all();
        $existingCodesSet = array_flip($existingCodes);

        $existingNamesInRelease = DB::table('food_items')
            ->where('data_release_id', $data_release_id)
            ->pluck('name_ar')
            ->map(fn ($n) => trim((string) $n))
            ->all();
        $existingNamesSet = array_flip($existingNamesInRelease);

        $validGroupIds = array_flip(
            DB::table('food_groups')->pluck('food_group_id')->map(fn ($id) => (int) $id)->all()
        );

        $blockingErrors = [];
        $warnings = [];
        $seenCodes = [];
        $normalizedRows = [];

        foreach (array_values($rows) as $index => $row) {
            $rowNumber = $index + 1;
            if (! is_array($row)) {
                $blockingErrors[] = [
                    'row' => $rowNumber,
                    'field' => 'row',
                    'message' => 'Each row must be an object.',
                ];

                continue;
            }

            $nameAr = isset($row['name_ar']) ? trim((string) $row['name_ar']) : '';
            if ($nameAr === '') {
                $blockingErrors[] = [
                    'row' => $rowNumber,
                    'field' => 'name_ar',
                    'message' => 'Arabic name is required.',
                ];
            } elseif (isset($existingNamesSet[$nameAr])) {
                $warnings[] = [
                    'row' => $rowNumber,
                    'field' => 'name_ar',
                    'message' => "Potential duplicate name in this release: {$nameAr}",
                ];
            }

            $foodCode = isset($row['food_code']) && trim((string) $row['food_code']) !== ''
                ? trim((string) $row['food_code'])
                : null;
            if ($foodCode !== null) {
                if (isset($existingCodesSet[$foodCode]) || isset($seenCodes[$foodCode])) {
                    $blockingErrors[] = [
                        'row' => $rowNumber,
                        'field' => 'food_code',
                        'message' => "Duplicate food_code: {$foodCode}",
                    ];
                }
                $seenCodes[$foodCode] = true;
            }

            $foodGroupId = isset($row['food_group_id']) && $row['food_group_id'] !== null && $row['food_group_id'] !== ''
                ? (int) $row['food_group_id']
                : null;
            if ($foodGroupId !== null && ! isset($validGroupIds[$foodGroupId])) {
                $blockingErrors[] = [
                    'row' => $rowNumber,
                    'field' => 'food_group_id',
                    'message' => "Unknown food_group_id: {$foodGroupId}",
                ];
            }

            $normalizedRows[] = [
                'food_code' => $foodCode,
                'name_ar' => $nameAr,
                'name_en' => isset($row['name_en']) && trim((string) $row['name_en']) !== ''
                    ? trim((string) $row['name_en'])
                    : null,
                'food_group_id' => $foodGroupId,
                'description' => isset($row['description']) && trim((string) $row['description']) !== ''
                    ? trim((string) $row['description'])
                    : null,
                'data_release_id' => $data_release_id,
                'is_active' => array_key_exists('is_active', $row) ? (bool) $row['is_active'] : true,
            ];
        }

        if ($blockingErrors !== []) {
            return response()->json([
                'message' => 'Batch validation failed. No records were imported.',
                'blocking_errors' => $blockingErrors,
                'warnings' => $warnings,
            ], 422);
        }

        $importedCount = DB::transaction(function () use ($normalizedRows): int {
            $now = now();
            $toInsert = array_map(
                fn (array $row): array => [
                    ...$row,
                    'created_at' => $now,
                    'updated_at' => $now,
                ],
                $normalizedRows
            );
            DB::table('food_items')->insert($toInsert);

            return count($toInsert);
        });

        return response()->json([
            'data' => [
                'data_release_id' => $data_release_id,
                'imported_count' => $importedCount,
                'warnings' => $warnings,
            ],
        ], 201);
    }
}
