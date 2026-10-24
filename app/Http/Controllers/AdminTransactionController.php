<?php

namespace App\Http\Controllers;

use Kreait\Firebase\Contract\Database;

class AdminTransactionController extends Controller
{
    protected $database;

    public function __construct(Database $database)
    {
        $this->database = $database;
    }

    public function index()
    {
        // Load orders, or use transactions if orders is empty.
        $orders = collect(
            $this->database->getReference('orders')->getValue() ?? []
        );

        $transactions = $orders->isNotEmpty()
            ? $orders
            : collect(
                $this->database->getReference('transactions')->getValue() ?? []
            );

        // Load student profiles from Firebase.
        $users = collect(
            $this->database->getReference('users')->getValue() ?? []
        );

        // Build a lookup table: Firebase UID => student name.
        $userNames = [];

        foreach ($users as $userKey => $user) {
            if (!is_array($user)) {
                continue;
            }

            $name = trim((string) (
                $user['name']
                ?? $user['full_name']
                ?? $user['display_name']
                ?? $user['username']
                ?? ''
            ));

            if ($name === '') {
                continue;
            }

            // Support both UID-keyed records and UID fields.
            $userNames[(string) $userKey] = $name;

            foreach (['uid', 'user_id', 'user_uid'] as $uidField) {
                if (!empty($user[$uidField])) {
                    $userNames[(string) $user[$uidField]] = $name;
                }
            }
        }

        // Resolve IDs into names without modifying Firebase records.
        $transactions = $transactions->map(
            function ($row, $key) use ($userNames) {
                if (!is_array($row)) {
                    $row = [];
                }

                $row['_key'] = (string) $key;

                foreach (['buyer', 'seller'] as $role) {
                    $nameField = $role . '_name';

                    // Keep a real name already saved in the transaction.
                    $savedName = trim((string) ($row[$nameField] ?? ''));

                    if ($savedName !== '') {
                        continue;
                    }

                    // Try the UID field first, then the ID field.
                    $identifiers = array_filter([
                        $row[$role . '_uid'] ?? null,
                        $row[$role . '_id'] ?? null,
                        $row[$role] ?? null,
                    ], fn($value) => is_scalar($value)
                            && trim((string) $value) !== '');

                    $resolvedName = null;
                    $fallbackValue = null;

                    foreach ($identifiers as $identifier) {
                        $identifier = trim((string) $identifier);

                        // If this identifier belongs to a registered user,
                        // use that user's name.
                        if (isset($userNames[$identifier])) {
                            $resolvedName = $userNames[$identifier];
                            break;
                        }

                        if ($fallbackValue === null) {
                            $fallbackValue = $identifier;
                        }
                    }

                    if ($resolvedName !== null) {
                        $row[$nameField] = $resolvedName;
                    } elseif (
                        $fallbackValue !== null
                        && strlen($fallbackValue) <= 20
                    ) {
                        // Preserve short values that may already be names,
                        // such as "irdina" or "najwa".
                        $row[$nameField] = $fallbackValue;
                    } else {
                        // Do not display a long Firebase UID as a name.
                        $row[$nameField] = 'Unknown user';
                    }
                }

                return $row;
            }
        );

        $completedCount = $transactions->filter(function ($row) {
            $status = strtolower((string) (
                $row['transaction_status']
                ?? $row['order_status']
                ?? $row['status']
                ?? ''
            ));

            $payment = strtolower((string) (
                $row['payment_status'] ?? ''
            ));

            return in_array(
                $status,
                ['completed', 'success', 'successful'],
                true
            ) || in_array(
                $payment,
                ['paid', 'completed', 'success', 'successful'],
                true
            );
        })->count();

        $pendingCount = $transactions->filter(function ($row) {
            return in_array(
                strtolower((string) (
                    $row['transaction_status']
                    ?? $row['order_status']
                    ?? $row['status']
                    ?? 'pending'
                )),
                ['pending', 'processing', 'awaiting payment'],
                true
            );
        })->count();

        $failedCount = $transactions->filter(function ($row) {
            return in_array(
                strtolower((string) (
                    $row['transaction_status']
                    ?? $row['order_status']
                    ?? $row['status']
                    ?? ''
                )),
                ['cancelled', 'canceled', 'failed'],
                true
            );
        })->count();

        return view(
            'admin.transactions',
            compact(
                'transactions',
                'completedCount',
                'pendingCount',
                'failedCount'
            ) + ['activePage' => 'transactions']
        );
    }
}
