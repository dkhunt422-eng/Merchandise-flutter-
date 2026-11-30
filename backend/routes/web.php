<?php

use Illuminate\Support\Facades\Route;

Route::view('/password/reset/{token}', 'auth.reset-password')
    ->name('password.reset');
