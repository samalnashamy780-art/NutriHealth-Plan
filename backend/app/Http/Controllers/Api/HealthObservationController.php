<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\HealthObservationResource;
use App\Models\HealthIndicator;
use App\Models\HealthObservation;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class HealthObservationController
{
    private const SOURCES = ['user', 'laboratory', 'practitioner', 'imported', 'other'];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'health_indicator_id' => ['nullable', 'integer', 'exists:health_indicators,health_indicator_id'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $observations = HealthObservation::query()
            ->where('user_id', $request->user()->getAuthIdentifier())
            ->when(isset($validated['health_indicator_id']), fn ($query) => $query->where(
                'health_indicator_id',
                $validated['health_indicator_id'],
            ))
            ->orderByDesc('measured_at')
            ->orderByDesc('observation_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => HealthObservationResource::collection($observations->items())->resolve($request),
            'meta' => [
                'current_page' => $observations->currentPage(),
                'per_page' => $observations->perPage(),
                'total' => $observations->total(),
                'last_page' => $observations->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $observation_id): JsonResponse
    {
        $observation = HealthObservation::query()
            ->where('user_id', $request->user()->getAuthIdentifier())
            ->findOrFail($observation_id);

        return response()->json([
            'data' => (new HealthObservationResource($observation))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'health_indicator_id' => ['required', 'integer', 'exists:health_indicators,health_indicator_id'],
            'value_numeric' => ['sometimes', 'nullable', 'numeric'],
            'value_text' => ['sometimes', 'nullable', 'string', 'max:10000'],
            'unit_id' => ['sometimes', 'nullable', 'integer', 'exists:measurement_units,unit_id'],
            'measured_at' => ['required', 'date'],
            'observation_source' => ['sometimes', 'string', Rule::in(self::SOURCES)],
            'notes' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ]);

        $indicator = HealthIndicator::query()->findOrFail($validated['health_indicator_id']);
        $this->validateValueShape($indicator, $validated);

        $userId = (int) $request->user()->getAuthIdentifier();
        $observation = DB::transaction(function () use ($validated, $indicator, $userId): HealthObservation {
            return HealthObservation::query()->create([
                'user_id' => $userId,
                'health_indicator_id' => $indicator->health_indicator_id,
                'value_kind' => $indicator->value_kind,
                'value_numeric' => $indicator->value_kind === 'numeric' ? $validated['value_numeric'] : null,
                'value_text' => $indicator->value_kind === 'text' ? $validated['value_text'] : null,
                'unit_id' => $indicator->value_kind === 'numeric' ? ($validated['unit_id'] ?? $indicator->default_unit_id) : null,
                'measured_at' => $validated['measured_at'],
                'observation_source' => $validated['observation_source'] ?? 'user',
                'notes' => $validated['notes'] ?? null,
                'recorded_by' => $userId,
            ]);
        });

        return response()->json([
            'data' => (new HealthObservationResource($observation))->resolve($request),
        ], 201);
    }

    public function destroy(Request $request, int $observation_id): JsonResponse
    {
        $observation = HealthObservation::query()
            ->where('user_id', $request->user()->getAuthIdentifier())
            ->findOrFail($observation_id);
        $observation->delete();

        return response()->json(null, 204);
    }

    private function validateValueShape(HealthIndicator $indicator, array $validated): void
    {
        if ($indicator->value_kind === 'numeric') {
            if (! array_key_exists('value_numeric', $validated) || $validated['value_numeric'] === null) {
                throw ValidationException::withMessages([
                    'value_numeric' => ['Numeric indicators require a numeric value.'],
                ]);
            }

            $unitId = $validated['unit_id'] ?? $indicator->default_unit_id;
            if ($indicator->default_unit_id !== null && (int) $unitId !== (int) $indicator->default_unit_id) {
                throw ValidationException::withMessages([
                    'unit_id' => ['The observation unit must match the indicator default unit.'],
                ]);
            }

            if ($unitId === null) {
                throw ValidationException::withMessages([
                    'unit_id' => ['Numeric observations require a unit.'],
                ]);
            }

            return;
        }

        if (! array_key_exists('value_text', $validated) || $validated['value_text'] === null) {
            throw ValidationException::withMessages([
                'value_text' => ['Text indicators require a text value.'],
            ]);
        }
        if (($validated['unit_id'] ?? null) !== null) {
            throw ValidationException::withMessages([
                'unit_id' => ['Text observations cannot include a unit.'],
            ]);
        }
    }
}
