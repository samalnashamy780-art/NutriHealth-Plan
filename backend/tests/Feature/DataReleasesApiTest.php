<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function dataReleasesEditorToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function dataReleasesTestSource(string $sourceCode = 'RELEASE-TEST-SOURCE'): int
{
    return DB::table('data_sources')->insertGetId([
        'source_code' => $sourceCode,
        'source_name' => 'Release test source',
        'publisher_type' => 'academic',
        'source_type' => 'food_database',
    ], 'data_source_id');
}

function dataReleasesPayload(int $sourceId, array $overrides = []): array
{
    return array_merge([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
        'release_date' => '2026-12-20',
        'notes' => 'Initial draft notes.',
    ], $overrides);
}

it('creates, searches, shows, and updates draft releases with audit snapshots', function () {
    $token = dataReleasesEditorToken();
    $sourceId = dataReleasesTestSource();

    $created = $this->withToken($token)->postJson(
        '/api/v1/staff/governance/data-releases',
        dataReleasesPayload($sourceId),
    );
    $created->assertCreated()
        ->assertJsonPath('data.data_source_id', $sourceId)
        ->assertJsonPath('data.data_source.source_name', 'Release test source')
        ->assertJsonPath('data.version_label', '2026.1')
        ->assertJsonPath('data.release_date', '2026-12-20')
        ->assertJsonPath('data.release_status', 'draft')
        ->assertJsonPath('data.published_at', null);

    $releaseId = $created->json('data.data_release_id');
    $this->withToken($token)
        ->getJson("/api/v1/staff/governance/data-releases?search=2026.1&release_status=draft&data_source_id={$sourceId}")
        ->assertOk()
        ->assertJsonPath('data.0.data_release_id', $releaseId)
        ->assertJsonPath('meta.total', 1);
    $this->withToken($token)
        ->getJson("/api/v1/staff/governance/data-releases/{$releaseId}")
        ->assertOk()
        ->assertJsonPath('data.data_source.data_source_id', $sourceId);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/governance/data-releases/{$releaseId}", [
            'version_label' => '2026.1-revised',
            'notes' => 'Updated draft notes.',
        ])
        ->assertOk()
        ->assertJsonPath('data.version_label', '2026.1-revised')
        ->assertJsonPath('data.release_status', 'draft');

    $events = DB::table('data_audit_events')
        ->where('entity_type', 'data_releases')
        ->where('entity_id', $releaseId)
        ->orderBy('audit_event_id')
        ->get();

    expect($events)->toHaveCount(2)
        ->and($events[0]->data_release_id)->toBe($releaseId)
        ->and($events[0]->action_name)->toBe('create')
        ->and(json_decode($events[0]->new_data, true)['version_label'])->toBe('2026.1')
        ->and($events[1]->action_name)->toBe('update')
        ->and(json_decode($events[1]->old_data, true)['version_label'])->toBe('2026.1')
        ->and(json_decode($events[1]->new_data, true)['version_label'])->toBe('2026.1-revised');
});

it('validates release source, date, and unique version within its source', function () {
    $token = dataReleasesEditorToken();
    $sourceId = dataReleasesTestSource();

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-releases', dataReleasesPayload($sourceId, [
            'data_source_id' => 999999,
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('data_source_id');

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-releases', dataReleasesPayload($sourceId, [
            'release_date' => '20-12-2026',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('release_date');

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-releases', dataReleasesPayload($sourceId))
        ->assertCreated();
    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-releases', dataReleasesPayload($sourceId))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('version_label');

    $otherSourceId = dataReleasesTestSource('RELEASE-TEST-SOURCE-2');
    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-releases', dataReleasesPayload($otherSourceId))
        ->assertCreated();
});

it('prevents clients from setting release status, publication timestamps, or changing source lineage', function () {
    $token = dataReleasesEditorToken();
    $sourceId = dataReleasesTestSource();

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-releases', dataReleasesPayload($sourceId, [
            'release_status' => 'published',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('release_status');

    $created = $this->withToken($token)->postJson(
        '/api/v1/staff/governance/data-releases',
        dataReleasesPayload($sourceId),
    )->assertCreated();
    $releaseId = $created->json('data.data_release_id');

    $this->withToken($token)
        ->patchJson("/api/v1/staff/governance/data-releases/{$releaseId}", [
            'data_source_id' => $sourceId + 1,
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('data_source_id');

    $this->withToken($token)
        ->patchJson("/api/v1/staff/governance/data-releases/{$releaseId}", [
            'release_status' => 'published',
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('release_status');
});

it('allows reviewers to read releases but denies writes', function () {
    $reviewerToken = dataReleasesEditorToken('reviewer');
    $sourceId = dataReleasesTestSource();

    $this->withToken($reviewerToken)
        ->getJson('/api/v1/staff/governance/data-releases')
        ->assertOk();
    $this->withToken($reviewerToken)
        ->postJson('/api/v1/staff/governance/data-releases', dataReleasesPayload($sourceId))
        ->assertForbidden();
});

it('denies release access to members', function () {
    $memberToken = dataReleasesEditorToken('member');
    $this->withToken($memberToken)
        ->getJson('/api/v1/staff/governance/data-releases')
        ->assertForbidden();
});

it('does not allow editing a release after it leaves draft', function () {
    $token = dataReleasesEditorToken();
    $sourceId = dataReleasesTestSource();
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'approved-release',
        'release_status' => 'approved',
    ], 'data_release_id');

    $this->withToken($token)
        ->patchJson("/api/v1/staff/governance/data-releases/{$releaseId}", [
            'notes' => 'Attempted post-approval change.',
        ])
        ->assertStatus(409);
});
