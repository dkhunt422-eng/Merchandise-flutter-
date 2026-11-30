<?php

namespace App\Support;

use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;

final class FixedDecimal
{
    public static function format(mixed $value, int $scale): string
    {
        return BigDecimal::of((string) ($value ?? '0'))
            ->toScale($scale, RoundingMode::HalfUp)
            ->__toString();
    }
}
