<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('inventory_categories', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 100)->unique();
            $table->string('slug', 120)->unique();
            $table->string('description')->nullable();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('inventory_items', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('category_id')->nullable()->constrained('inventory_categories')->nullOnDelete();
            $table->string('sku', 80)->unique();
            $table->string('name', 180)->index();
            $table->string('material_type', 80)->nullable()->index();
            $table->decimal('purity_percent', 6, 3)->nullable();
            $table->string('unit', 30)->default('piece');
            $table->decimal('gross_weight_g', 14, 3)->nullable();
            $table->decimal('net_weight_g', 14, 3)->nullable();
            $table->decimal('quantity_on_hand', 14, 3)->default(0);
            $table->decimal('net_weight_on_hand_g', 16, 3)->default(0);
            $table->decimal('reorder_level', 14, 3)->default(0);
            $table->decimal('purchase_rate', 14, 2)->nullable();
            $table->decimal('sale_rate', 14, 2)->nullable();
            $table->decimal('making_charge', 14, 2)->default(0);
            $table->decimal('wastage_percent', 6, 3)->default(0);
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->softDeletes();
            $table->index(['category_id', 'name']);
            $table->index(['quantity_on_hand', 'reorder_level']);
        });

        Schema::create('stock_transactions', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('inventory_item_id')->constrained()->restrictOnDelete();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('type', 40)->index();
            $table->decimal('quantity_delta', 14, 3)->default(0);
            $table->decimal('net_weight_delta_g', 16, 3)->default(0);
            $table->decimal('unit_rate', 14, 2)->nullable();
            $table->string('reference_type', 80)->nullable();
            $table->unsignedBigInteger('reference_id')->nullable();
            $table->string('reference_code', 100)->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->index(['reference_type', 'reference_id']);
            $table->index(['inventory_item_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('stock_transactions');
        Schema::dropIfExists('inventory_items');
        Schema::dropIfExists('inventory_categories');
    }
};
