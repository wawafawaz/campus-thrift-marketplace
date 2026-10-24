<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\AdminController;
use App\Http\Controllers\AdminUserController;
use App\Http\Controllers\AdminProductController;
use App\Http\Controllers\AdminTransactionController;
use App\Http\Controllers\AdminReportController;

/*
|--------------------------------------------------------------------------
| Dashboard
|--------------------------------------------------------------------------
*/

Route::get('/', [AdminController::class, 'dashboard'])
    ->name('admin.dashboard');


/*
|--------------------------------------------------------------------------
| Admin Analytics
|--------------------------------------------------------------------------
*/

Route::get('/admin/analytics', [
    AdminController::class,
    'analytics',
])->name('admin.analytics.index');

/*
|--------------------------------------------------------------------------
| User Management
|--------------------------------------------------------------------------
*/

Route::get('/admin/users', [
    AdminUserController::class,
    'index',
])->name('admin.users');

Route::post('/admin/users/{id}/active', [
    AdminUserController::class,
    'setActive',
]);

Route::post('/admin/users/{id}/restrict', [
    AdminUserController::class,
    'restrict',
]);

Route::post('/admin/users/{id}/ban', [
    AdminUserController::class,
    'ban',
]);


/*
|--------------------------------------------------------------------------
| Product Listing Management
|--------------------------------------------------------------------------
*/

Route::get('/admin/products', [
    AdminProductController::class,
    'index',
])->name('admin.products');

Route::post('/admin/products', [
    AdminProductController::class,
    'store',
]);

Route::post('/admin/products/{id}/approve', [
    AdminProductController::class,
    'approve',
]);

Route::post('/admin/products/{id}/reject', [
    AdminProductController::class,
    'reject',
]);

Route::delete('/admin/products/{id}', [
    AdminProductController::class,
    'destroy',
]);


/*
|--------------------------------------------------------------------------
| Transaction Monitoring
|--------------------------------------------------------------------------
*/

Route::get('/admin/transactions', [
    AdminTransactionController::class,
    'index',
])->name('admin.transactions');


/*
|--------------------------------------------------------------------------
| Reports and Complaints
|--------------------------------------------------------------------------
*/

Route::get('/admin/reports', [
    AdminReportController::class,
    'index',
])->name('admin.reports');

Route::post('/admin/reports/{id}/resolve', [
    AdminReportController::class,
    'resolve',
]);

