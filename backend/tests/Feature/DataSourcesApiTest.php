<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function dataSourcesEditorToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function dataSourcesPayload(array $overrides = []): array
{
    return array_merge([
        'source_code' => 'USDA-FDC-TEST',
        'source_name' => 'Food composition reference',
        'publisher' => 'Public health agency',
        'publisher_type' => 'government',
        'description' => 'Traceable source metadata.',
        'source_type' => 'food_database',
        'publication_year' => 2024,
        'source_url' => 'https://example.test/food-data',
        'citation_text' => 'Food composition reference, edition 2024.',
        'accessed_on' => '2026-12-19',
        'license_note' => 'For development tests only.',
    ], $overrides);
}

it('creates, searches, shows, and updates data sources with audit snapshots', function () {
    $token = dataSourcesEditorToken();

    $created = $this->withToken($token)->postJson(
        '/api/v1/staff/governance/data-sources',
        dataSourcesPayload(),
    );
    $created->assertCreated()
        ->assertJsonPath('data.source_code', 'USDA-FDC-TEST')
        ->assertJsonPath('data.source_type', 'food_database')
        ->assertJsonPath('data.publisher_type', 'government')
        ->assertJsonPath('data.publication_year', 2024)
        ->assertJsonPath('data.accessed_on', '2026-12-19');

    $sourceId = $created->json('data.data_source_id');

    $this->withToken($token)
        ->getJson('/api/v1/staff/governance/data-sources?search=USDA&source_type=food_database&publisher_type=government')
        ->assertOk()
        ->assertJsonPath('data.0.data_source_id', $sourceId)
        ->assertJsonPath('meta.total', 1);
    $this->withToken($token)
        ->getJson("/api/v1/staff/governance/data-sources/{$sourceId}")
        ->assertOk()
        ->assertJsonPath('data.source_name', 'Food composition reference');

    $this->withToken($token)
        ->patchJson("/api/v1/staff/governance/data-sources/{$sourceId}", [
            'source_name' => 'Updated food composition reference',
            'source_code' => 'USDA-FDC-TEST',
        ])
        ->assertOk()
        ->assertJsonPath('data.source_name', 'Updated food composition reference');
    $this->withToken($token)
        ->patchJson("/api/v1/staff/governance/data-sources/{$sourceId}", [])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('source_name');

    $events = DB::table('data_audit_events')
        ->where('entity_type', 'data_sources')
        ->where('entity_id', $sourceId)
        ->orderBy('audit_event_id')
        ->get();

    expect($events)->toHaveCount(2)
        ->and($events[0]->action_name)->toBe('create')
        ->and($events[0]->old_data)->toBeNull()
        ->and(json_decode($events[0]->new_data, true)['source_code'])->toBe('USDA-FDC-TEST')
        ->and($events[1]->action_name)->toBe('update')
        ->and(json_decode($events[1]->old_data, true)['source_name'])->toBe('Food composition reference')
        ->and(json_decode($events[1]->new_data, true)['source_name'])->toBe('Updated food composition reference');
});

it('validates source types, publisher types, years, URLs, and unique codes', function () {
    $token = dataSourcesEditorToken();

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-sources', dataSourcesPayload([
            'source_type' => 'unrecognized',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('source_type');

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-sources', dataSourcesPayload([
            'publisher_type' => 'unrecognized',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('publisher_type');

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-sources', dataSourcesPayload([
            'publication_year' => 1800,
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('publication_year');

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-sources', dataSourcesPayload([
            'source_url' => 'not-a-url',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('source_url');

    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-sources', dataSourcesPayload())
        ->assertCreated();
    $this->withToken($token)
        ->postJson('/api/v1/staff/governance/data-sources', dataSourcesPayload())
        ->assertUnprocessable()
        ->assertJsonValidationErrors('source_code');
});

it('defaults omitted source classifications', function () {
    $editorToken = dataSourcesEditorToken();

    $this->withToken($editorToken)
        ->postJson('/api/v1/staff/governance/data-sources', [
            'source_name' => 'Internal source',
        ])
        ->assertCreated()
        ->assertJsonPath('data.publisher_type', 'other')
        ->assertJsonPath('data.source_type', 'other');
});

it('allows reviewers to read data sources but denies writes', function () {
    $reviewerToken = dataSourcesEditorToken('reviewer');
    $this->withToken($reviewerToken)
        ->getJson('/api/v1/staff/governance/data-sources')
        ->assertOk();
    $this->withToken($reviewerToken)
        ->postJson('/api/v1/staff/governance/data-sources', dataSourcesPayload())
        ->assertForbidden();
});

it('denies data-source access to members', function () {
    $memberToken = dataSourcesEditorToken('member');
    $this->withToken($memberToken)
        ->getJson('/api/v1/staff/governance/data-sources')
        ->assertForbidden();
});
