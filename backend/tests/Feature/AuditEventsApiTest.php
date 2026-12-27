<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function auditToken(string $role): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function auditSourceAndRelease(): array
{
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_code' => 'AUDIT-'.uniqid(),
        'source_name' => 'Audit test source',
        'publisher_type' => 'academic',
        'source_type' => 'food_database',
    ], 'data_source_id');

    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'Audit '.uniqid(),
        'release_status' => 'draft',
    ], 'data_release_id');

    return [$sourceId, $releaseId];
}

it('lists and shows audit events with filters for reviewers and administrators', function () {
    [, $releaseId] = auditSourceAndRelease();
    $actorId = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'administrator',
    ])->user_id;
    $eventId = DB::table('data_audit_events')->insertGetId([
        'event_type' => 'review',
        'data_release_id' => $releaseId,
        'actor_user_id' => $actorId,
        'entity_type' => 'data_releases',
        'entity_id' => $releaseId,
        'action_name' => null,
        'review_decision' => 'approved',
        'comments' => 'Audit review comment.',
        'old_data' => json_encode(['release_status' => 'in_review']),
        'new_data' => json_encode(['release_status' => 'approved']),
    ], 'audit_event_id');

    $reviewerToken = auditToken('reviewer');
    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->getJson("/api/v1/staff/audit/events?data_release_id={$releaseId}&event_type=review&review_decision=approved")
        ->assertOk()
        ->assertJsonPath('data.0.audit_event_id', $eventId)
        ->assertJsonPath('data.0.comments', 'Audit review comment.')
        ->assertJsonPath('data.0.new_data.release_status', 'approved');

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->getJson("/api/v1/staff/audit/events/{$eventId}")
        ->assertOk()
        ->assertJsonPath('data.audit_event_id', $eventId);
});

it('denies audit event access to editors and members', function () {
    auth()->forgetGuards();
    $this->withToken(auditToken('data_editor'))
        ->getJson('/api/v1/staff/audit/events')
        ->assertForbidden();

    auth()->forgetGuards();
    $this->withToken(auditToken('member'))
        ->getJson('/api/v1/staff/audit/events')
        ->assertForbidden();
});

it('exports audit events as json and csv for reviewers and denies editors', function () {
    [, $releaseId] = auditSourceAndRelease();
    $actorId = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'administrator',
    ])->user_id;
    DB::table('data_audit_events')->insert([
        'event_type' => 'review',
        'data_release_id' => $releaseId,
        'actor_user_id' => $actorId,
        'entity_type' => 'data_releases',
        'entity_id' => $releaseId,
        'action_name' => null,
        'review_decision' => 'approved',
        'comments' => 'Export test',
        'old_data' => json_encode(['release_status' => 'in_review']),
        'new_data' => json_encode(['release_status' => 'approved']),
    ]);

    auth()->forgetGuards();
    $this->withToken(auditToken('data_editor'))
        ->getJson('/api/v1/staff/audit/events/export?format=json')
        ->assertForbidden();

    $reviewerToken = auditToken('reviewer');
    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->getJson("/api/v1/staff/audit/events/export?format=json&data_release_id={$releaseId}")
        ->assertOk()
        ->assertJsonPath('meta.format', 'json')
        ->assertJsonPath('meta.exported_count', 1);

    auth()->forgetGuards();
    $csvResponse = $this->withToken($reviewerToken)
        ->get("/api/v1/staff/audit/events/export?format=csv&data_release_id={$releaseId}")
        ->assertOk();
    expect($csvResponse->streamedContent())->toContain('audit_event_id,event_type');
    expect($csvResponse->streamedContent())->toContain('Export test');
});
