<?php

use Illuminate\Support\Facades\Artisan;

Artisan::command('about-business', function (): void {
    $this->comment('Raj Silver Industries API is ready.');
})->purpose('Display the business API status');
