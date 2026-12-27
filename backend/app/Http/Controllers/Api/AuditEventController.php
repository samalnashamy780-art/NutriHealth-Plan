<?php

namespace App\Http\Controllers\Api;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AuditEventController
{
    private const EVENT_TYPES = ['import', 'change', 'review', 'publish', 'archive'];

    private const REVIEW_DECISIONS = ['approved', 'rejected', 'needs_changes'];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'data_release_id' => ['nullable', 'integer', 'exists:data_releases,data_release_id'],
            'event_type' => ['nullable', 'string', Rule::in(self::EVENT_TYPES)],
            'review_decision' => ['nullable', 'string', Rule::in(self::REVIEW_DECISIONS)],
            'entity_type' => ['nullable', 'string', 'max:40'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $events = DB::table('data_audit_events')
            ->leftJoin('app_users', 'app_users.user_id', '=', 'data_audit_events.actor_user_id')
            ->select([
                'data_audit_events.*',
                'app_users.full_name as actor_name',
                'app_users.email as actor_email',
            ])
            ->when(
                isset($validated['data_release_id']),
                fn ($query) => $query->where('data_audit_events.data_release_id', $validated['data_release_id']),
            )
            ->when(
                isset($validated['event_type']),
                fn ($query) => $query->where('data_audit_events.event_type', $validated['event_type']),
            )
            ->when(
                isset($validated['review_decision']),
                fn ($query) => $query->where('data_audit_events.review_decision', $validated['review_decision']),
            )
            ->when(
                isset($validated['entity_type']),
                fn ($query) => $query->where('data_audit_events.entity_type', $validated['entity_type']),
            )
            ->orderByDesc('data_audit_events.event_at')
            ->orderByDesc('data_audit_events.audit_event_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => collect($events->items())->map(fn (object $event): array => $this->serialize($event))->all(),
            'meta' => [
                'current_page' => $events->currentPage(),
                'per_page' => $events->perPage(),
                'total' => $events->total(),
                'last_page' => $events->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $audit_event_id): JsonResponse
    {
        $event = DB::table('data_audit_events')
            ->leftJoin('app_users', 'app_users.user_id', '=', 'data_audit_events.actor_user_id')
            ->select([
                'data_audit_events.*',
                'app_users.full_name as actor_name',
                'app_users.email as actor_email',
            ])
            ->where('data_audit_events.audit_event_id', $audit_event_id)
            ->first();

        abort_if($event === null, 404);

        return response()->json([
            'data' => $this->serialize($event),
        ]);
    }

    public function export(Request $request): JsonResponse|StreamedResponse
    {
        $validated = $request->validate([
            'format' => ['nullable', 'string', Rule::in(['json', 'csv'])],
            'data_release_id' => ['nullable', 'integer', 'exists:data_releases,data_release_id'],
            'event_type' => ['nullable', 'string', Rule::in(self::EVENT_TYPES)],
            'review_decision' => ['nullable', 'string', Rule::in(self::REVIEW_DECISIONS)],
            'entity_type' => ['nullable', 'string', 'max:40'],
        ]);

        $events = DB::table('data_audit_events')
            ->leftJoin('app_users', 'app_users.user_id', '=', 'data_audit_events.actor_user_id')
            ->select([
                'data_audit_events.*',
                'app_users.full_name as actor_name',
                'app_users.email as actor_email',
            ])
            ->when(
                isset($validated['data_release_id']),
                fn ($query) => $query->where('data_audit_events.data_release_id', $validated['data_release_id']),
            )
            ->when(
                isset($validated['event_type']),
                fn ($query) => $query->where('data_audit_events.event_type', $validated['event_type']),
            )
            ->when(
                isset($validated['review_decision']),
                fn ($query) => $query->where('data_audit_events.review_decision', $validated['review_decision']),
            )
            ->when(
                isset($validated['entity_type']),
                fn ($query) => $query->where('data_audit_events.entity_type', $validated['entity_type']),
            )
            ->orderByDesc('data_audit_events.event_at')
            ->orderByDesc('data_audit_events.audit_event_id')
            ->limit(1000)
            ->get()
            ->map(fn (object $event): array => $this->serialize($event))
            ->all();

        $format = $validated['format'] ?? 'json';
        if ($format === 'csv') {
            return response()->streamDownload(function () use ($events): void {
                $handle = fopen('php://output', 'w');
                fputcsv($handle, [
                    'audit_event_id',
                    'event_type',
                    'data_release_id',
                    'actor_user_id',
                    'actor_name',
                    'actor_email',
                    'entity_type',
                    'entity_id',
                    'action_name',
                    'review_decision',
                    'comments',
                    'event_at',
                ]);
                foreach ($events as $event) {
                    fputcsv($handle, [
                        $event['audit_event_id'],
                        $event['event_type'],
                        $event['data_release_id'],
                        $event['actor_user_id'],
                        $event['actor_name'],
                        $event['actor_email'],
                        $event['entity_type'],
                        $event['entity_id'],
                        $event['action_name'],
                        $event['review_decision'],
                        $event['comments'],
                        $event['event_at'],
                    ]);
                }
                fclose($handle);
            }, 'audit-events.csv', ['Content-Type' => 'text/csv; charset=UTF-8']);
        }

        return response()->json([
            'data' => $events,
            'meta' => [
                'exported_count' => count($events),
                'format' => 'json',
            ],
        ]);
    }

    private function serialize(object $event): array
    {
        return [
            'audit_event_id' => (int) $event->audit_event_id,
            'event_type' => $event->event_type,
            'data_release_id' => $event->data_release_id === null ? null : (int) $event->data_release_id,
            'actor_user_id' => (int) $event->actor_user_id,
            'actor_name' => $event->actor_name,
            'actor_email' => $event->actor_email,
            'entity_type' => $event->entity_type,
            'entity_id' => $event->entity_id === null ? null : (int) $event->entity_id,
            'action_name' => $event->action_name,
            'review_decision' => $event->review_decision,
            'comments' => $event->comments,
            'old_data' => $this->decodeJson($event->old_data),
            'new_data' => $this->decodeJson($event->new_data),
            'event_at' => $event->event_at,
        ];
    }

    private function decodeJson(?string $value): ?array
    {
        if ($value === null) {
            return null;
        }

        $decoded = json_decode($value, true);

        return is_array($decoded) ? $decoded : null;
    }
}
