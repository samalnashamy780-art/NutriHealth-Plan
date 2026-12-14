<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('data_sources', function (Blueprint $table) {
            $table->bigInteger('data_source_id')->autoIncrement();
            $table->string('source_code', 80)->nullable();
            $table->string('source_name', 220);
            $table->string('publisher', 220)->nullable();
            $table->string('publisher_type', 24)->default('other');
            $table->text('description')->nullable();
            $table->string('source_type', 24)->default('other');
            $table->smallInteger('publication_year')->nullable();
            $table->text('source_url')->nullable();
            $table->text('citation_text')->nullable();
            $table->date('accessed_on')->nullable();
            $table->text('license_note')->nullable();
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('data_source_id');
            $table->unique('source_code', 'ux_data_sources_source_code');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE data_sources
                ADD CONSTRAINT data_sources_publisher_type_check
                    CHECK (publisher_type IN (
                        'government', 'international_body', 'professional_society',
                        'academic', 'commercial', 'internal', 'other'
                    )),
                ADD CONSTRAINT data_sources_source_type_check
                    CHECK (source_type IN (
                        'food_database', 'nutrient_reference', 'guideline', 'literature', 'other'
                    )),
                ADD CONSTRAINT data_sources_publication_year_check
                    CHECK (publication_year BETWEEN 1900 AND 2100)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('data_sources');
    }
};
