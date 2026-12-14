<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('data_releases', function (Blueprint $table) {
            $table->bigInteger('data_release_id')->autoIncrement();
            $table->bigInteger('data_source_id');
            $table->string('version_label', 100);
            $table->date('release_date')->nullable();
            $table->dateTime('imported_at')->useCurrent();
            $table->string('release_status', 20)->default('draft');
            $table->text('notes')->nullable();
            $table->dateTime('published_at')->nullable();

            $table->primary('data_release_id');
            $table->foreign('data_source_id', 'data_releases_data_source_fk')
                ->references('data_source_id')
                ->on('data_sources');
            $table->unique(
                ['data_source_id', 'version_label'],
                'data_releases_source_version_unique',
            );
            // MariaDB 10.4 stores index parts in ascending order; reverse scans remain available.
            $table->index(['release_status', 'imported_at'], 'ix_data_releases_status');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE data_releases
                ADD CONSTRAINT data_releases_status_check
                    CHECK (release_status IN (
                        'draft', 'in_review', 'approved', 'published', 'rejected', 'archived'
                    )),
                ADD CONSTRAINT data_releases_published_at_required
                    CHECK (release_status <> 'published' OR published_at IS NOT NULL),
                ADD CONSTRAINT data_releases_unpublished_at_null
                    CHECK (release_status IN ('published', 'archived') OR published_at IS NULL)
            SQL);

    }

    public function down(): void
    {
        Schema::dropIfExists('data_releases');
    }
};
