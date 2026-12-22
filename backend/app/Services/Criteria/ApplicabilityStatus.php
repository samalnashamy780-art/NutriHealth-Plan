<?php

namespace App\Services\Criteria;

enum ApplicabilityStatus: string
{
    case Applicable = 'applicable';
    case NotApplicable = 'not_applicable';
    case Unknown = 'unknown';
}
