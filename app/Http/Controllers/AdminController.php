<?php

namespace App\Http\Controllers;

use Carbon\Carbon;
use Illuminate\Http\Request;
use Kreait\Firebase\Contract\Database;

class AdminController extends Controller
{
    protected $database;

    public function __construct(Database $database)
    {
        $this->database = $database;
    }

    /**
     * Retrieve Firebase records and preserve their Firebase keys.
     */
    private function records(string $path)
    {
        $raw = $this->database->getReference($path)->getValue();

        return collect($raw ?? [])->map(function ($record, $key) {
            $record = is_array($record) ? $record : [];
            $record['_key'] = (string) $key;

            return $record;
        });
    }

    /**
     * Retrieve a record status using possible field names.
     */
    private function status(
        $record,
        array $keys,
        string $default = ''
    ): string {
        foreach ($keys as $key) {
            if (isset($record[$key]) && $record[$key] !== '') {
                return strtolower(trim((string) $record[$key]));
            }
        }

        return strtolower($default);
    }

    /**
     * Determine whether a transaction represents a completed sale.
     */
    private function isCompletedSale(array $transaction): bool
    {
        $transactionStatus = $this->status(
            $transaction,
            ['transaction_status', 'order_status', 'status']
        );

        $paymentStatus = $this->status(
            $transaction,
            ['payment_status']
        );

        $excludedStatuses = [
            'cancelled',
            'canceled',
            'failed',
            'rejected',
            'refunded',
        ];

        if (in_array($transactionStatus, $excludedStatuses, true)) {
            return false;
        }

        if (
            in_array($paymentStatus, [
                'failed',
                'cancelled',
                'canceled',
                'unpaid',
                'refunded',
            ], true)
        ) {
            return false;
        }

        return in_array($transactionStatus, [
            'completed',
            'success',
            'successful',
        ], true) || in_array($paymentStatus, [
                'paid',
                'completed',
                'success',
                'successful',
            ], true);
    }

    /**
     * Retrieve the transaction amount.
     */
    private function amount(array $record): float
    {
        return (float) (
            $record['amount']
            ?? $record['total_amount']
            ?? $record['price']
            ?? 0
        );
    }

    /**
     * Convert Firebase timestamps and date strings into Carbon dates.
     */
    private function dateOf(array $record): ?Carbon
    {
        $value = $record['completed_at']
            ?? $record['processing_at']
            ?? $record['paid_at']
            ?? $record['created_at']
            ?? $record['transaction_date']
            ?? $record['order_date']
            ?? $record['date']
            ?? null;

        if ($value === null || $value === '') {
            return null;
        }

        try {
            if (is_numeric($value)) {
                $timestamp = (float) $value;

                // Firebase timestamps are normally in milliseconds.
                if ($timestamp > 9999999999) {
                    return Carbon::createFromTimestampMs(
                        (int) $timestamp,
                        config('app.timezone')
                    );
                }

                // Standard Unix timestamps use seconds.
                return Carbon::createFromTimestamp(
                    (int) $timestamp,
                    config('app.timezone')
                );
            }

            return Carbon::parse(
                (string) $value,
                config('app.timezone')
            );

        } catch (\Throwable $e) {
            return null;
        }
    }

    /**
     * Retrieve marketplace transactions.
     */
    private function getTransactions()
    {
        $orders = $this->records('orders');

        return $orders->isNotEmpty()
            ? $orders
            : $this->records('transactions');
    }

