<?php

namespace App\Http\Controllers;

use Kreait\Firebase\Contract\Database;

class AdminController extends Controller
{
    protected $database;

    public function __construct(Database $database)
    {
        $this->database = $database;
    }

    public function dashboard()
    {
        $users = collect($this->database->getReference('users')->getValue() ?? []);
        $products = collect($this->database->getReference('products')->getValue() ?? []);
        $transactions = collect($this->database->getReference('transactions')->getValue() ?? []);
        $reports = collect($this->database->getReference('reports')->getValue() ?? []);

        $totalUsers = $users->count();
        $totalProducts = $products->count();
        $topProducts = $products->take(4)->values()->all();

        $pendingProducts = $products->filter(function ($product) {
            return strtolower((string) ($product['status'] ?? 'pending')) === 'pending';
        })->count();

        $approvedProducts = $products->filter(function ($product) {
            return strtolower((string) ($product['status'] ?? '')) === 'approved';
        })->count();

        $soldProducts = $products->filter(function ($product) {
            return strtolower((string) ($product['status'] ?? '')) === 'sold';
        })->count();

        $totalTransactions = $transactions->count();

        $totalReports = $reports->filter(function ($report) {
            return strtolower((string) ($report['status'] ?? 'pending')) === 'pending';
        })->count();

        return view('admin.dashboard', compact(
            'totalUsers',
            'totalProducts',
            'pendingProducts',
            'approvedProducts',
            'soldProducts',
            'totalTransactions',
            'totalReports',
            'topProducts'
        ));
    }
}
