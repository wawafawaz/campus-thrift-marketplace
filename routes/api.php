
<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AccountController;

Route::get('/test', function () {
    return response()->json([
        'success' => true,
        'message' => 'UniThrift API is working!'
    ]);
});

// Delete authenticated user's account
Route::delete('/account', [AccountController::class, 'destroy']);
