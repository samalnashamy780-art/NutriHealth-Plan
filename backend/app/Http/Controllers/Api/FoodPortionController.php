<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\FoodPortionResource;
use App\Models\FoodItem;
use App\Models\FoodPortion;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class FoodPortionController
{
    private const FOOD_STATES = ['raw', 'cooked', 'dried', 'frozen', 'canned', 'other'];

    public function index(Request $request, int $food_item_id): JsonResponse
    {
        FoodItem::query()->findOrFail($food_item_id);
        $portions = FoodPortion::query()
            ->with('unit')
            ->where('food_item_id', $food_item_id)
            ->orderByDesc('is_default')
            ->orderBy('food_portion_id')
            ->get();

        return response()->json([
            'data' => FoodPortionResource::collection($portions)->resolve($request),
        ]);
    }

    public function show(Request $request, int $food_item_id, int $food_portion_id): JsonResponse
    {
        $portion = FoodPortion::query()
            ->with('unit')
            ->where('food_item_id', $food_item_id)
            ->findOrFail($food_portion_id);

        return response()->json([
            'data' => (new FoodPortionResource($portion))->resolve($request),
        ]);
    }

    public function store(Request $request, int $food_item_id): JsonResponse
    {
        $portion = DB::transaction(function () use ($request, $food_item_id): FoodPortion {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $validated = $request->validate($this->rules());
            $this->assertUniqueTuple($foodItem, $validated);

            if ($validated['is_default'] ?? false) {
                $this->unsetDefaultPortions($request, $foodItem);
            }

            $validated['data_release_id'] = $foodItem->data_release_id;
            $portion = $foodItem->portions()->create($validated);
            $this->recordChange(
                $request,
                $foodItem,
                $portion,
                'create',
                null,
                $this->snapshot($portion),
            );

            return $portion->load('unit');
        });

        return response()->json([
            'data' => (new FoodPortionResource($portion))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $food_item_id, int $food_portion_id): JsonResponse
    {
        $portion = DB::transaction(function () use ($request, $food_item_id, $food_portion_id): FoodPortion {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $portion = $foodItem->portions()->lockForUpdate()->findOrFail($food_portion_id);
            $oldData = $this->snapshot($portion);
            $validated = $request->validate($this->rules($portion));
            $this->assertUniqueTuple($foodItem, $validated, $portion);

            if ($validated['is_default'] ?? false) {
                $this->unsetDefaultPortions(
                    $request,
                    $foodItem,
                    $portion->food_portion_id,
                );
            }

            $portion->update($validated);
            $portion->refresh();
            $newData = $this->snapshot($portion);
            if ($oldData !== $newData) {
                $this->recordChange(
                    $request,
                    $foodItem,
                    $portion,
                    'update',
                    $oldData,
                    $newData,
                );
            }

            return $portion->load('unit');
        });

        return response()->json([
            'data' => (new FoodPortionResource($portion))->resolve($request),
        ]);
    }

    public function setDefault(Request $request, int $food_item_id, int $food_portion_id): JsonResponse
    {
        $portion = DB::transaction(function () use ($request, $food_item_id, $food_portion_id): FoodPortion {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $portion = $foodItem->portions()->lockForUpdate()->findOrFail($food_portion_id);
            $oldData = $this->snapshot($portion);

            $this->unsetDefaultPortions(
                $request,
                $foodItem,
                $portion->food_portion_id,
            );
            $portion->update(['is_default' => true]);
            $portion->refresh();
            $newData = $this->snapshot($portion);
            if ($oldData !== $newData) {
                $this->recordChange(
                    $request,
                    $foodItem,
                    $portion,
                    'update',
                    $oldData,
                    $newData,
                );
            }

            return $portion->load('unit');
        });

        return response()->json([
            'data' => (new FoodPortionResource($portion))->resolve($request),
        ]);
    }

    public function destroy(Request $request, int $food_item_id, int $food_portion_id): JsonResponse
    {
        DB::transaction(function () use ($request, $food_item_id, $food_portion_id): void {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $portion = $foodItem->portions()->lockForUpdate()->findOrFail($food_portion_id);
            $oldData = $this->snapshot($portion);
            $portion->delete();
            $this->recordChange(
                $request,
                $foodItem,
                $portion,
                'delete',
                $oldData,
                [],
            );
        });

        return response()->json(null, 204);
    }

    private function rules(?FoodPortion $portion = null): array
    {
        return [
            'unit_id' => [$portion === null ? 'required' : 'sometimes', 'integer', 'exists:measurement_units,unit_id'],
            'portion_label_ar' => [$portion === null ? 'required' : 'sometimes', 'string', 'max:120'],
            'portion_label_en' => ['sometimes', 'nullable', 'string', 'max:120'],
            'portion_quantity' => [
                $portion === null ? 'required' : 'sometimes',
                'numeric',
                'gt:0',
                'max:99999999.9999',
                'decimal:0,4',
            ],
            'food_state' => [$portion === null ? 'required' : 'sometimes', Rule::in(self::FOOD_STATES)],
            'grams_equivalent' => [
                $portion === null ? 'required' : 'sometimes',
                'numeric',
                'gt:0',
                'max:99999999.9999',
                'decimal:0,4',
            ],
            'data_release_id' => ['prohibited'],
            'is_default' => ['sometimes', 'boolean'],
        ];
    }

    private function assertUniqueTuple(
        FoodItem $foodItem,
        array $validated,
        ?FoodPortion $portion = null,
    ): void {
        if ($portion !== null
            && ! array_intersect(['unit_id', 'portion_quantity', 'food_state'], array_keys($validated))) {
            return;
        }

        $duplicate = DB::table('food_portions')
            ->where('food_item_id', $foodItem->food_item_id)
            ->where('data_release_id', $foodItem->data_release_id)
            ->where('unit_id', $validated['unit_id'] ?? $portion?->unit_id)
            ->where('portion_quantity', $validated['portion_quantity'] ?? $portion?->portion_quantity)
            ->where('food_state', $validated['food_state'] ?? $portion?->food_state)
            ->when(
                $portion !== null,
                fn ($query) => $query->where('food_portion_id', '!=', $portion->food_portion_id),
            )
            ->exists();

        if ($duplicate) {
            throw ValidationException::withMessages([
                'portion_quantity' => [
                    'The combination of unit, quantity, and food state has already been taken.',
                ],
            ]);
        }
    }

    private function ensureDraft(FoodItem $foodItem): void
    {
        if ($foodItem->release()->where('release_status', '!=', 'draft')->exists()) {
            throw new HttpResponseException(response()->json([
                'message' => 'Food portions can only be changed while their data release is a draft.',
                'code' => 'food_item_release_not_draft',
            ], 409));
        }
    }

    private function unsetDefaultPortions(
        Request $request,
        FoodItem $foodItem,
        ?int $exceptPortionId = null,
    ): void {
        $query = $foodItem->portions()
            ->where('is_default', true)
            ->lockForUpdate();
        if ($exceptPortionId !== null) {
            $query->where('food_portion_id', '!=', $exceptPortionId);
        }

        foreach ($query->get() as $portion) {
            $oldData = $this->snapshot($portion);
            $portion->update(['is_default' => false]);
            $portion->refresh();
            $this->recordChange(
                $request,
                $foodItem,
                $portion,
                'update',
                $oldData,
                $this->snapshot($portion),
            );
        }
    }

    private function snapshot(FoodPortion $portion): array
    {
        return [
            'food_portion_id' => $portion->food_portion_id,
            'food_item_id' => $portion->food_item_id,
            'unit_id' => $portion->unit_id,
            'portion_label_ar' => $portion->portion_label_ar,
            'portion_label_en' => $portion->portion_label_en,
            'portion_quantity' => $portion->portion_quantity,
            'food_state' => $portion->food_state,
            'grams_equivalent' => $portion->grams_equivalent,
            'data_release_id' => $portion->data_release_id,
            'is_default' => $portion->is_default,
        ];
    }

    private function recordChange(
        Request $request,
        FoodItem $foodItem,
        FoodPortion $portion,
        string $action,
        ?array $oldData,
        array $newData,
    ): void {
        $actorId = $request->user()?->getAuthIdentifier();
        if ($actorId === null) {
            throw new \LogicException('An authenticated actor is required to audit food-portion changes.');
        }

        DB::table('data_audit_events')->insert([
            'event_type' => 'change',
            'data_release_id' => $foodItem->data_release_id,
            'actor_user_id' => (int) $actorId,
            'entity_type' => 'food_portions',
            'entity_id' => $portion->food_portion_id,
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
