<?php

namespace App\Http\Controllers\Api;

use App\Models\DiseaseStage;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DiseaseStageController
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'health_condition_id' => ['nullable', 'integer', 'exists:health_conditions,health_condition_id'],
            'data_source_id' => ['nullable', 'integer', 'exists:data_sources,data_source_id'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $stages = DiseaseStage::query()
            ->when(isset($validated['health_condition_id']), fn ($query) => $query->where('health_condition_id', $validated['health_condition_id']))
            ->when(isset($validated['data_source_id']), fn ($query) => $query->where('data_source_id', $validated['data_source_id']))
            ->orderBy('health_condition_id')
            ->orderBy('display_order')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json(['data' => $stages->items(), 'meta' => [
            'current_page' => $stages->currentPage(),
            'per_page' => $stages->perPage(),
            'total' => $stages->total(),
            'last_page' => $stages->lastPage(),
        ]]);
    }

    public function show(int $disease_stage_id): JsonResponse
    {
        return response()->json([
            'data' => DiseaseStage::query()->findOrFail($disease_stage_id),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->rules());
        $stage = DiseaseStage::query()->create($validated);

        return response()->json(['data' => $stage], 201);
    }

    public function update(Request $request, int $disease_stage_id): JsonResponse
    {
        $stage = DiseaseStage::query()->findOrFail($disease_stage_id);
        $stage->update($request->validate($this->rules($disease_stage_id)));

        return response()->json(['data' => $stage]);
    }

    private function rules(?int $stageId = null): array
    {
        $rules = [
            'health_condition_id' => [$stageId === null ? 'required' : 'sometimes', 'integer', 'exists:health_conditions,health_condition_id'],
            'classification_system' => [$stageId === null ? 'required' : 'sometimes', 'string', 'max:60', 'regex:/^[a-z0-9_]+$/D'],
            'stage_code' => [$stageId === null ? 'required' : 'sometimes', 'string', 'max:60'],
            'name_ar' => [$stageId === null ? 'required' : 'sometimes', 'required', 'string', 'max:180'],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:180'],
            'stage_definition_notes' => ['sometimes', 'nullable', 'string'],
            'display_order' => ['sometimes', 'integer'],
            'data_source_id' => [$stageId === null ? 'required' : 'sometimes', 'integer', 'exists:data_sources,data_source_id'],
        ];

        return $rules;
    }
}
