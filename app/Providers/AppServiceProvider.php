<?php

namespace App\Providers;

use Illuminate\Support\Facades\View;
use Illuminate\Support\ServiceProvider;
use Kreait\Firebase\Contract\Database;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        View::composer('admin.*', function ($view) {
            $database = app(Database::class);

            // Product approval notifications
            $rawProducts = $database
                ->getReference('products')
                ->getValue();

            $adminNotifications = collect($rawProducts ?? [])
                ->filter(function ($product) {
                    if (!is_array($product)) {
                        return false;
                    }

                    return strtolower(trim(
                        (string) ($product['status'] ?? 'pending')
                    )) === 'pending';
                })
                ->map(function ($product, $key) {
                    $product['notification_id'] = (string) $key;
                    return $product;
                })
                ->sortByDesc('created_at')
                ->values();

            // Customer product and seller reports
            $rawReports = $database
                ->getReference('reports')
                ->getValue();

            $adminReportNotifications = collect($rawReports ?? [])
                ->filter(function ($report) {
                    if (!is_array($report)) {
                        return false;
                    }

                    $status = strtolower(trim(
                        (string) ($report['status'] ?? 'pending')
                    ));

                    return !in_array(
                        $status,
                        ['resolved', 'closed', 'rejected'],
                        true
                    );
                })
                ->map(function ($report, $key) {
                    $report['_key'] = (string) $key;
                    $report['_record_type'] = 'report';
                    return $report;
                });

            // Customer order complaints
            $rawComplaints = $database
                ->getReference('complaints')
                ->getValue();

            $adminComplaintNotifications = collect($rawComplaints ?? [])
                ->filter(function ($complaint) {
                    if (!is_array($complaint)) {
                        return false;
                    }

                    $status = strtolower(trim(
                        (string) ($complaint['status'] ?? 'pending')
                    ));

                    return !in_array(
                        $status,
                        ['resolved', 'closed', 'rejected'],
                        true
                    );
                })
                ->map(function ($complaint, $key) {
                    $complaint['_key'] = (string) $key;
                    $complaint['_record_type'] = 'complaint';
                    return $complaint;
                });

            // Combine reports and complaints
            $adminIssueNotifications = $adminReportNotifications
                ->concat($adminComplaintNotifications)
                ->sortByDesc('created_at')
                ->values();

            // Combined notification count
            $adminNotificationCount =
                $adminNotifications->count()
                + $adminIssueNotifications->count();

            $view->with([
                'adminNotifications' => $adminNotifications,
                'adminReportNotifications' => $adminReportNotifications,
                'adminComplaintNotifications' => $adminComplaintNotifications,
                'adminIssueNotifications' => $adminIssueNotifications,
                'adminNotificationCount' => $adminNotificationCount,
            ]);
        });
    }
}