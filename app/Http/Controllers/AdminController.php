<?php

namespace App\Http\Controllers;

use Carbon\Carbon;
use Illuminate\Http\Request;
use Kreait\Firebase\Contract\Database;

class AdminController extends Controller
{
    protected $database;

    public function __construct(Database $database) { $this->database = $database; }

    private function records(string $path)
    {
        $raw = $this->database->getReference($path)->getValue();
        return collect($raw ?? [])->map(function ($record, $key) {
            $record = is_array($record) ? $record : [];
            $record['_key'] = (string) $key;
            return $record;
        });
    }

    private function status($record, array $keys, string $default = ''): string
    {
        foreach ($keys as $key) {
            if (isset($record[$key]) && $record[$key] !== '') return strtolower(trim((string) $record[$key]));
        }
        return strtolower($default);
    }

    private function isCompletedSale(array $transaction): bool
    {
        $transactionStatus = $this->status($transaction, ['transaction_status', 'order_status', 'status']);
        $paymentStatus = $this->status($transaction, ['payment_status']);
        if (in_array($transactionStatus, ['cancelled', 'canceled', 'failed', 'rejected', 'refunded'], true)) return false;
        if (in_array($paymentStatus, ['failed', 'cancelled', 'canceled', 'unpaid', 'refunded'], true)) return false;
        return in_array($transactionStatus, ['completed', 'success', 'successful'], true)
            || in_array($paymentStatus, ['paid', 'completed', 'success', 'successful'], true);
    }

    private function amount(array $record): float
    {
        return (float) ($record['amount'] ?? $record['total_amount'] ?? $record['price'] ?? 0);
    }

    private function dateOf(array $record): ?Carbon
    {
        $value = $record['created_at'] ?? $record['transaction_date'] ?? $record['order_date'] ?? $record['date'] ?? null;
        if (!$value) return null;
        try {
            if (is_numeric($value)) return Carbon::createFromTimestamp((int) $value);
            return Carbon::parse((string) $value);
        } catch (\Throwable $e) { return null; }
    }

    private function getTransactions()
    {
        $orders = $this->records('orders');
        return $orders->isNotEmpty() ? $orders : $this->records('transactions');
    }

    private function chartData($transactions): array
    {
        $labels = []; $sales = []; $orders = [];
        for ($i = 6; $i >= 0; $i--) {
            $day = now()->subDays($i)->startOfDay();
            $key = $day->toDateString();
            $labels[] = $day->format('D');
            $dayRecords = $transactions->filter(function ($transaction) use ($key) {
                $date = $this->dateOf($transaction);
                return $date && $date->toDateString() === $key;
            });
            $orders[] = $dayRecords->count();
            $sales[] = $dayRecords->filter(fn ($transaction) => $this->isCompletedSale($transaction))->sum(fn ($transaction) => $this->amount($transaction));
        }
        return ['labels' => $labels, 'sales' => $sales, 'orders' => $orders,
            'salesPath' => $this->pathForValues($sales), 'ordersPath' => $this->pathForValues($orders),
            'salesAreaPath' => $this->areaForValues($sales)];
    }

    private function pathForValues(array $values): string
    {
        $count = max(count($values), 1); $max = max($values ?: [0]); $points = [];
        foreach ($values as $i => $value) {
            $x = 35 + ($count > 1 ? $i * (605 / ($count - 1)) : 302.5);
            $y = $max > 0 ? 166 - (($value / $max) * 112) : 166;
            $points[] = ($i === 0 ? 'M' : 'L') . round($x, 1) . ' ' . round($y, 1);
        }
        return implode(' ', $points);
    }

    private function areaForValues(array $values): string
    {
        if (!$values) return 'M35 175 L640 175 Z';
        return $this->pathForValues($values) . ' L640 175 L35 175 Z';
    }

    private function sharedDashboardData(): array
    {
        $users = $this->records('users');
        $products = $this->records('products');
        $transactions = $this->getTransactions();
        $reports = $this->records('reports');
        $completed = $transactions->filter(fn ($row) => $this->isCompletedSale($row));
        $pendingProducts = $products->filter(fn ($p) => $this->status($p, ['status'], 'pending') === 'pending')->count();
        $approvedProducts = $products->filter(fn ($p) => $this->status($p, ['status']) === 'approved')->count();
        $soldProducts = $products->filter(fn ($p) => $this->status($p, ['status']) === 'sold')->count();
        $pendingReports = $reports->filter(fn ($r) => !in_array($this->status($r, ['status'], 'pending'), ['resolved', 'closed', 'rejected'], true))->count();
        $totalSalesValue = $completed->sum(fn ($t) => $this->amount($t));
        $chart = $this->chartData($transactions);
        $topProducts = $products->sortByDesc(fn ($p) => $this->dateOf($p)?->timestamp ?? 0)->take(4)->values();
        return compact('users','products','transactions','reports','completed','pendingProducts','approvedProducts','soldProducts','pendingReports','totalSalesValue','chart','topProducts');
    }

