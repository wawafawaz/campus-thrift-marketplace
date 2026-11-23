<?php

namespace App\Http\Controllers;

use Kreait\Firebase\Contract\Database;

class AdminReportController extends Controller
{
    protected $database;

    public function __construct(Database $database)
    {
        $this->database = $database;
    }

    /**
     * Retrieve a student's display name from Firebase.
     */
    private function getUserName($users, $uid): string
    {
        if (empty($uid)) {
            return 'Unknown User';
        }

        $user = $users->get((string) $uid);

        if (!is_array($user)) {
            return 'Unknown User';
        }

        $firstName = trim((string) ($user['first_name'] ?? ''));
        $lastName = trim((string) ($user['last_name'] ?? ''));

        $fullName = trim($firstName . ' ' . $lastName);

        $name = $user['username']
            ?? $user['full_name']
            ?? $user['name']
            ?? $user['display_name']
            ?? ($fullName !== '' ? $fullName : null)
            ?? $user['email']
            ?? null;

        return !empty($name) ? (string) $name : 'Unknown User';
    }

    /**
     * Retrieve the timestamp for sorting.
     */
    private function getTimestamp(array $record): int
    {
        $value = $record['created_at']
            ?? $record['submitted_at']
            ?? $record['timestamp']
            ?? null;

        return is_numeric($value) ? (int) $value : 0;
    }

    /**
     * Retrieve reports and order complaints.
     */
    public function index()
    {
        // Retrieve all users.
        $rawUsers = $this->database
            ->getReference('users')
            ->getValue();

        $users = collect($rawUsers ?? []);

        // Retrieve all products.
        $rawProducts = $this->database
            ->getReference('products')
            ->getValue();

        $products = collect($rawProducts ?? []);

        // Firebase nodes to combine.
        $sources = [
            'reports' => 'Listing Report',
            'complaints' => 'Order Complaint',
        ];

        $allReports = collect();

        foreach ($sources as $node => $type) {

            $rawRecords = $this->database
                ->getReference($node)
                ->getValue();

            $records = collect($rawRecords ?? [])
                ->map(function ($record, $key) use ($users, $products, $node, $type) {

                    $record = is_array($record) ? $record : [];

                    // Firebase record ID.
                    $record['_key'] = (string) $key;

                    // Remember the original Firebase node.
                    $record['_source'] = $node;

                    // Report type.
                    $record['report_type_display'] = $type;

                    // Reporter UID.
                    $reporterUid = $record['reporter_uid']
                        ?? $record['reporter_id']
                        ?? $record['complainant_uid']
                        ?? $record['complainant_id']
                        ?? $record['buyer_uid']
                        ?? null;

                    $record['reporter_name'] = $this->getUserName(
                        $users,
                        $reporterUid
                    );

                    // Reported user UID.
                    $reportedUserUid = $record['reported_user_uid']
                        ?? $record['reported_user_id']
                        ?? $record['seller_uid']
                        ?? null;

                    $record['reported_user_name'] = $this->getUserName(
                        $users,
                        $reportedUserUid
                    );

                    // Product ID.
                    $productId = (string) (
                        $record['product_id'] ?? ''
                    );

                    // Prefer the product name saved in the report.
                    $productName = trim((string) (
                        $record['product_name'] ?? ''
                    ));

                    // Look up the product if its name is missing.
                    if ($productName === '' && $productId !== '') {

                        $product = $products->get($productId);

                        if (is_array($product)) {
                            $productName = $product['name']
                                ?? $product['title']
                                ?? 'Unknown Product';
                        }
                    }

                    if ($productName === '') {
                        $productName = 'Unknown Product';
                    }

                    // Preserve both names for Blade compatibility.
                    $record['product_name_display'] = $productName;
                    $record['display_product_name'] = $productName;

                    // Preserve order ID for order complaints.
                    $record['display_order_id'] = $record['order_id']
                        ?? $record['orderId']
                        ?? '-';

                    // Normalize status for display and counting.
                    $record['status'] = $record['status'] ?? 'Pending';

                    return $record;
                });

            $allReports = $allReports->concat($records);
        }

        // Sort reports and complaints by newest submission.
        $reports = $allReports
            ->sortByDesc(function ($record) {
                return $this->getTimestamp($record);
            })
            ->values();

        // Count pending records.
        $pendingCount = $reports->filter(function ($report) {

            $status = strtolower(trim((string) (
                $report['status'] ?? 'pending'
            )));

            return !in_array(
                $status,
                ['resolved', 'closed', 'rejected'],
                true
            );

        })->count();

        // Count resolved records.
        $resolvedCount = $reports->filter(function ($report) {

            $status = strtolower(trim((string) (
                $report['status'] ?? ''
            )));

            return $status === 'resolved';

        })->count();

        // Total number of reports and complaints.
        $totalReports = $reports->count();

        return view(
            'admin.reports',
            compact(
                'reports',
                'pendingCount',
                'resolvedCount',
                'totalReports'
            ) + [
                'activePage' => 'reports'
            ]
        );
    }

    /**
     * Resolve a report or an order complaint.
     */
    public function resolve($id)
    {
        // Accept only the two expected Firebase nodes.
        $source = request()->input('source');

        if (!in_array($source, ['reports', 'complaints'], true)) {
            return redirect()
                ->back()
                ->with('error', 'Invalid report type.');
        }

        // Verify the record exists before updating.
        $reference = $this->database
            ->getReference($source . '/' . $id);

        $record = $reference->getValue();

        if (!is_array($record)) {
            return redirect()
                ->back()
                ->with('error', 'Report or complaint not found.');
        }

        $reference->update([
            'status' => 'Resolved',
            'resolved_at' => now()->valueOf(),
        ]);

        return redirect()
            ->back()
            ->with('success', 'Report or complaint resolved successfully.');
    }
}