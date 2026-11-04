<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Kreait\Firebase\Contract\Database;
use Throwable;

class RestoreExpiredSuspensions extends Command
{
    protected $signature = 'accounts:restore-expired';

    protected $description = 'Automatically restore student accounts after their 14-day suspension expires';

    public function __construct(
        protected Database $database
    ) {
        parent::__construct();
    }

    public function handle(): int
    {
        $rawUsers = $this->database
            ->getReference('users')
            ->getValue();

        // Normalise Firebase data into PHP arrays.
        $users = json_decode(
            json_encode($rawUsers),
            true
        ) ?? [];

        $nowMs = (int) floor(microtime(true) * 1000);
        $restoredCount = 0;

        $this->info('Current timestamp: ' . $nowMs);
        $this->info('Total user records found: ' . count($users));

        foreach ($users as $uid => $user) {
            if (!is_array($user)) {
                continue;
            }

            $status = strtolower(
                trim((string) ($user['status'] ?? ''))
            );

            if ($status !== 'suspended') {
                continue;
            }

            $restrictedUntil = $user['restricted_until'] ?? null;

            $this->line(
                "Checking UID: {$uid} | Expiry: " .
                var_export($restrictedUntil, true)
            );

            if (!is_numeric($restrictedUntil)) {
                $this->warn("Skipped {$uid}: Invalid expiry timestamp.");
                continue;
            }

            if ((int) $restrictedUntil > $nowMs) {
                $this->warn("Skipped {$uid}: Suspension has not expired.");
                continue;
            }

            $this->info("Restoring account: {$uid}");

            $userRef = $this->database
                ->getReference('users/' . $uid);

            $userRef->update([
                'status' => 'Active',
                'restriction_reason' => null,
                'restriction_code' => null,
                'restricted_at' => null,
                'restricted_until' => null,
                'updated_at' => $nowMs,
            ]);

            $this->sendRestorationNotification(
                (string) $uid,
                $nowMs
            );

            $restoredCount++;

            $this->info("Successfully restored: {$uid}");
        }

        $this->info(
            "Completed. {$restoredCount} account(s) restored."
        );

        return self::SUCCESS;
    }

    private function sendRestorationNotification(
        string $uid,
        int $createdAt
    ): void {
        try {
            $notificationRef = $this->database
                ->getReference('notifications/' . $uid)
                ->push();

            $notificationRef->set([
                'title' => 'Account restored',
                'message' => 'Your 14-day suspension has expired. Your UniThrift account has been automatically restored. You can access the marketplace again.',
                'type' => 'account_restored',
                'read' => false,
                'created_at' => $createdAt,
            ]);
        } catch (Throwable $e) {
            report($e);

            $this->warn(
                "Account {$uid} was restored, but notification delivery failed."
            );
        }
    }
}
