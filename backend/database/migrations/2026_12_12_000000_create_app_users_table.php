<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('app_users', function (Blueprint $table) {
            $table->bigInteger('user_id')->autoIncrement();
            $table->string('full_name', 180);
            $table->string('email', 254)->nullable();
            $table->string('phone', 32)->nullable();
            $table->string('password_hash', 255);
            $table->string('account_role', 30)->default('member');
            $table->string('account_status', 20)->default('active');
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('user_id');
            $table->unique('email', 'ux_app_users_email');
            $table->unique('phone', 'ux_app_users_phone');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE app_users
                ADD CONSTRAINT app_users_account_role_check
                    CHECK (account_role IN ('member', 'data_editor', 'reviewer', 'administrator')),
                ADD CONSTRAINT app_users_account_status_check
                    CHECK (account_status IN ('active', 'suspended', 'pending', 'closed')),
                ADD CONSTRAINT app_users_contact_required
                    CHECK (email IS NOT NULL OR phone IS NOT NULL)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('app_users');
    }
};
