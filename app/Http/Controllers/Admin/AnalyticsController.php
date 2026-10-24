<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AnalyticsController extends Controller
{
    /**
     * Keep these values aligned with your existing user-management logic.
     */
    private const STATUS_ACTIVE = 'active';
    private const STATUS_SUSPENDED = 'suspended';
    private const STATUS_BANNED = 'permanently_banned';

    public function index(Request $request)
    {
        $filters = $request->validate([
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
        ]);

        $from = Carbon::parse(
            $filters['from'] ?? now()->subDays(29)->toDateString()
        )->startOfDay();

        $to = Carbon::parse(
            $filters['to'] ?? now()->toDateString()
        )->endOfDay();

        // Overall account totals.
        $totalUsers = User::count();

        $activeUsers = User::where(
            'status',
            self::STATUS_ACTIVE
        )->count();

        $suspendedUsers = User::where(
            'status',
            self::STATUS_SUSPENDED
        )->count();

        $bannedUsers = User::where(
            'status',
            self::STATUS_BANNED
        )->count();

        // New registrations grouped by day within the selected date range.
        $registrationRows = User::query()
            ->selectRaw('DATE(created_at) as registration_date')
            ->selectRaw('COUNT(*) as total')
            ->whereBetween('created_at', [$from, $to])
            ->groupBy(DB::raw('DATE(created_at)'))
            ->orderBy('registration_date')
            ->get()
            ->keyBy('registration_date');

        // Include dates with zero registrations so the chart has no gaps.
        $registrationLabels = [];
        $registrationData = [];

        $period = Carbon::parse($from->toDateString())
            ->daysUntil($to->toDateString());

        foreach ($period as $date) {
            $key = $date->toDateString();

            $registrationLabels[] = $date->format('d M');
            $registrationData[] = (int) (
                $registrationRows->get($key)->total ?? 0
            );
        }

        // Account status distribution uses the current account totals.
        $statusLabels = [
            'Active',
            'Suspended',
            'Permanently Banned',
        ];

        $statusData = [
            $activeUsers,
            $suspendedUsers,
            $bannedUsers,
        ];

        // Report data: daily registrations in the selected period.
        $reportRows = User::query()
            ->selectRaw('DATE(created_at) as report_date')
            ->selectRaw('COUNT(*) as registrations')
            ->whereBetween('created_at', [$from, $to])
            ->groupBy(DB::raw('DATE(created_at)'))
            ->orderBy('report_date')
            ->get();

        return view('admin.analytics.index', compact(
            'totalUsers',
            'activeUsers',
            'suspendedUsers',
            'bannedUsers',
            'registrationLabels',
            'registrationData',
            'statusLabels',
            'statusData',
            'reportRows',
            'from',
            'to'
        ));
    }

    public function export(Request $request)
    {
        $filters = $request->validate([
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
        ]);

        $from = Carbon::parse(
            $filters['from'] ?? now()->subDays(29)->toDateString()
        )->startOfDay();

        $to = Carbon::parse(
            $filters['to'] ?? now()->toDateString()
        )->endOfDay();

        $rows = User::query()
            ->selectRaw('DATE(created_at) as report_date')
            ->selectRaw('COUNT(*) as registrations')
            ->whereBetween('created_at', [$from, $to])
            ->groupBy(DB::raw('DATE(created_at)'))
            ->orderBy('report_date')
            ->get();

        $filename = 'analytics-report-' . now()->format('Y-m-d-His') . '.csv';

        return response()->streamDownload(function () use ($rows) {
            $output = fopen('php://output', 'w');

            // UTF-8 BOM helps spreadsheet programs display text correctly.
            fwrite($output, "\xEF\xBB\xBF");

            fputcsv($output, [
                'Date',
                'New Registrations',
            ]);

            foreach ($rows as $row) {
                fputcsv($output, [
                    $row->report_date,
                    $row->registrations,
                ]);
            }

            fclose($output);
        }, $filename, [
            'Content-Type' => 'text/csv; charset=UTF-8',
        ]);
    }
}
