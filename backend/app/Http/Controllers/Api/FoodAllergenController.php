<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\FoodAllergenResource;
use App\Models\FoodAllergen;
use App\Models\FoodItem;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class FoodAllergenController
{
    private const PRESENCE_TYPES = ['contains', 'may_contain', 'derived_from'];

    public function index(Request $request, int $food_item_id): JsonResponse
    {
        FoodItem::query()->findOrFail($food_item_id);
        $links = FoodAllergen::query()
            ->with(['allergen', 'foodItem.release.dataSource'])
            ->where('food_item_id', $food_item_id)
            ->orderBy('allergen_id')
            ->orderBy('presence_type')
            ->get();

        return response()->json([
            'data' => FoodAllergenResource::collection($links)->resolve($request),
        ]);
    }

    public function show(
        Request $request,
        int $food_item_id,
        int $food_allergen_id,
    ): JsonResponse {
        $link = FoodAllergen::query()
            ->with(['allergen', 'foodItem.release.dataSource'])
            ->where('food_item_id', $food_item_id)
            ->findOrFail($food_allergen_id);

        return response()->json([
            'data' => (new FoodAllergenResource($link))->resolve($request),
        ]);
    }

    public function store(Request $request, int $food_item_id): JsonResponse
    {
        $link = DB::transaction(function () use ($request, $food_item_id): FoodAllergen {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $validated = $request->validate($this->rules());
            $this->assertUniqueTuple($foodItem, $validated);

            $validated['food_item_id'] = $foodItem->food_item_id;
            $validated['data_release_id'] = $foodItem->data_release_id;
            $link = $foodItem->allergenLinks()->create($validated);
            $this->recordChange(
                $request,
                $foodItem,
                $link,
                'create',
                null,
                $this->snapshot($link),
            );

            return $link->load([
                'allergen',
                'foodItem.release.dataSource',
            ]);
        });

        return response()->json([
            'data' => (new FoodAllergenResource($link))->resolve($request),
        ], 201);
    }

    public function update(
        Request $request,
        int $food_item_id,
        int $food_allergen_id,
    ): JsonResponse {
        $link = DB::transaction(function () use (
            $request,
            $food_item_id,
            $food_allergen_id,
        ): FoodAllergen {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $link = $foodItem->allergenLinks()
                ->lockForUpdate()
                ->findOrFail($food_allergen_id);
            $oldData = $this->snapshot($link);
            $validated = $request->validate($this->rules($link));
            $this->assertUniqueTuple($foodItem, $validated, $link);

            $link->update($validated);
            $link->refresh();
            $newData = $this->snapshot($link);
            if ($oldData !== $newData) {
                $this->recordChange(
                    $request,
                    $foodItem,
                    $link,
                    'update',
                    $oldData,
                    $newData,
                );
            }

            return $link->load([
                'allergen',
                'foodItem.release.dataSource',
            ]);
        });

        return response()->json([
            'data' => (new FoodAllergenResource($link))->resolve($request),
        ]);
    }

    public function destroy(
        Request $request,
        int $food_item_id,
        int $food_allergen_id,
    ): Response {
        DB::transaction(function () use (
            $request,
            $food_item_id,
            $food_allergen_id,
        ): void {
            $foodItem = FoodItem::query()->lockForUpdate()->findOrFail($food_item_id);
            $this->ensureDraft($foodItem);
            $link = $foodItem->allergenLinks()
                ->lockForUpdate()
                ->findOrFail($food_allergen_id);
            $oldData = $this->snapshot($link);
            $link->delete();
            $this->recordChange(
                $request,
                $foodItem,
                $link,
                'delete',
                $oldData,
                null,
            );
        });

        return response()->noContent();
    }

    private function rules(?FoodAllergen $link = null): array
    {
        $allergenExists = Rule::exists('allergens', 'allergen_id')
            ->where(function (Builder $query) use ($link): void {
                $query->where('is_active', true);
                if ($link !== null) {
                    $query->orWhere('allergen_id', $link->allergen_id);
                }
            });

        return [
            'allergen_id' => [
                $link === null ? 'required' : 'sometimes',
                'integer',
                $allergenExists,
            ],
            'presence_type' => [
                $link === null ? 'required' : 'sometimes',
                Rule::in(self::PRESENCE_TYPES),
            ],
            'data_release_id' => ['prohibited'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:16000'],
        ];
    }

    private function assertUniqueTuple(
        FoodItem $foodItem,
        array $validated,
        ?FoodAllergen $link = null,
    ): void {
        if ($link !== null
            && ! array_intersect(['allergen_id', 'presence_type'], array_keys($validated))) {
            return;
        }

        $duplicate = DB::table('food_allergens')
            ->where('food_item_id', $foodItem->food_item_id)
            ->where('allergen_id', $validated['allergen_id'] ?? $link?->allergen_id)
            ->where('presence_type', $validated['presence_type'] ?? $link?->presence_type)
            ->where('data_release_id', $foodItem->data_release_id)
            ->when(
                $link !== null,
                fn ($query) => $query->where(
                    'food_allergen_id',
                    '!=',
                    $link->food_allergen_id,
                ),
            )
            ->exists();

        if ($duplicate) {
            throw ValidationException::withMessages([
                'allergen_id' => [
                    'This allergen presence is already recorded for the food item.',
                ],
            ]);
        }
    }

    private function ensureDraft(FoodItem $foodItem): void
    {
        if ($foodItem->release()->where('release_status', '!=', 'draft')->exists()) {
            throw new HttpResponseException(response()->json([
                'message' => 'Food allergen links can only be changed while their data release is a draft.',
                'code' => 'food_item_release_not_draft',
            ], 409));
        }
    }

    private function snapshot(FoodAllergen $link): array
    {
        return [
            'food_allergen_id' => $link->food_allergen_id,
            'food_item_id' => $link->food_item_id,
            'allergen_id' => $link->allergen_id,
            'presence_type' => $link->presence_type,
            'data_release_id' => $link->data_release_id,
            'notes' => $link->notes,
        ];
    }

    private function recordChange(
        Request $request,
        FoodItem $foodItem,
        FoodAllergen $link,
        string $action,
        ?array $oldData,
        ?array $newData,
    ): void {
        $actorId = $request->user()?->getAuthIdentifier();
        if ($actorId === null) {
            throw new \LogicException('An authenticated actor is required to audit food-allergen changes.');
        }

        DB::table('data_audit_events')->insert([
            'event_type' => 'change',
            'data_release_id' => $foodItem->data_release_id,
            'actor_user_id' => (int) $actorId,
            'entity_type' => 'food_allergens',
            'entity_id' => $link->food_allergen_id,
            'action_name' => $action,
            'old_data' => $oldData === null
                ? null
                : json_encode($oldData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            'new_data' => $newData === null
                ? null
                : json_encode($newData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
        ]);
    }
}