    /**
     * Generate monthly chart data for the latest 12 months.
     */
    private function chartData($transactions): array
    {
        $labels = [];
        $sales = [];
        $orders = [];

        $startMonth = now()->startOfMonth()->subMonths(11);

        for ($i = 0; $i < 12; $i++) {
            $month = $startMonth->copy()->addMonths($i);

            $labels[] = $month->format('M Y');

            $completedRecords = $transactions->filter(
                function ($transaction) use ($month) {
                    if (!$this->isCompletedSale($transaction)) {
                        return false;
                    }

                    $date = $this->dateOf($transaction);

                    return $date
                        && $date->year === $month->year
                        && $date->month === $month->month;
                }
            );

            // Count completed transactions for this month.
            $orders[] = $completedRecords->count();

            // Calculate completed sales value for this month.
            $sales[] = $completedRecords->sum(
                fn($transaction) => $this->amount($transaction)
            );
        }

        // Round each chart scale up to a multiple of four so all five
        // Y-axis labels have clean, evenly spaced values.
        $salesAxisMax = max(4, (int) (ceil(max($sales ?: [0]) / 4) * 4));
        $ordersAxisMax = max(4, (int) (ceil(max($orders ?: [0]) / 4) * 4));

        return [
            'labels' => $labels,
            'sales' => $sales,
            'orders' => $orders,
            'salesAxisMax' => $salesAxisMax,
            'ordersAxisMax' => $ordersAxisMax,
            'salesPath' => $this->pathForValues($sales, $salesAxisMax),
            'ordersPath' => $this->pathForValues($orders, $ordersAxisMax),
            'salesAreaPath' => $this->areaForValues($sales, $salesAxisMax),
        ];
    }

    /**
     * Generate an SVG line path.
     */
    private function pathForValues(array $values, ?float $axisMax = null): string
    {
        $count = max(count($values), 1);
        $max = $axisMax ?? max($values ?: [0]);
        $points = [];

        foreach ($values as $i => $value) {
            $x = 35 + (
                $count > 1
                ? $i * (605 / ($count - 1))
                : 302.5
            );

            $y = $max > 0
                ? 166 - (($value / $max) * 112)
                : 166;

            $points[] = ($i === 0 ? 'M' : 'L')
                . round($x, 1)
                . ' '
                . round($y, 1);
        }

        return implode(' ', $points);
    }

    /**
     * Generate the SVG sales area.
     */
    private function areaForValues(array $values, ?float $axisMax = null): string
    {
        if (!$values) {
            return 'M35 166 L640 166 Z';
        }

        return $this->pathForValues($values, $axisMax)
            . ' L640 166 L35 166 Z';
    }

    /**
     * Prepare shared dashboard information.
     */
    private function sharedDashboardData(): array
    {
        $users = $this->records('users');
        $products = $this->records('products');
        $transactions = $this->getTransactions();
        $reports = $this->records('reports');

        $completed = $transactions->filter(
            fn($row) => $this->isCompletedSale($row)
        );

        $pendingProducts = $products->filter(
            fn($p) => $this->status(
                $p,
                ['status'],
                'pending'
            ) === 'pending'
        )->count();

        $approvedProducts = $products->filter(
            fn($p) => $this->status(
                $p,
                ['status']
            ) === 'approved'
        )->count();

        $soldProducts = $products->filter(
            fn($p) => $this->status(
                $p,
                ['status']
            ) === 'sold'
        )->count();

        $pendingReports = $reports->filter(
            fn($r) => !in_array(
                $this->status($r, ['status'], 'pending'),
                ['resolved', 'closed', 'rejected'],
                true
            )
        )->count();

        $totalSalesValue = $completed->sum(
            fn($t) => $this->amount($t)
        );

        $chart = $this->chartData($transactions);

        $topProducts = $products
            ->sortByDesc(
                fn($p) => $this->dateOf($p)?->timestamp ?? 0
            )
            ->take(4)
            ->values();

        return compact(
            'users',
            'products',
            'transactions',
            'reports',
            'completed',
            'pendingProducts',
            'approvedProducts',
            'soldProducts',
            'pendingReports',
            'totalSalesValue',
            'chart',
            'topProducts'
        );
    }

