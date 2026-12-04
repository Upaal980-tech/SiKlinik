<?php

use App\Http\Controllers\SyncController;
use Illuminate\Support\Facades\Route;

Route::get('/sync', [SyncController::class, 'show']);
Route::post('/sync', [SyncController::class, 'store']);