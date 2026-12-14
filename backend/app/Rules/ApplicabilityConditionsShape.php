<?php

namespace App\Rules;

use Closure;
use Illuminate\Contracts\Validation\ValidationRule;
use JsonException;

class ApplicabilityConditionsShape implements ValidationRule
{
    private const ALLOWED_PROPERTIES = ['attribute', 'code', 'operator', 'value', 'unit_code'];

    private const ALLOWED_OPERATORS = ['lt', 'lte', 'gt', 'gte', 'eq', 'neq'];

    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (is_string($value)) {
            try {
                $value = json_decode($value, false, 512, JSON_THROW_ON_ERROR);
            } catch (JsonException) {
                $fail("The {$attribute} field must contain valid JSON.");

                return;
            }
        }

        if ($value === null) {
            return;
        }

        if (! is_array($value) || ! array_is_list($value) || $value === []) {
            $fail("The {$attribute} field must be null or a non-empty JSON array.");

            return;
        }

        foreach ($value as $condition) {
            if ($condition instanceof \stdClass) {
                $properties = get_object_vars($condition);
            } elseif (is_array($condition) && ! array_is_list($condition)) {
                $properties = $condition;
            } else {
                $fail("Each {$attribute} item must be a JSON object.");

                return;
            }

            if (array_diff(array_keys($properties), self::ALLOWED_PROPERTIES) !== []
                || ! array_key_exists('attribute', $properties)
                || ! array_key_exists('code', $properties)
                || ! array_key_exists('operator', $properties)
                || ! array_key_exists('value', $properties)) {
                $fail("Each {$attribute} item must contain only the allowed properties and all required properties.");

                return;
            }

            $conditionValue = $properties['value'];
            $validValue = is_string($conditionValue)
                || is_int($conditionValue)
                || (is_float($conditionValue) && is_finite($conditionValue));

            if ($properties['attribute'] !== 'health_indicator'
                || ! is_string($properties['code'])
                || $properties['code'] === ''
                || ! is_string($properties['operator'])
                || ! in_array($properties['operator'], self::ALLOWED_OPERATORS, true)
                || ! $validValue) {
                $fail("Each {$attribute} item must use a supported indicator, operator, code, and value.");

                return;
            }

            if (array_key_exists('unit_code', $properties)
                && (! is_string($properties['unit_code']) || $properties['unit_code'] === '')) {
                $fail("The unit_code in each {$attribute} item must be a non-empty string.");

                return;
            }
        }
    }
}
