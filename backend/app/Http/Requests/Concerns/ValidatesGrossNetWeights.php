<?php

namespace App\Http\Requests\Concerns;

use Brick\Math\BigDecimal;
use Illuminate\Validation\Validator;

trait ValidatesGrossNetWeights
{
    public function after(): array
    {
        return [function (Validator $validator): void {
            $items = $this->input('items', []);
            if (! is_array($items)) {
                return;
            }

            foreach ($items as $index => $item) {
                if (! is_array($item)) {
                    continue;
                }

                $gross = $item['gross_weight_g'] ?? null;
                $net = $item['net_weight_g'] ?? null;
                $grossKey = "items.{$index}.gross_weight_g";
                $netKey = "items.{$index}.net_weight_g";

                if (
                    $gross === null
                    || $net === null
                    || $validator->errors()->has($grossKey)
                    || $validator->errors()->has($netKey)
                ) {
                    continue;
                }

                if (! is_scalar($gross) || ! is_scalar($net)) {
                    continue;
                }

                if (BigDecimal::of((string) $net)->isGreaterThan(BigDecimal::of((string) $gross))) {
                    $validator->errors()->add($netKey, 'Net weight cannot exceed gross weight.');
                }
            }
        }];
    }
}
