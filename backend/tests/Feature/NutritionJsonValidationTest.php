<?php

use App\Rules\ApplicabilityConditionsShape;
use App\Rules\PlannedNutrientsShape;
use Illuminate\Support\Facades\Validator;

it('validates planned nutrients as an object of non-negative JSON numbers', function () {
    foreach ([
        '{}',
        '{"protein_g":12.5,"energy_kcal":0}',
        json_decode('{"protein_g":12.5}', false, 512, JSON_THROW_ON_ERROR),
        ['protein_g' => 12.5],
    ] as $value) {
        expect(Validator::make(
            ['planned_nutrients' => $value],
            ['planned_nutrients' => [new PlannedNutrientsShape]],
        )->passes())->toBeTrue();
    }

    foreach ([
        '{invalid',
        '[]',
        'null',
        '{"protein_g":-0.1}',
        '{"protein_g":"12.5"}',
        '{"protein_g":true}',
        '{"protein_g":{"amount":12}}',
        [],
    ] as $value) {
        expect(Validator::make(
            ['planned_nutrients' => $value],
            ['planned_nutrients' => [new PlannedNutrientsShape]],
        )->fails())->toBeTrue();
    }
});

it('validates nullable applicability conditions against the supplied JSON schema', function () {
    foreach ([
        null,
        'null',
        '[{"attribute":"health_indicator","code":"BODY_WEIGHT","operator":"gte","value":50}]',
        '[{"attribute":"health_indicator","code":"RESULT","operator":"eq","value":"positive","unit_code":"mg"}]',
        json_decode('[{"attribute":"health_indicator","code":"BODY_WEIGHT","operator":"gte","value":50}]', false, 512, JSON_THROW_ON_ERROR),
        [[
            'attribute' => 'health_indicator',
            'code' => 'BODY_WEIGHT',
            'operator' => 'gte',
            'value' => 50,
        ]],
    ] as $value) {
        expect(Validator::make(
            ['applicability_conditions' => $value],
            ['applicability_conditions' => [new ApplicabilityConditionsShape]],
        )->passes())->toBeTrue();
    }

    foreach ([
        '{invalid',
        '[]',
        '{}',
        '[{"attribute":"unknown","code":"BODY_WEIGHT","operator":"gte","value":50}]',
        '[{"attribute":"health_indicator","code":"","operator":"gte","value":50}]',
        '[{"attribute":"health_indicator","code":"BODY_WEIGHT","operator":"between","value":50}]',
        '[{"attribute":"health_indicator","code":"BODY_WEIGHT","operator":"gte","value":true}]',
        '[{"attribute":"health_indicator","code":"BODY_WEIGHT","operator":"gte","value":1e9999}]',
        '[{"attribute":"health_indicator","code":"BODY_WEIGHT","operator":"gte","value":50,"extra":true}]',
        '[{"attribute":"health_indicator","code":"BODY_WEIGHT","operator":"gte","value":50,"unit_code":""}]',
        '[50]',
    ] as $value) {
        expect(Validator::make(
            ['applicability_conditions' => $value],
            ['applicability_conditions' => [new ApplicabilityConditionsShape]],
        )->fails())->toBeTrue();
    }
});
