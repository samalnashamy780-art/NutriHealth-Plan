<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\DataReleaseResource;
use App\Models\DataRelease;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpKernel\Exception\HttpException;

class DataReleaseGovernanceController
{
    public function validation(Request $request, int $data_release_id): JsonResponse
    {
        $release = DataRelease::query()->with('dataSource')->findOrFail($data_release_id);

        return response()->json([
            'data' => [
                'data_release_id' => $release->data_release_id,
                'release_status' => $release->release_status,
                'submission' => $this->validationReport($release, 'submission'),
                'publication' => $this->validationReport($release, 'publication'),
            ],
        ]);
    }

    public function submit(Request $request, int $data_release_id): JsonResponse
    {
        $release = DB::transaction(function () use ($request, $data_release_id): DataRelease {
            $release = DataRelease::query()->lockForUpdate()->findOrFail($data_release_id);
            $this->assertStatus($release, ['draft']);
            $this->assertValid($release, 'submission');

            $oldData = $this->snapshot($release);
            $release->release_status = 'in_review';
            $release->save();
            $release->load('dataSource');
            $this->recordChange($request, $release, 'update', $oldData, $this->snapshot($release));

            return $release;
        });

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ]);
    }

    public function review(Request $request, int $data_release_id): JsonResponse
    {
        $validated = $request->validate([
            'decision' => ['required', 'string', Rule::in(['approved', 'rejected', 'needs_changes'])],
            'comments' => ['required', 'string', 'min:3', 'max:5000'],
        ]);

        $release = DB::transaction(function () use ($request, $validated, $data_release_id): DataRelease {
            $release = DataRelease::query()->lockForUpdate()->findOrFail($data_release_id);
            $this->assertStatus($release, ['in_review']);
            $actorId = (int) $request->user()->getAuthIdentifier();
            $creatorId = $this->creatorId($release);

            if ($creatorId !== null && $creatorId === $actorId) {
                throw new HttpException(409, 'The data-release creator cannot review or approve this release.');
            }

            $oldData = $this->snapshot($release);
            $release->release_status = match ($validated['decision']) {
                'approved' => 'approved',
                'rejected' => 'rejected',
                'needs_changes' => 'draft',
            };
            $release->save();
            $release->load('dataSource');

            DB::table('data_audit_events')->insert([
                'event_type' => 'review',
                'data_release_id' => $release->data_release_id,
                'actor_user_id' => $actorId,
                'entity_type' => 'data_releases',
                'entity_id' => $release->data_release_id,
                'action_name' => null,
                'review_decision' => $validated['decision'],
                'comments' => $validated['comments'],
                'old_data' => json_encode($oldData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
                'new_data' => json_encode($this->snapshot($release), JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            ]);

            return $release;
        });

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ]);
    }

    public function returnToDraft(Request $request, int $data_release_id): JsonResponse
    {
        $release = DB::transaction(function () use ($request, $data_release_id): DataRelease {
            $release = DataRelease::query()->lockForUpdate()->findOrFail($data_release_id);
            $this->assertStatus($release, ['rejected']);

            $oldData = $this->snapshot($release);
            $release->release_status = 'draft';
            $release->save();
            $release->load('dataSource');
            $this->recordChange($request, $release, 'update', $oldData, $this->snapshot($release));

            return $release;
        });

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ]);
    }

    public function publish(Request $request, int $data_release_id): JsonResponse
    {
        $release = DB::transaction(function () use ($request, $data_release_id): DataRelease {
            $release = DataRelease::query()->lockForUpdate()->findOrFail($data_release_id);
            $this->assertStatus($release, ['approved']);
            $this->assertValid($release, 'publication');

            $oldData = $this->snapshot($release);
            $release->release_status = 'published';
            $release->published_at = now();
            $release->save();
            $release->load('dataSource');

            DB::table('data_audit_events')->insert([
                'event_type' => 'publish',
                'data_release_id' => $release->data_release_id,
                'actor_user_id' => (int) $request->user()->getAuthIdentifier(),
                'entity_type' => 'data_releases',
                'entity_id' => $release->data_release_id,
                'action_name' => null,
                'review_decision' => null,
                'comments' => null,
                'old_data' => json_encode($oldData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
                'new_data' => json_encode($this->snapshot($release), JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            ]);

            return $release;
        });

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ]);
    }

    public function archive(Request $request, int $data_release_id): JsonResponse
    {
        $release = DB::transaction(function () use ($request, $data_release_id): DataRelease {
            $release = DataRelease::query()->lockForUpdate()->findOrFail($data_release_id);
            $this->assertStatus($release, ['published']);

            $oldData = $this->snapshot($release);
            $release->release_status = 'archived';
            $release->save();
            $release->load('dataSource');

            DB::table('data_audit_events')->insert([
                'event_type' => 'archive',
                'data_release_id' => $release->data_release_id,
                'actor_user_id' => (int) $request->user()->getAuthIdentifier(),
                'entity_type' => 'data_releases',
                'entity_id' => $release->data_release_id,
                'action_name' => null,
                'review_decision' => null,
                'comments' => null,
                'old_data' => json_encode($oldData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
                'new_data' => json_encode($this->snapshot($release), JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            ]);

            return $release;
        });

        return response()->json([
            'data' => (new DataReleaseResource($release))->resolve($request),
        ]);
    }

    private function assertStatus(DataRelease $release, array $statuses): void
    {
        if (! in_array($release->release_status, $statuses, true)) {
            throw new HttpException(
                409,
                sprintf('Data release status must be one of [%s].', implode(', ', $statuses)),
            );
        }
    }

    private function assertValid(DataRelease $release, string $stage): void
    {
        $report = $this->validationReport($release, $stage);
        if (! $report['valid']) {
            throw new HttpException(
                422,
                'Release validation failed: '.implode(
                    '; ',
                    array_column($report['blockers'], 'message'),
                ),
            );
        }
    }

    private function validationReport(DataRelease $release, string $stage): array
    {
        $blockers = [];
        $release->loadMissing('dataSource');

        if (trim((string) $release->version_label) === '') {
            $blockers[] = [
                'code' => 'release_version_missing',
                'message' => 'A release version label is required.',
            ];
        }

        if ($release->dataSource === null || trim((string) $release->dataSource->source_name) === '') {
            $blockers[] = [
                'code' => 'release_source_missing',
                'message' => 'The release source and source name are required.',
            ];
        }

        if ($stage === 'publication') {
            $latestReview = DB::table('data_audit_events')
                ->where('data_release_id', $release->data_release_id)
                ->where('event_type', 'review')
                ->whereNotNull('review_decision')
                ->orderByDesc('event_at')
                ->orderByDesc('audit_event_id')
                ->first();

            if ($latestReview === null || $latestReview->review_decision !== 'approved') {
                $blockers[] = [
                    'code' => 'approved_review_missing',
                    'message' => 'The latest recorded review decision must approve the release.',
                ];
            }
        }

        return [
            'valid' => $blockers === [],
            'blockers' => $blockers,
        ];
    }

    private function creatorId(DataRelease $release): ?int
    {
        $creatorId = DB::table('data_audit_events')
            ->where('data_release_id', $release->data_release_id)
            ->where('event_type', 'change')
            ->where('action_name', 'create')
            ->where('entity_type', 'data_releases')
            ->orderBy('audit_event_id')
            ->value('actor_user_id');

        return $creatorId === null ? null : (int) $creatorId;
    }

    private function snapshot(DataRelease $release): array
    {
        return [
            'data_release_id' => $release->data_release_id,
            'data_source_id' => $release->data_source_id,
            'version_label' => $release->version_label,
            'release_date' => $release->release_date?->toDateString(),
            'release_status' => $release->release_status,
            'published_at' => $release->published_at?->toIso8601String(),
            'notes' => $release->notes,
        ];
    }

    private function recordChange(
        Request $request,
        DataRelease $release,
        string $action,
        array $oldData,
        array $newData,
    ): void {
        DB::table('data_audit_events')->insert([
            'event_type' => 'change',
            'data_release_id' => $release->data_release_id,
            'actor_user_id' => (int) $request->user()->getAuthIdentifier(),
            'entity_type' => 'data_releases',
            'entity_id' => $release->data_release_id,
            'action_name' => $action,
            'review_decision' => null,
            'comments' => null,
            'old_data' => json_encode($oldData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
            'new_data' => json_encode($newData, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR),
        ]);
    }
}
