<?php

namespace App\Services\Criteria;

final readonly class CriterionEvaluationResult
{
    public const ALGORITHM_VERSION = 'criteria-evaluation-v1';

    public function __construct(
        public ApplicabilityStatus $applicability,
        public ?string $finding = null,
        public ?string $reason = null,
        public string $algorithmVersion = self::ALGORITHM_VERSION,
    ) {}
}