    public function dashboard()
    {
        $data = $this->sharedDashboardData();
        return view('admin.dashboard', array_merge($data, [
            'activePage' => 'dashboard', 'totalUsers' => $data['users']->count(),
            'totalProducts' => $data['products']->count(), 'totalTransactions' => $data['transactions']->count(),
            'totalReports' => $data['pendingReports'],
        ]));
    }

    
    public function analytics()
    {
        $data = $this->sharedDashboardData();

        $users = $data['users'];
        $products = $data['products'];
        $transactions = $data['transactions'];

        // Product category distribution.
        $categoryCounts = $products
            ->groupBy(function ($product) {
                return trim((string) ($product['category'] ?? 'Other')) ?: 'Other';
            })
            ->map->count()
            ->sortDesc();

        // Student account status distribution.
        $userStatuses = $users
            ->groupBy(function ($user) {
                return ucfirst(
                    strtolower((string) ($user['status'] ?? 'Active'))
                );
            })
            ->map->count();

        // Products ranked by matched completed transactions.
        $topProducts = $this->topSellingProducts($products, $transactions);

        // Average value per completed sale.
        $averageSale = $data['completed']->count() > 0
            ? $data['totalSalesValue'] / $data['completed']->count()
            : 0;

        // Student registrations over the last seven calendar days.
        $registrationLabels = [];
        $registrationData = [];

        for ($i = 6; $i >= 0; $i--) {
            $day = now()->subDays($i)->startOfDay();
            $dateKey = $day->toDateString();

            $registrationLabels[] = $day->format('D');

            $registrationData[] = $users->filter(function ($user) use ($dateKey) {
                $registrationDate = $this->dateOf($user);

                return $registrationDate
                    && $registrationDate->toDateString() === $dateKey;
            })->count();
        }

        $registrationMax = max(1, max($registrationData ?: [0]));

        return view('admin.analytics', array_merge(
            $data,
            compact(
                'categoryCounts',
                'userStatuses',
                'topProducts',
                'averageSale',
                'registrationLabels',
                'registrationData',
                'registrationMax'
            ),
            ['activePage' => 'analytics']
        ));
    }


    public function inventory(Request $request)
    {
        $products = $this->records('products');
        $status = $request->query('status');
        if ($status) $products = $products->filter(fn ($p) => $this->status($p, ['status'], 'pending') === strtolower($status));
        $allProducts = $this->records('products');
        $counts = [
            'Available' => $allProducts->filter(fn ($p) => in_array($this->status($p, ['status']), ['approved','available'], true))->count(),
            'Pending' => $allProducts->filter(fn ($p) => $this->status($p, ['status'], 'pending') === 'pending')->count(),
            'Sold' => $allProducts->filter(fn ($p) => $this->status($p, ['status']) === 'sold')->count(),
            'Removed / Rejected' => $allProducts->filter(fn ($p) => in_array($this->status($p, ['status']), ['removed','rejected','deleted'], true))->count(),
        ];
        return view('admin.inventory', compact('products','status','counts','allProducts') + ['activePage' => 'inventory']);
    }

    public function orders()
    {
        $orders = $this->getTransactions()->sortByDesc(fn ($row) => $this->dateOf($row)?->timestamp ?? 0);
        $completedCount = $orders->filter(fn ($o) => $this->isCompletedSale($o))->count();
        $pendingCount = $orders->filter(fn ($o) => in_array($this->status($o, ['transaction_status','order_status','status']), ['pending','processing','awaiting payment'], true))->count();
        $cancelledCount = $orders->filter(fn ($o) => in_array($this->status($o, ['transaction_status','order_status','status']), ['cancelled','canceled','failed'], true))->count();
        return view('admin.orders', compact('orders','completedCount','pendingCount','cancelledCount') + ['activePage' => 'orders']);
    }

    public function sales()
    {
        $transactions = $this->getTransactions();
        $sales = $transactions->filter(fn ($t) => $this->isCompletedSale($t))->sortByDesc(fn ($t) => $this->dateOf($t)?->timestamp ?? 0);
        $totalSalesValue = $sales->sum(fn ($t) => $this->amount($t));
        $averageSale = $sales->count() ? $totalSalesValue / $sales->count() : 0;
        $chart = $this->chartData($transactions);
        return view('admin.sales', compact('sales','totalSalesValue','averageSale','chart') + ['activePage' => 'sales']);
    }

    public function settings()
    {
        return view('admin.settings', ['activePage' => 'settings']);
    }

    private function topSellingProducts($products, $transactions)
    {
        $counts = [];
        foreach ($transactions as $transaction) {
            if (!$this->isCompletedSale($transaction)) continue;
            $productId = (string) ($transaction['product_id'] ?? '');
            if ($productId !== '') $counts[$productId] = ($counts[$productId] ?? 0) + 1;
        }
        return $products->map(function ($product) use ($counts) {
            $product['_sales_count'] = $counts[$product['_key'] ?? ''] ?? 0;
            return $product;
        })->sortByDesc('_sales_count')->take(5)->values();
    }
}