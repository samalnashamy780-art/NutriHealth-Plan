<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\FoodNutrientValueResource;
use App\Models\FoodItem;
use App\Models\FoodNutrientValue;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class FoodNutrientValueController
{
    private const FOOD_STATES = ['raw', 'cooked', 'dried', 'frozen', 'canned', 'other'];

    public function index(Request $request, int $food_item_id): JsonResponse
    {
        FoodItem::query()->findOrFail($food_item_id);
        $values = FoodNutrientValue::query()
            ->with(['nutrient.unit', 'foodItem.release.dataSource'])
            ->where('food_item_id', $food_item_id)
            ->orderBy('nutrient_id')
            ->orderBy('food_state')
            ->orderBy('basis_g')
            ->get();

        return response()->json([
            'data' => FoodNutrientValueResource::collection($values)->resolve($request),
        ]);
    }

    public function show(
        Request $request,
        int $food_item_id,
        int $food_nutrient_value_id,
    ): JsonResponse {
        $value = FoodNutrientValue::query()
            ->with(['nutrient.unit', 'foodItem.release.dataSource'])
            ->where('food_item_id', $food_item_id)
            ->findOrFail($food_nutrient_value_id);

        return response()->json([
            'data' => (new FoodNutrientValueResource($value))->resolve($request),
        ]);
    }

    public function store(Request $request, int $food_item_id): JsonResponse
    {
        $value = DB::transaction(function () use ($request, $food_item_id): FoodNutrientValue {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $validated = $request->validate($this->rules());
            $this->assertUniqueTuple($foodItem, $validated);

            $validated['food_item_id'] = $foodItem->food_item_id;
            $validated['data_release_id'] = $foodItem->data_release_id;
            $value = $foodItem->nutrientValues()->create($validated);
            $this->recordChange(
                $request,
                $foodItem,
                $value,
                'create',
                null,
                $this->snapshot($value),
            );

            return $value->load(['nutrient.unit', 'foodItem.release.dataSource']);
        });

        return response()->json([
            'data' => (new FoodNutrientValueResource($value))->resolve($request),
        ], 201);
    }

    public function update(
        Request $request,
        int $food_item_id,
        int $food_nutrient_value_id,
    ): JsonResponse {
        $value = DB::transaction(function () use (
            $request,
            $food_item_id,
            $food_nutrient_value_id,
        ): FoodNutrientValue {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $value = $foodItem->nutrientValues()
                ->lockForUpdate()
                ->findOrFail($food_nutrient_value_id);
            $oldData = $this->snapshot($value);
            $validated = $request->validate($this->rules($value));
            $this->assertUniqueTuple($foodItem, $validated, $value);

            $value->update($validated);
            $value->refresh();
            $newData = $this->snapshot($value);
            if ($oldData !== $newData) {
                $this->recordChange(
                    $request,
                    $foodItem,
                    $value,
                    'update',
                    $oldData,
                    $newData,
                );
            }

            return $value->load(['nutrient.unit', 'foodItem.release.dataSource']);
        });

        return response()->json([
            'data' => (new FoodNutrientValueResource($value))->resolve($request),
        ]);
    }

    public function destroy(
        Request $request,
        int $food_item_id,
        int $food_nutrient_value_id,
    ): JsonResponse {
        DB::transaction(function () use (
            $request,
            $food_item_id,
            $food_nutrient_value_id,
        ): void {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $value = $foodItem->nutrientValues()
                ->lockForUpdate()
                ->findOrFail($food_nutrient_value_id);
            $oldData = $this->snapshot($value);
            $value->delete();
            $this->recordChange(
                $request,
                $foodItem,
                $value,
                'delete',
                $oldData,
                [],
            );
        });

        return response()->json(null, 204);
    }

    private function rules(?FoodNutrientValue $value = null): array
    {
        return [
            'nutrient_id' => [
                $value === null ? 'required' : 'sometimes',
                'integer',
                Rule::exists('nutrients', 'nutrient_id')
                    ->where(fn (Builder $query) => $query->where('is_active', true)),
            ],
            'food_state' => [
                $value === null ? 'required' : 'sometimes',
                Rule::in(self::FOOD_STATES),
            ],
            'nutrient_amount' => [
                $value === null ? 'required' : 'sometimes',
                'numeric',
                'gte:0',
                'max:9999999999.99999999',
                'decimal:0,8',
            ],
            'basis_g' => [
                $value === null ? 'required' : 'sometimes',
                'numeric',
                'gt:0',
                'max:9999999.999',
                'decimal:0,3',
            ],
            'data_release_id' => ['prohibited'],
            'quality_note' => ['sometimes', 'nullable', 'string', 'max:16000'],
        ];
    }

    private function assertUniqueTuple(
        FoodItem $foodItem,
        array $validated,
        ?FoodNutrientValue $value = null,
    ): void {
        if ($value !== null
            && ! array_intersect(['nutrient_id', 'food_state', 'basis_g'], array_keys($validated))) {
            return;
        }

        $duplicate = DB::table('food_nutrient_values')
            ->where('food_item_id', $foodItem->food_item_id)
            ->where('nutrient_id', $validated['nutrient_id'] ?? $value?->nutrient_id)
            ->where('food_state', $validated['food_state'] ?? $value?->food_state)
            ->where('basis_g', $validated['basis_g'] ?? $value?->basis_g)
            ->where('data_release_id', $foodItem->data_release_id)
            ->when(
                $value !== null,
                fn ($query) => $query->where(
                    'food_nutrient_value_id',
                    '!=',
                    $value->food_nutrient_value_id,
                ),
            )
            ->exists();

        if ($duplicate) {
            throw ValidationException::withMessages([
                'nutrient_id' => [
                    'A value for this nutrient, state, and basis already exists for the food item.',
                ],
            ]);
        }
    }

    private function ensureDraft(FoodItem $foodItem): void
    {
        if ($foodItem->release()->where('release_status', '!=', 'draft')->exists()) {
            throw new HttpResponseException(response()->json([
                'message' => 'Food nutrient values can only be changed while their data release is a draft.',
                'code' => 'food_item_release_not_draft',
            ], 409));
        }
    }

    private function snapshot(FoodNutrientValue $value): array
    {
        return [
            'food_nutrient_value_id' => $value->food_nutrient_value_id,
            'food_item_id' => $value->food_item_id,
            'nutrient_id' => $value->nutrient_id,
            'food_state' => $value->food_state,
            'nutrient_amount' => (string) $value->nutrient_amount,
            'basis_g' => (string) $value->basis_g,
            'data_release_id' => $value->data_release_id,
            'quality_note' => $value->quality_note,
        ];
    }

    private function recordChange(
        Request $request,
        FoodItem $foodItem,
        FoodNutrientValue $value,
        string $action,
        ?array $oldData,
        array $newData,
    ): void {
        $actorId = $request->user()?->getAuthIdentifier();
        if ($actorId === null) {
            throw new \LogicException('An authenticated actor is required to audit nutrient-value changes.');
        }

        DB::table('data_audit_events')->insert([
            'event_type' => 'change',
            'data_release_id' => $foodItem->data_release_id,
            'actor_user_id' => (int) $actorId,
            'entity_type' => 'food_nutrient_values',
            'entity_id' => $value->food_nutrient_value_id,
            'action_name' => $action,
            'old_data' => $oldData === null
                ? null
                : json_encode($oldData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            'new_data' => json_encode(
                $newData,
                JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR,
            ),
        ]);
    }
}
