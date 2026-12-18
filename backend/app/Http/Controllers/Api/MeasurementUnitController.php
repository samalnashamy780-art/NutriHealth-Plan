<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\MeasurementUnitResource;
use App\Models\MeasurementUnit;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class MeasurementUnitController
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'dimension' => ['nullable', 'string', 'in:mass,volume,count,energy,length,pressure,time,mass_concentration,molar_concentration,percentage,ratio,rate,biological_activity,other'],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $units = MeasurementUnit::query()
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('unit_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when(isset($validated['dimension']), fn ($query) => $query->where('dimension', $validated['dimension']))
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('unit_code')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => MeasurementUnitResource::collection($units->items())->resolve($request),
            'meta' => [
                'current_page' => $units->currentPage(),
                'per_page' => $units->perPage(),
                'total' => $units->total(),
                'last_page' => $units->lastPage(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $this->validateCreate($request);
        $validated['is_active'] ??= true;
        $this->validateBaseUnit(
            $validated['base_unit_code'],
            $validated['dimension'],
            $validated['unit_code'],
        );

        try {
            $unit = MeasurementUnit::query()->create($validated);
            $unit->refresh();
        } catch (QueryException $exception) {
            throw ValidationException::withMessages([
                'base_unit_code' => ['The base unit could not be linked to this dimension.'],
            ], previous: $exception);
        }

        return response()->json([
            'data' => (new MeasurementUnitResource($unit))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $unit_id): JsonResponse
    {
        $measurementUnit = MeasurementUnit::query()->findOrFail($unit_id);
        $validated = $request->validate([
            'name_ar' => ['sometimes', 'required', 'string', 'max:100'],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:100'],
            'symbol' => ['sometimes', 'required', 'string', 'max:30'],
            'dimension' => ['sometimes', 'required', 'string', 'in:mass,volume,count,energy,length,pressure,time,mass_concentration,molar_concentration,percentage,ratio,rate,biological_activity,other'],
            'factor_to_base' => ['sometimes', 'required', 'numeric', 'gt:0'],
            'base_unit_code' => ['sometimes', 'required', 'string', 'max:30'],
            'is_active' => ['sometimes', 'required', 'boolean'],
        ]);

        $dimension = $validated['dimension'] ?? $measurementUnit->dimension;
        $baseUnitCode = $validated['base_unit_code'] ?? $measurementUnit->base_unit_code;
        $this->validateBaseUnit(
            $baseUnitCode,
            $dimension,
            $measurementUnit->unit_code,
        );

        try {
            $measurementUnit->update($validated);
            $measurementUnit->refresh();
        } catch (QueryException $exception) {
            throw ValidationException::withMessages([
                'base_unit_code' => ['The base unit could not be linked to this dimension.'],
            ], previous: $exception);
        }

        return response()->json([
            'data' => (new MeasurementUnitResource($measurementUnit))->resolve($request),
        ]);
    }

    public function import(Request $request): JsonResponse
    {
        $request->validate([
            'file' => ['required', 'file', 'max:5120'],
        ]);

        $file = $request->file('file');
        $handle = fopen($file->getRealPath(), 'rb');
        if ($handle === false) {
            throw ValidationException::withMessages([
                'file' => ['The CSV file could not be read.'],
            ]);
        }

        $headers = fgetcsv($handle);
        if ($headers !== null) {
            $headers[0] = preg_replace('/^\xEF\xBB\xBF/', '', $headers[0] ?? '');
        }

        $expectedHeaders = [
            'unit_code',
            'name_ar',
            'name_en',
            'symbol',
            'dimension',
            'factor_to_base',
            'base_unit_code',
            'is_active',
        ];

        if ($headers !== $expectedHeaders) {
            fclose($handle);
            throw ValidationException::withMessages([
                'file' => ['CSV headers must be exactly: '.implode(',', $expectedHeaders).'.'],
            ]);
        }

        $rows = [];
        $rowErrors = [];
        $line = 1;
        $dimensions = [
            'mass',
            'volume',
            'count',
            'energy',
            'length',
            'pressure',
            'time',
            'mass_concentration',
            'molar_concentration',
            'percentage',
            'ratio',
            'rate',
            'biological_activity',
            'other',
        ];
        $codes = [];

        while (($values = fgetcsv($handle)) !== false) {
            $line++;
            if ($values === [null] || $values === []) {
                continue;
            }
            if (count($values) !== count($expectedHeaders)) {
                $rowErrors[] = ['row' => $line, 'message' => 'Expected 8 columns.'];

                continue;
            }

            $row = array_combine($expectedHeaders, $values);
            $rowErrorsForLine = [];
            if ($row['unit_code'] === '' || strlen($row['unit_code']) > 30) {
                $rowErrorsForLine[] = 'unit_code is required and must not exceed 30 characters.';
            }
            if (isset($codes[$row['unit_code']])) {
                $rowErrorsForLine[] = 'unit_code appears more than once.';
            }
            $codes[$row['unit_code']] = true;
            if ($row['name_ar'] === '' || strlen($row['name_ar']) > 100) {
                $rowErrorsForLine[] = 'name_ar is required and must not exceed 100 characters.';
            }
            if (strlen($row['symbol']) > 30 || $row['symbol'] === '') {
                $rowErrorsForLine[] = 'symbol is required and must not exceed 30 characters.';
            }
            if (! in_array($row['dimension'], $dimensions, true)) {
                $rowErrorsForLine[] = 'dimension is invalid.';
            }
            if (! is_numeric($row['factor_to_base']) || (float) $row['factor_to_base'] <= 0) {
                $rowErrorsForLine[] = 'factor_to_base must be a positive number.';
            }
            if ($row['base_unit_code'] === '' || strlen($row['base_unit_code']) > 30) {
                $rowErrorsForLine[] = 'base_unit_code is required.';
            }
            if (! in_array(strtolower($row['is_active']), ['true', 'false', '1', '0'], true)) {
                $rowErrorsForLine[] = 'is_active must be true or false.';
            }

            if ($rowErrorsForLine !== []) {
                $rowErrors[] = ['row' => $line, 'messages' => $rowErrorsForLine];

                continue;
            }

            $rows[] = [
                'unit_code' => $row['unit_code'],
                'name_ar' => $row['name_ar'],
                'name_en' => $row['name_en'] === '' ? null : $row['name_en'],
                'symbol' => $row['symbol'],
                'dimension' => $row['dimension'],
                'factor_to_base' => (float) $row['factor_to_base'],
                'base_unit_code' => $row['base_unit_code'],
                'is_active' => in_array(strtolower($row['is_active']), ['true', '1'], true),
            ];
        }
        fclose($handle);

        $importCodes = [];
        $importDimensions = [];
        foreach ($rows as $row) {
            $importCodes[$row['unit_code']] = true;
            $importDimensions[$row['unit_code']] = $row['dimension'];
        }

        foreach ($rows as $row) {
            $baseCode = $row['base_unit_code'];
            if ($baseCode === $row['unit_code']) {
                continue;
            }
            $baseDimension = $importDimensions[$baseCode]
                ?? MeasurementUnit::query()->where('unit_code', $baseCode)->value('dimension');
            if ($baseDimension !== $row['dimension']) {
                $rowErrors[] = [
                    'row' => array_search($row, $rows, true) + 2,
                    'messages' => ['base_unit_code must exist and use the selected dimension.'],
                ];
            }
        }

        if ($rowErrors !== []) {
            throw ValidationException::withMessages([
                'file' => ['CSV contains invalid rows.'],
            ]);
        }

        $ordered = $this->orderImportRows($rows);
        $inserted = 0;
        $updated = 0;

        DB::transaction(function () use ($ordered, &$inserted, &$updated): void {
            foreach ($ordered as $row) {
                $existing = MeasurementUnit::query()
                    ->where('unit_code', $row['unit_code'])
                    ->exists();
                MeasurementUnit::query()->updateOrCreate(
                    ['unit_code' => $row['unit_code']],
                    $row,
                );
                if ($existing) {
                    $updated++;
                } else {
                    $inserted++;
                }
            }
        });

        return response()->json([
            'data' => [
                'filename' => $file->getClientOriginalName(),
                'accepted_rows' => count($rows),
                'inserted_rows' => $inserted,
                'updated_rows' => $updated,
                'rejected_rows' => 0,
            ],
        ]);
    }

    private function orderImportRows(array $rows): array
    {
        $byCode = [];
        foreach ($rows as $row) {
            $byCode[$row['unit_code']] = $row;
        }

        $ordered = [];
        $remaining = $byCode;
        while ($remaining !== []) {
            $progress = false;
            foreach ($remaining as $code => $row) {
                $baseCode = $row['base_unit_code'];
                if ($baseCode === $code
                    || ! isset($remaining[$baseCode])
                    || isset($ordered[$baseCode])) {
                    $ordered[$code] = $row;
                    unset($remaining[$code]);
                    $progress = true;
                }
            }
            if (! $progress) {
                throw ValidationException::withMessages([
                    'file' => ['CSV base_unit_code dependencies contain a cycle.'],
                ]);
            }
        }

        return array_values($ordered);
    }

    private function validateCreate(Request $request): array
    {
        return $request->validate([
            'unit_code' => ['required', 'string', 'max:30', 'unique:measurement_units,unit_code'],
            'name_ar' => ['required', 'string', 'max:100'],
            'name_en' => ['nullable', 'string', 'max:100'],
            'symbol' => ['required', 'string', 'max:30'],
            'dimension' => ['required', 'string', 'in:mass,volume,count,energy,length,pressure,time,mass_concentration,molar_concentration,percentage,ratio,rate,biological_activity,other'],
            'factor_to_base' => ['required', 'numeric', 'gt:0'],
            'base_unit_code' => ['required', 'string', 'max:30'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
    }

    private function validateBaseUnit(
        string $baseUnitCode,
        string $dimension,
        string $unitCode,
    ): void {
        if ($baseUnitCode === $unitCode) {
            return;
        }

        $exists = MeasurementUnit::query()
            ->where('unit_code', $baseUnitCode)
            ->where('dimension', $dimension)
            ->exists();

        if (! $exists) {
            throw ValidationException::withMessages([
                'base_unit_code' => ['The base unit must exist and use the selected dimension.'],
            ]);
        }
    }
}