    /**
     * Admin dashboard.
     */
    public function dashboard()
    {
        $data = $this->sharedDashboardData();

        return view('admin.dashboard', array_merge($data, [
            'activePage' => 'dashboard',
            'totalUsers' => $data['users']->count(),
            'totalProducts' => $data['products']->count(),
            'totalTransactions' => $data['transactions']->count(),
            'totalReports' => $data['pendingReports'],
        ]));
    }

    /**
     * Analytics page.
     */
    public function analytics(Request $request)
    {
        $data = $this->sharedDashboardData();

        $users = $data['users'];
        $products = $data['products'];
        $transactions = $data['transactions'];

        // Product category distribution.
        $categoryCounts = $products
            ->groupBy(function ($product) {
                return trim(
                    (string) ($product['category'] ?? 'Other')
                ) ?: 'Other';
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

        // Top-selling products.
        $topProducts = $this->topSellingProducts(
            $products,
            $transactions
        );

        // Product listing status breakdown for the Marketplace Overview.
        $productStatusCounts = [
            'Available' => 0,
            'Pending approval' => 0,
            'Sold' => 0,
            'Removed / rejected' => 0,
            'Other' => 0,
        ];

        foreach ($products as $product) {
            $productStatus = $this->status($product, ['status'], 'other');

            if (in_array($productStatus, ['approved', 'available', 'active'], true)) {
                $productStatusCounts['Available']++;
            } elseif (in_array($productStatus, ['pending', 'pending approval'], true)) {
                $productStatusCounts['Pending approval']++;
            } elseif ($productStatus === 'sold') {
                $productStatusCounts['Sold']++;
            } elseif (in_array($productStatus, ['removed', 'rejected', 'deleted', 'inactive'], true)) {
                $productStatusCounts['Removed / rejected']++;
            } else {
                $productStatusCounts['Other']++;
            }
        }

        $productStatusTotal = array_sum($productStatusCounts);
        $productStatusRows = collect($productStatusCounts)
            ->filter(fn($count) => $count > 0)
            ->map(function ($count, $label) use ($productStatusTotal) {
                return [
                    'label' => $label,
                    'count' => $count,
                    'percentage' => $productStatusTotal > 0
                        ? round(($count / $productStatusTotal) * 100, 1)
                        : 0,
                ];
            })
            ->values();

        // Transaction status breakdown for the Marketplace Overview.
        $transactionStatusCounts = [
            'Completed' => 0,
            'Pending' => 0,
            'Cancelled / failed' => 0,
            'Other' => 0,
        ];

        foreach ($transactions as $transaction) {
            $transactionStatus = $this->status(
                $transaction,
                ['transaction_status', 'order_status', 'status'],
                'other'
            );

            $paymentStatus = $this->status($transaction, ['payment_status']);

            if ($this->isCompletedSale($transaction)) {
                $transactionStatusCounts['Completed']++;
            } elseif (
                in_array($transactionStatus, ['pending', 'processing', 'awaiting payment', 'awaiting_payment'], true)
                || in_array($paymentStatus, ['pending', 'unpaid', 'awaiting payment'], true)
            ) {
                $transactionStatusCounts['Pending']++;
            } elseif (
                in_array($transactionStatus, ['cancelled', 'canceled', 'failed', 'rejected', 'refunded'], true)
                || in_array($paymentStatus, ['failed', 'cancelled', 'canceled', 'refunded'], true)
            ) {
                $transactionStatusCounts['Cancelled / failed']++;
            } else {
                $transactionStatusCounts['Other']++;
            }
        }

        $transactionStatusTotal = array_sum($transactionStatusCounts);
        $transactionStatusRows = collect($transactionStatusCounts)
            ->filter(fn($count) => $count > 0)
            ->map(function ($count, $label) use ($transactionStatusTotal) {
                return [
                    'label' => $label,
                    'count' => $count,
                    'percentage' => $transactionStatusTotal > 0
                        ? round(($count / $transactionStatusTotal) * 100, 1)
                        : 0,
                ];
            })
            ->values();

        // Marketplace Activity Progress chart.
        // Compare the total number of records in each marketplace category.
        $marketplaceActivityCounts = [
            'Registered students' => $users->count(),
            'Product listings' => $products->count(),
            'Transaction records' => $transactions->count(),
        ];

        // The category with the highest count becomes the 100% reference.
        $marketplaceActivityMax = max(
            1,
            max($marketplaceActivityCounts)
        );

        // Calculate each category's percentage relative to the highest count.
        $marketplaceActivityRows = collect($marketplaceActivityCounts)
            ->map(function ($count, $label) use ($marketplaceActivityMax) {
                $colours = [
                    'Registered students' => '#6556E8',
                    'Product listings' => '#829FC6',
                    'Transaction records' => '#D2A35C',
                ];

                return [
                    'label' => $label,
                    'count' => $count,
                    'percentage' => round(
                        ($count / $marketplaceActivityMax) * 100,
                        1
                    ),
                    'colour' => $colours[$label],
                ];
            })
            ->values();

        // Average completed sale value.
        $averageSale = $data['completed']->count() > 0
            ? $data['totalSalesValue'] / $data['completed']->count()
            : 0;

        // Student registration trends. Weekly is the default period.
        $registrationPeriod = strtolower((string) $request->query(
            'registration_period',
            'weekly'
        ));

        if (!in_array($registrationPeriod, ['weekly', 'monthly', 'yearly'], true)) {
            $registrationPeriod = 'weekly';
        }

        $registrationLabels = [];
        $registrationData = [];

        if ($registrationPeriod === 'weekly') {
            // Seven calendar days, including today.
            for ($i = 6; $i >= 0; $i--) {
                $periodDate = now()->subDays($i)->startOfDay();
                $dateKey = $periodDate->toDateString();

                $registrationLabels[] = $periodDate->format('D, d M');

                $registrationData[] = $users->filter(function ($user) use ($dateKey) {
                    $registrationDate = $this->dateOf([
                        'created_at' => $user['created_at'] ?? null,
                    ]);

                    return $registrationDate
                        && $registrationDate->toDateString() === $dateKey;
                })->count();
            }
        } elseif ($registrationPeriod === 'monthly') {
            // Twelve calendar months, including the current month.
            $firstMonth = now()->startOfMonth()->subMonths(11);

            for ($i = 0; $i < 12; $i++) {
                $periodDate = $firstMonth->copy()->addMonths($i);
                $year = $periodDate->year;
                $month = $periodDate->month;

                $registrationLabels[] = $periodDate->format('M Y');

                $registrationData[] = $users->filter(function ($user) use ($year, $month) {
                    $registrationDate = $this->dateOf([
                        'created_at' => $user['created_at'] ?? null,
                    ]);

                    return $registrationDate
                        && $registrationDate->year === $year
                        && $registrationDate->month === $month;
                })->count();
            }
        } else {
            // Five calendar years, including the current year.
            $currentYear = now()->year;

            for ($year = $currentYear - 4; $year <= $currentYear; $year++) {
                $registrationLabels[] = (string) $year;

                $registrationData[] = $users->filter(function ($user) use ($year) {
                    $registrationDate = $this->dateOf([
                        'created_at' => $user['created_at'] ?? null,
                    ]);

                    return $registrationDate
                        && $registrationDate->year === $year;
                })->count();
            }
        }

        $registrationMax = max(1, max($registrationData ?: [0]));

        return view('admin.analytics', array_merge(
            $data,
            compact(
                'categoryCounts',
                'userStatuses',
                'topProducts',
                'averageSale',
                'productStatusRows',
                'productStatusTotal',
                'transactionStatusRows',
                'transactionStatusTotal',
                'marketplaceActivityRows',
                'marketplaceActivityMax',
                'registrationLabels',
                'registrationData',
                'registrationMax',
                'registrationPeriod'
            ),
            ['activePage' => 'analytics']
        ));
    }

    /**
     * Inventory page.
     */
    public function inventory(Request $request)
    {
        $products = $this->records('products');
        $status = $request->query('status');

        if ($status) {
            $products = $products->filter(
                fn($p) => $this->status(
                    $p,
                    ['status'],
                    'pending'
                ) === strtolower($status)
            );
        }

        $allProducts = $this->records('products');

        $counts = [
            'Available' => $allProducts->filter(
                fn($p) => in_array(
                    $this->status($p, ['status']),
                    ['approved', 'available'],
                    true
                )
            )->count(),

            'Pending' => $allProducts->filter(
                fn($p) => $this->status(
                    $p,
                    ['status'],
                    'pending'
                ) === 'pending'
            )->count(),

            'Sold' => $allProducts->filter(
                fn($p) => $this->status(
                    $p,
                    ['status']
                ) === 'sold'
            )->count(),

            'Removed / Rejected' => $allProducts->filter(
                fn($p) => in_array(
                    $this->status($p, ['status']),
                    ['removed', 'rejected', 'deleted'],
                    true
                )
            )->count(),
        ];

        return view(
            'admin.inventory',
            compact('products', 'status', 'counts', 'allProducts')
            + ['activePage' => 'inventory']
        );
    }

    /**
     * Orders page.
     */
    public function orders()
    {
        $orders = $this->getTransactions()->sortByDesc(
            fn($row) => $this->dateOf($row)?->timestamp ?? 0
        );

        $completedCount = $orders->filter(
            fn($o) => $this->isCompletedSale($o)
        )->count();

        $pendingCount = $orders->filter(
            fn($o) => in_array(
                $this->status(
                    $o,
                    ['transaction_status', 'order_status', 'status']
                ),
                ['pending', 'processing', 'awaiting payment'],
                true
            )
        )->count();

        $cancelledCount = $orders->filter(
            fn($o) => in_array(
                $this->status(
                    $o,
                    ['transaction_status', 'order_status', 'status']
                ),
                ['cancelled', 'canceled', 'failed'],
                true
            )
        )->count();

        return view(
            'admin.orders',
            compact(
                'orders',
                'completedCount',
                'pendingCount',
                'cancelledCount'
            ) + ['activePage' => 'orders']
        );
    }

    /**
     * Sales page.
     */
    public function sales()
    {
        $transactions = $this->getTransactions();

        $sales = $transactions
            ->filter(fn($t) => $this->isCompletedSale($t))
            ->sortByDesc(
                fn($t) => $this->dateOf($t)?->timestamp ?? 0
            );

        $totalSalesValue = $sales->sum(
            fn($t) => $this->amount($t)
        );

        $averageSale = $sales->count()
            ? $totalSalesValue / $sales->count()
            : 0;

        $chart = $this->chartData($transactions);

        return view(
            'admin.sales',
            compact(
                'sales',
                'totalSalesValue',
                'averageSale',
                'chart'
            ) + ['activePage' => 'sales']
        );
    }

    /**
     * Settings page.
     */
    public function settings()
    {
        return view('admin.settings', [
            'activePage' => 'settings',
        ]);
    }

    /**
     * Rank products by completed transaction count.
     */
    private function topSellingProducts($products, $transactions)
    {
        $counts = [];

        foreach ($transactions as $transaction) {
            if (!$this->isCompletedSale($transaction)) {
                continue;
            }

            $productId = (string) (
                $transaction['product_id'] ?? ''
            );

            if ($productId !== '') {
                $counts[$productId] = (
                    $counts[$productId] ?? 0
                ) + 1;
            }
        }

        return $products->map(function ($product) use ($counts) {
            $product['_sales_count'] = (
                $counts[$product['_key'] ?? ''] ?? 0
            );

            return $product;
        })
            ->sortByDesc('_sales_count')
            ->take(5)
            ->values();
    }
}