<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const TABLES = [
        'sales_bill_items',
        'sales_order_items',
        'purchase_order_items',
    ];

    public function up(): void
    {
        foreach (self::TABLES as $tableName) {
            Schema::table($tableName, function (Blueprint $table): void {
                $table->decimal('gross_weight_g', 16, 3)->nullable()->default(null)->change();
            });
        }
    }

    public function down(): void
    {
        foreach (self::TABLES as $tableName) {
            if (DB::table($tableName)->whereNull('gross_weight_g')->exists()) {
                throw new RuntimeException(
                    "Cannot make {$tableName}.gross_weight_g required while unknown gross weights are stored. Resolve those values before rolling back.",
                );
            }

            Schema::table($tableName, function (Blueprint $table): void {
                $table->decimal('gross_weight_g', 16, 3)->default('0.000')->nullable(false)->change();
            });
        }
    }
};
