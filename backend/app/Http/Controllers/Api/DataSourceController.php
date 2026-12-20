<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\DataSourceResource;
use App\Models\DataSource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class DataSourceController
{
    private const PUBLISHER_TYPES = [
        'government',
        'international_body',
        'professional_society',
        'academic',
        'commercial',
        'internal',
        'other',
    ];

    private const SOURCE_TYPES = [
        'food_database',
        'nutrient_reference',
        'guideline',
        'literature',
        'other',
    ];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'publisher_type' => ['nullable', 'string', Rule::in(self::PUBLISHER_TYPES)],
            'source_type' => ['nullable', 'string', Rule::in(self::SOURCE_TYPES)],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $sources = DataSource::query()
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('source_code', 'like', "%{$search}%")
                        ->orWhere('source_name', 'like', "%{$search}%")
                        ->orWhere('publisher', 'like', "%{$search}%");
                });
            })
            ->when(
                isset($validated['publisher_type']),
                fn ($query) => $query->where('publisher_type', $validated['publisher_type']),
            )
            ->when(
                isset($validated['source_type']),
                fn ($query) => $query->where('source_type', $validated['source_type']),
            )
            ->orderBy('source_name')
            ->orderBy('data_source_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => DataSourceResource::collection($sources->items())->resolve($request),
            'meta' => [
                'current_page' => $sources->currentPage(),
                'per_page' => $sources->perPage(),
                'total' => $sources->total(),
                'last_page' => $sources->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $data_source_id): JsonResponse
    {
        $source = DataSource::query()->findOrFail($data_source_id);

        return response()->json([
            'data' => (new DataSourceResource($source))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->rules());
        $validated['publisher_type'] ??= 'other';
        $validated['source_type'] ??= 'other';

        $source = DB::transaction(function () use ($request, $validated): DataSource {
            $source = DataSource::query()->create($validated);
            $this->recordChange($request, $source, 'create', null, $this->snapshot($source));

            return $source;
        });

        return response()->json([
            'data' => (new DataSourceResource($source))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $data_source_id): JsonResponse
    {
        $validated = $request->validate($this->rules($data_source_id));
        if ($validated === []) {
            throw ValidationException::withMessages([
                'source_name' => ['Provide at least one data-source field to update.'],
            ]);
        }

        $source = DB::transaction(function () use ($request, $validated, $data_source_id): DataSource {
            $source = DataSource::query()->lockForUpdate()->findOrFail($data_source_id);
            $oldData = $this->snapshot($source);
            $source->update($validated);
            $this->recordChange($request, $source, 'update', $oldData, $this->snapshot($source));

            return $source;
        });

        return response()->json([
            'data' => (new DataSourceResource($source))->resolve($request),
        ]);
    }

    private function rules(?int $dataSourceId = null): array
    {
        $sourceCodeRule = Rule::unique('data_sources', 'source_code');
        if ($dataSourceId !== null) {
            $sourceCodeRule->ignore($dataSourceId, 'data_source_id');
        }

        return [
            'source_code' => ['sometimes', 'nullable', 'string', 'max:80', $sourceCodeRule],
            'source_name' => [
                $dataSourceId === null ? 'required' : 'sometimes',
                'required',
                'string',
                'max:220',
            ],
            'publisher' => ['sometimes', 'nullable', 'string', 'max:220'],
            'publisher_type' => ['sometimes', 'string', Rule::in(self::PUBLISHER_TYPES)],
            'description' => ['sometimes', 'nullable', 'string', 'max:10000'],
            'source_type' => ['sometimes', 'string', Rule::in(self::SOURCE_TYPES)],
            'publication_year' => ['sometimes', 'nullable', 'integer', 'between:1900,2100'],
            'source_url' => ['sometimes', 'nullable', 'url', 'max:2048'],
            'citation_text' => ['sometimes', 'nullable', 'string', 'max:10000'],
            'accessed_on' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'license_note' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ];
    }

    private function snapshot(DataSource $source): array
    {
        return [
            'data_source_id' => $source->data_source_id,
            'source_code' => $source->source_code,
            'source_name' => $source->source_name,
            'publisher' => $source->publisher,
            'publisher_type' => $source->publisher_type,
            'description' => $source->description,
            'source_type' => $source->source_type,
            'publication_year' => $source->publication_year,
            'source_url' => $source->source_url,
            'citation_text' => $source->citation_text,
            'accessed_on' => $source->accessed_on?->toDateString(),
            'license_note' => $source->license_note,
        ];
    }

    private function recordChange(
        Request $request,
        DataSource $source,
        string $action,
        ?array $oldData,
        array $newData,
    ): void {
        $actorId = $request->user()?->getAuthIdentifier();
        if ($actorId === null) {
            throw new \LogicException('An authenticated actor is required to audit data-source changes.');
        }

        DB::table('data_audit_events')->insert([
            'event_type' => 'change',
            'actor_user_id' => (int) $actorId,
            'entity_type' => 'data_sources',
            'entity_id' => $source->data_source_id,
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
