<?php

namespace App\Rules;

use Closure;
use Illuminate\Contracts\Validation\ValidationRule;
use JsonException;

class PlannedNutrientsShape implements ValidationRule
{
    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (is_string($value)) {
            try {
                $value = json_decode($value, false, 512, JSON_THROW_ON_ERROR);
            } catch (JsonException) {
                $fail("The {$attribute} field must contain a valid JSON object.");

                return;
            }
        }

        if ($value instanceof \stdClass) {
            $nutrients = get_object_vars($value);
        } elseif (is_array($value) && ! array_is_list($value)) {
            $nutrients = $value;
        } else {
            $fail("The {$attribute} field must be a JSON object.");

            return;
        }

        foreach ($nutrients as $amount) {
            if ((! is_int($amount) && ! is_float($amount))
                || ! is_finite((float) $amount)
                || $amount < 0) {
                $fail("Each {$attribute} value must be a non-negative number.");

                return;
            }
        }
    }
}
