<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('customers', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 180)->index();
            $table->string('customer_type', 24)->default('retail')->index();
            $table->string('company_name', 180)->nullable();
            $table->string('email', 190)->nullable()->index();
            $table->string('phone', 32)->nullable()->index();
            $table->string('tax_id', 80)->nullable()->index();
            $table->text('address')->nullable();
            $table->string('city', 100)->nullable()->index();
            $table->string('state', 100)->nullable();
            $table->string('postal_code', 20)->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('suppliers', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 180)->index();
            $table->string('company_name', 180)->nullable();
            $table->string('email', 190)->nullable()->index();
            $table->string('phone', 32)->nullable()->index();
            $table->string('tax_id', 80)->nullable()->index();
            $table->text('address')->nullable();
            $table->string('city', 100)->nullable()->index();
            $table->string('state', 100)->nullable();
            $table->string('postal_code', 20)->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->softDeletes();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('suppliers');
        Schema::dropIfExists('customers');
    }
};
