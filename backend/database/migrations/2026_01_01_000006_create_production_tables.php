<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('production_jobs', function (Blueprint $table): void {
            $table->id();
            $table->string('job_number', 80)->unique();
            $table->string('product_name', 180)->index();
            $table->foreignId('finished_item_id')->nullable()->constrained('inventory_items')->restrictOnDelete();
            $table->decimal('target_quantity', 14, 3)->default(0);
            $table->decimal('target_net_weight_g', 16, 3)->default(0);
            $table->decimal('actual_quantity', 14, 3)->default(0);
            $table->decimal('actual_net_weight_g', 16, 3)->default(0);
            $table->decimal('wastage_weight_g', 16, 3)->default(0);
            $table->string('status', 24)->default('planned')->index();
            $table->string('priority', 20)->default('normal')->index();
            $table->date('due_date')->nullable()->index();
            $table->timestamp('started_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('production_job_items', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('production_job_id')->constrained('production_jobs')->cascadeOnDelete();
            $table->foreignId('inventory_item_id')->constrained('inventory_items')->restrictOnDelete();
            $table->decimal('issued_quantity', 14, 3)->default(0);
            $table->decimal('issued_net_weight_g', 16, 3)->default(0);
            $table->decimal('consumed_quantity', 14, 3)->default(0);
            $table->decimal('consumed_net_weight_g', 16, 3)->default(0);
            $table->decimal('returned_quantity', 14, 3)->default(0);
            $table->decimal('returned_net_weight_g', 16, 3)->default(0);
            $table->timestamps();
            $table->unique(['production_job_id', 'inventory_item_id']);
        });

        Schema::create('production_assignments', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('production_job_id')->constrained('production_jobs')->cascadeOnDelete();
            $table->foreignId('employee_id')->constrained()->restrictOnDelete();
            $table->foreignId('assigned_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('assigned_at');
            $table->timestamps();
            $table->unique(['production_job_id', 'employee_id']);
        });

        Schema::create('production_job_stages', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('production_job_id')->constrained('production_jobs')->cascadeOnDelete();
            $table->string('name', 100);
            $table->unsignedSmallInteger('position');
            $table->string('status', 20)->default('pending')->index();
            $table->timestamp('started_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->unique(['production_job_id', 'position']);
        });

        Schema::create('production_status_history', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('production_job_id')->constrained('production_jobs')->cascadeOnDelete();
            $table->string('from_status', 24)->nullable();
            $table->string('to_status', 24);
            $table->foreignId('changed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->index(['production_job_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('production_status_history');
        Schema::dropIfExists('production_job_stages');
        Schema::dropIfExists('production_assignments');
        Schema::dropIfExists('production_job_items');
        Schema::dropIfExists('production_jobs');
    }
};
