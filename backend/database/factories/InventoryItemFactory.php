<?php

namespace Database\Factories;

use App\Models\InventoryItem;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<InventoryItem> */
class InventoryItemFactory extends Factory
{
    protected $model = InventoryItem::class;

    public function definition(): array
    {
        return [
            'category_id' => null,
            'sku' => fake()->unique()->bothify('RS-???-#####'),
            'name' => fake()->words(2, true),
            'material_type' => 'Silver',
            'purity_percent' => '99.900',
            'unit' => 'g',
            'gross_weight_g' => null,
            'net_weight_g' => null,
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
            'purchase_rate' => '95.00',
            'sale_rate' => '101.00',
            'making_charge' => '0.00',
            'wastage_percent' => '0.000',
            'notes' => null,
        ];
    }
}
