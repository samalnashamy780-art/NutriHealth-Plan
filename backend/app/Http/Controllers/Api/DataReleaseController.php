<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\DataReleaseResource;
use App\Models\DataRelease;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpException;

class DataReleaseController
{
    private const STATUSES = [
        'draft',
        'in_review',
        'approved',
        'published',
        'rejected',
        'archived',
    ];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'data_source_id' => ['nullable', 'integer', 'exists:data_sources,data_source_id'],
            'release_status' => ['nullable', 'string', Rule::in(self::STATUSES)],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $releases = DataRelease::query()
            ->with('dataSource')
            ->when(isset($validated['data_source_id']), fn (Builder $query) => $query->where(
                'data_source_id',
                $validated['data_source_id'],
            ))
            ->when(isset($validated['release_status']), fn (Builder $query) => $query->where(
                'release_status',
                $validated['release_status'],
            ))
            ->when(isset($validated['search']), function (Builder $query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function (Builder $query) use ($search): void {
                    $query->where('version_label', 'like', "%{$search}%")
                        ->orWhereHas('dataSource', function (Builder $query) use ($search): void {
                            $query->where('source_code', 'like', "%{$search}%")
                                ->orWhere('source_name', 'like', "%{$search}%");
                        });
                });
            })
            ->orderByDesc('imported_at')
            ->orderByDesc('data_release_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => DataReleaseResource::collection($releases->items())->resolve($request),
            'meta' => [
                'current_page' => $releases->currentPage(),
                'per_page' => $releases->perPage(),
                'total' => $releases->total(),
                'last_page' => $releases->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $data_release_id): JsonResponse
    {
        $release = DataRelease::query()
            ->with('dataSource')
            ->findOrFail($data_release_id);

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'data_source_id' => ['required', 'integer', 'exists:data_sources,data_source_id'],
            'version_label' => [
                'required',
                'string',
                'max:100',
                Rule::unique('data_releases', 'version_label')
                    ->where(fn ($query) => $query->where('data_source_id', $request->input('data_source_id'))),
            ],
            'release_date' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:10000'],
            'release_status' => ['prohibited'],
            'published_at' => ['prohibited'],
        ]);

        $release = DB::transaction(function () use ($request, $validated): DataRelease {
            $release = DataRelease::query()->create($validated);
            $release->refresh()->load('dataSource');
            $this->recordChange($request, $release, 'create', null, $this->snapshot($release));

            return $release;
        });

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $data_release_id): JsonResponse
    {
        $release = DB::transaction(function () use ($request, $data_release_id): DataRelease {
            $release = DataRelease::query()
                ->lockForUpdate()
                ->findOrFail($data_release_id);

            if ($release->release_status !== 'draft') {
                throw new HttpException(409, 'Only draft data releases can be edited.');
            }

            $validated = $request->validate([
                'data_source_id' => ['prohibited'],
                'version_label' => [
                    'sometimes',
                    'required',
                    'string',
                    'max:100',
                    Rule::unique('data_releases', 'version_label')
                        ->where(fn ($query) => $query->where('data_source_id', $release->data_source_id))
                        ->ignore($release->data_release_id, 'data_release_id'),
                ],
                'release_date' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
                'notes' => ['sometimes', 'nullable', 'string', 'max:10000'],
                'release_status' => ['prohibited'],
                'published_at' => ['prohibited'],
            ]);

            if ($validated === []) {
                throw ValidationException::withMessages([
                    'version_label' => ['Provide at least one draft data-release field to update.'],
                ]);
            }

            $oldData = $this->snapshot($release);
            $release->update($validated);
            $release->load('dataSource');
            $this->recordChange($request, $release, 'update', $oldData, $this->snapshot($release));

            return $release;
        });

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ]);
    }

    private function snapshot(DataRelease $release): array
    {
        return [
            'data_release_id' => $release->data_release_id,
            'data_source_id' => $release->data_source_id,
            'version_label' => $release->version_label,
            'release_date' => $release->release_date?->toDateString(),
            'release_status' => $release->release_status,
            'notes' => $release->notes,
        ];
    }

    private function recordChange(
        Request $request,
        DataRelease $release,
        string $action,
        ?array $oldData,
        array $newData,
    ): void {
        $actorId = $request->user()?->getAuthIdentifier();
        if ($actorId === null) {
            throw new \LogicException('An authenticated actor is required to audit data-release changes.');
        }

        DB::table('data_audit_events')->insert([
            'event_type' => 'change',
            'data_release_id' => $release->data_release_id,
            'actor_user_id' => (int) $actorId,
            'entity_type' => 'data_releases',
            'entity_id' => $release->data_release_id,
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
