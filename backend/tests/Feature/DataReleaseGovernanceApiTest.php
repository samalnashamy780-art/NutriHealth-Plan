<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function governanceToken(string $role): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);
    if ($user->account_role !== $role) {
        throw new RuntimeException("Expected {$role}, got {$user->account_role}");
    }

    return $user->createToken('test')->plainTextToken;
}

function governanceSource(): int
{
    return DB::table('data_sources')->insertGetId([
        'source_code' => 'GOVERNANCE-'.uniqid(),
        'source_name' => 'Governance test source',
        'publisher_type' => 'academic',
        'source_type' => 'food_database',
    ], 'data_source_id');
}

function createGovernanceRelease(string $editorToken, int $sourceId): array
{
    $response = test()->withToken($editorToken)->postJson(
        '/api/v1/staff/governance/data-releases',
        [
            'data_source_id' => $sourceId,
            'version_label' => 'Governance '.uniqid(),
            'release_date' => '2026-12-20',
        ],
    );
    $response->assertCreated();

    return $response->json('data');
}

it('moves a data release through submit review publish and archive', function () {
    $editorToken = governanceToken('data_editor');
    $reviewerToken = governanceToken('reviewer');
    $sourceId = governanceSource();
    $release = createGovernanceRelease($editorToken, $sourceId);
    $releaseId = $release['data_release_id'];

    $this->withToken($editorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/submit")
        ->assertOk()
        ->assertJsonPath('data.release_status', 'in_review');

    auth()->forgetGuards();
    $review = $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/review", [
            'decision' => 'approved',
            'comments' => 'The release passed governance review.',
        ]);
    $review->assertOk()
        ->assertJsonPath('data.release_status', 'approved');

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/publish")
        ->assertOk()
        ->assertJsonPath('data.release_status', 'published')
        ->assertJsonMissing(['published_at' => null]);

    auth()->forgetGuards();
    $this->withToken(governanceToken('administrator'))
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/archive")
        ->assertOk()
        ->assertJsonPath('data.release_status', 'archived');

    expect(DB::table('data_audit_events')
        ->where('data_release_id', $releaseId)
        ->pluck('event_type')->all())
        ->toContain('review', 'publish', 'archive');
});

it('maps needs changes to draft and allows rejected releases to return to draft', function () {
    $editorToken = governanceToken('data_editor');
    $reviewerToken = governanceToken('reviewer');
    $sourceId = governanceSource();
    $release = createGovernanceRelease($editorToken, $sourceId);
    $releaseId = $release['data_release_id'];

    $this->withToken($editorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/submit")
        ->assertOk();

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/review", [
            'decision' => 'needs_changes',
            'comments' => 'Correct the release metadata before resubmission.',
        ])
        ->assertOk()
        ->assertJsonPath('data.release_status', 'draft');

    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/submit")
        ->assertOk();

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/review", [
            'decision' => 'rejected',
            'comments' => 'The source evidence is insufficient.',
        ])
        ->assertOk()
        ->assertJsonPath('data.release_status', 'rejected');

    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/return-to-draft")
        ->assertOk()
        ->assertJsonPath('data.release_status', 'draft');
});

it('prevents a creator from reviewing their own release', function () {
    $administratorToken = governanceToken('administrator');
    $sourceId = governanceSource();
    $release = createGovernanceRelease($administratorToken, $sourceId);
    $releaseId = $release['data_release_id'];

    $this->withToken($administratorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/submit")
        ->assertOk();

    $this->withToken($administratorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/review", [
            'decision' => 'approved',
            'comments' => 'Attempted same-user approval.',
        ])
        ->assertStatus(409);
});

it('rejects invalid transitions and invalid review decisions', function () {
    $editorToken = governanceToken('data_editor');
    $reviewerToken = governanceToken('reviewer');
    $sourceId = governanceSource();
    $release = createGovernanceRelease($editorToken, $sourceId);
    $releaseId = $release['data_release_id'];

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/review", [
            'decision' => 'approved',
            'comments' => 'Premature review.',
        ])
        ->assertStatus(409);

    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/submit")
        ->assertOk();

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/review", [
            'decision' => 'unknown',
            'comments' => 'Invalid decision.',
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('decision');

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/publish")
        ->assertStatus(409);
});

it('reports release blockers and prevents publish without an approved review', function () {
    $editorToken = governanceToken('data_editor');
    $reviewerToken = governanceToken('reviewer');
    $sourceId = governanceSource();
    $release = createGovernanceRelease($editorToken, $sourceId);
    $releaseId = $release['data_release_id'];

    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->getJson("/api/v1/staff/governance/data-releases/{$releaseId}/validation")
        ->assertOk()
        ->assertJsonPath('data.submission.valid', true)
        ->assertJsonPath('data.publication.valid', false)
        ->assertJsonFragment(['code' => 'approved_review_missing']);

    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/submit")
        ->assertOk();

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/review", [
            'decision' => 'approved',
            'comments' => 'Release metadata and source lineage are complete.',
        ])
        ->assertOk();

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->getJson("/api/v1/staff/governance/data-releases/{$releaseId}/validation")
        ->assertOk()
        ->assertJsonPath('data.publication.valid', true);

    auth()->forgetGuards();
    $this->withToken($reviewerToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/publish")
        ->assertOk();
});

it('blocks submission when required release or source metadata is missing', function () {
    $editorToken = governanceToken('data_editor');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_code' => 'MISSING-NAME-'.uniqid(),
        'source_name' => '',
        'publisher_type' => 'academic',
        'source_type' => 'food_database',
    ], 'data_source_id');

    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '',
        'release_status' => 'draft',
    ], 'data_release_id');

    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->getJson("/api/v1/staff/governance/data-releases/{$releaseId}/validation")
        ->assertOk()
        ->assertJsonPath('data.submission.valid', false)
        ->assertJsonFragment(['code' => 'release_version_missing'])
        ->assertJsonFragment(['code' => 'release_source_missing']);

    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/submit")
        ->assertStatus(422);
});
