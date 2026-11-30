<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('sales_bills', function (Blueprint $table): void {
            $table->id();
            $table->string('bill_number', 80)->unique();
            $table->foreignId('customer_id')->constrained()->restrictOnDelete();
            $table->date('billed_at')->index();
            $table->date('due_date')->nullable()->index();
            $table->decimal('subtotal', 14, 2)->default(0);
            $table->decimal('discount_amount', 14, 2)->default(0);
            $table->decimal('tax_percent', 6, 3)->default(0);
            $table->decimal('tax_amount', 14, 2)->default(0);
            $table->decimal('total_amount', 14, 2)->default(0);
            $table->decimal('paid_amount', 14, 2)->default(0);
            $table->string('status', 20)->default('issued')->index();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->softDeletes();
            $table->index(['customer_id', 'billed_at']);
        });

        Schema::create('sales_bill_items', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('sales_bill_id')->constrained()->cascadeOnDelete();
            $table->foreignId('inventory_item_id')->constrained()->restrictOnDelete();
            $table->string('item_name', 180);
            $table->string('sku', 80)->nullable();
            $table->decimal('quantity', 14, 3)->default(0);
            $table->decimal('gross_weight_g', 16, 3)->default(0);
            $table->decimal('net_weight_g', 16, 3)->default(0);
            $table->decimal('unit_rate', 14, 2)->default(0);
            $table->decimal('making_charge', 14, 2)->default(0);
            $table->decimal('line_total', 14, 2)->default(0);
            $table->timestamps();
            $table->index(['sales_bill_id', 'inventory_item_id']);
        });

        Schema::create('customer_payments', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('sales_bill_id')->constrained()->restrictOnDelete();
            $table->decimal('amount', 14, 2);
            $table->string('payment_method', 20)->default('cash')->index();
            $table->string('reference', 120)->nullable();
            $table->timestamp('received_at')->index();
            $table->foreignId('received_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('notes')->nullable();
            $table->timestamps();
            $table->index(['sales_bill_id', 'received_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('customer_payments');
        Schema::dropIfExists('sales_bill_items');
        Schema::dropIfExists('sales_bills');
    }
};
