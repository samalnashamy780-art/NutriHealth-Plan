<?php

namespace App\Http\Controllers\Api;

use App\Models\DataRelease;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\HttpException;

abstract class CriterionControllerSupport
{
    protected function ensureDraft(DataRelease $release, string $criterionType): void
    {
        if ($release->release_status !== 'draft') {
            throw new HttpException(
                409,
                "{$criterionType} can only be changed while their data release is a draft.",
            );
        }
    }

    protected function recordChange(
        Request $request,
        DataRelease $release,
        string $entityType,
        Model $criterion,
        string $action,
        ?array $oldData,
        array $newData,
    ): void {
        $actorId = $request->user()?->getAuthIdentifier();
        if ($actorId === null) {
            throw new \LogicException('An authenticated actor is required to audit criterion changes.');
        }

        DB::table('data_audit_events')->insert([
            'event_type' => 'change',
            'data_release_id' => $release->data_release_id,
            'actor_user_id' => (int) $actorId,
            'entity_type' => $entityType,
            'entity_id' => (int) $criterion->getKey(),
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
