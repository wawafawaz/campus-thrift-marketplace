<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AdminController;
use App\Http\Controllers\AdminUserController;
use App\Http\Controllers\AdminProductController;
use App\Http\Controllers\AdminTransactionController;
use App\Http\Controllers\AdminReportController;
use App\Http\Controllers\AdminLoginController;

/*
|--------------------------------------------------------------------------
| Admin Authentication
|--------------------------------------------------------------------------
*/

Route::get('/admin/login', [AdminLoginController::class, 'showLogin'])
    ->name('admin.login');

Route::post('/admin/login', [AdminLoginController::class, 'login'])
    ->middleware('throttle:5,1');

Route::post('/admin/logout', [AdminLoginController::class, 'logout'])
    ->middleware('admin.session')
    ->name('admin.logout');

/*
|--------------------------------------------------------------------------
| Protected Admin Pages
|--------------------------------------------------------------------------
*/

Route::middleware('admin.session')->group(function () {

    // Dashboard
    Route::get('/', [AdminController::class, 'dashboard'])
        ->name('admin.dashboard');

    // Admin Analytics
    Route::get('/admin/analytics', [AdminController::class, 'analytics'])
        ->name('admin.analytics.index');

    // User Management
    Route::get('/admin/users', [AdminUserController::class, 'index'])
        ->name('admin.users');

    Route::post('/admin/users/{id}/active', [AdminUserController::class, 'setActive']);

    Route::post('/admin/users/{id}/restrict', [AdminUserController::class, 'restrict']);

    Route::post('/admin/users/{id}/ban', [AdminUserController::class, 'ban']);

    // Product Listing Management
    Route::get('/admin/products', [AdminProductController::class, 'index'])
        ->name('admin.products');

    Route::post('/admin/products', [AdminProductController::class, 'store']);

    Route::post('/admin/products/{id}/approve', [AdminProductController::class, 'approve']);

    Route::post('/admin/products/{id}/reject', [AdminProductController::class, 'reject']);

    // Re-list Request Management
    Route::post(
        '/admin/products/{id}/relist/approve',
        [AdminProductController::class, 'approveRelist']
    )->name('admin.products.relist.approve');

    Route::post(
        '/admin/products/{id}/relist/reject',
        [AdminProductController::class, 'rejectRelist']
    )->name('admin.products.relist.reject');

    Route::delete('/admin/products/{id}', [AdminProductController::class, 'destroy']);

    // Transaction Monitoring
    Route::get('/admin/transactions', [AdminTransactionController::class, 'index'])
        ->name('admin.transactions');

    // Reports and Complaints
    Route::get('/admin/reports', [AdminReportController::class, 'index'])
        ->name('admin.reports');

    Route::post('/admin/reports/{id}/resolve', [AdminReportController::class, 'resolve'])
        ->name('admin.reports.resolve');

});