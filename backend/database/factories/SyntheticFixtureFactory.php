<?php

namespace Database\Factories;

use Closure;
use Database\Seeders\Synthetic\FixtureRecord;
use Faker\Generator;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Database\Eloquent\Model;

final class SyntheticFixtureFactory extends Factory
{
    protected $model = FixtureRecord::class;

    /**
     * @param  Closure(Generator): array<string, mixed>  $attributes
     */
    public function __construct(
        private readonly string $table,
        private readonly string $primaryKey,
        private readonly Closure $attributes,
        private readonly bool $incrementing = true,
    ) {
        parent::__construct();
    }

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return ($this->attributes)($this->faker);
    }

    public function newModel(array $attributes = []): Model
    {
        $model = new FixtureRecord($attributes);
        $model->setTable($this->table);
        $model->setKeyName($this->primaryKey);
        $model->setIncrementing($this->incrementing);

        return $model;
    }
}
