<?php

return [
    'measurement_units' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
        'import' => ['data_editor', 'administrator'],
    ],
    'food_groups' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'dishes' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'recipes' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'food_items' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'nutrients' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'allergens' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'health_indicators' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'health_conditions' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'disease_stages' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'data_sources' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'data_releases' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
        'submit' => ['data_editor', 'administrator'],
        'review' => ['reviewer', 'administrator'],
        'publish' => ['reviewer', 'administrator'],
        'archive' => ['administrator'],
    ],
    'criteria' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
        'write' => ['data_editor', 'administrator'],
    ],
    'audit' => [
        'read' => ['reviewer', 'administrator'],
    ],
    'dashboard' => [
        'read' => ['data_editor', 'reviewer', 'administrator'],
    ],
    'team' => [
        'manage' => ['administrator'],
    ],
];
