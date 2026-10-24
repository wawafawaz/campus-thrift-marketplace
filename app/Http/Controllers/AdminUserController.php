<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Kreait\Firebase\Contract\Database;
use Throwable;

class AdminUserController extends Controller
{
    /**
     * Reasons for temporary 14-day suspensions.
     */
    private const SUSPENSION_REASONS = [
        'misleading_listing' => 'Suspicious or misleading listing',
        'inappropriate_content' => 'Inappropriate content or listing',
        'spam' => 'Spam or repeated unwanted activity',
        'minor_transaction_violation' => 'Minor transaction violation',
        'disrespectful_communication' => 'Uncooperative or disrespectful communication',
        'marketplace_guidelines' => 'Failure to follow marketplace guidelines',
        'other_temporary_violation' => 'Other temporary policy violation',
    ];

    /**
     * Reasons for permanent bans due to serious misconduct.
     */
    private const BAN_REASONS = [
        'confirmed_fraud' => 'Confirmed fraud, scam, or deliberate deception',
        'severe_harassment' => 'Severe harassment, threats, or abusive behaviour',
        'repeated_serious_violations' => 'Repeated serious violations after previous suspension',
        'prohibited_items' => 'Selling illegal, counterfeit, or prohibited items',
        'security_abuse' => 'Account abuse, identity fraud, or security attacks',
        'payment_fraud' => 'Payment fraud or deliberate financial misconduct',
        'other_serious_violation' => 'Other serious or irredeemable policy violation',
    ];

    public function __construct(
        protected Database $database
    ) {
    }

    public function index()
    {
        $raw = $this->database
            ->getReference('users')
            ->getValue();

        $users = collect($raw ?? []);

        return view('admin.users', [
            'users' => $users,
            'activePage' => 'users',
            'suspensionReasons' => self::SUSPENSION_REASONS,
            'banReasons' => self::BAN_REASONS,
        ]);
    }

    /**
     * Approve a pending account or restore a restricted account.
     */
    public function setActive(string $id)
    {
        $userRef = $this->database->getReference('users/' . $id);
        $user = $userRef->getValue();

        if (!is_array($user)) {
            abort(404, 'User account not found.');
        }

        $status = strtolower(
            trim((string) ($user['status'] ?? 'pending'))
        );

        if (
            !in_array($status, [
                'pending',
                'awaiting_approval',
                'awaiting approval',
                'suspended',
                'restricted',
                'banned',
            ], true)
        ) {
            return redirect()
                ->route('admin.users')
                ->withErrors([
                    'account' => 'This account does not need approval or restoration.',
                ]);
        }

        $now = now();
        $nowMs = $now->getTimestamp() * 1000;

        $userRef->update([
            'status' => 'Active',
            'restriction_reason' => null,
            'restriction_code' => null,
            'restricted_at' => null,
            'restricted_until' => null,
            'updated_at' => $nowMs,
        ]);

        $wasPending = in_array($status, [
            'pending',
            'awaiting_approval',
            'awaiting approval',
        ], true);

        $message = $wasPending
            ? 'Your UniThrift account registration has been approved. You can now access the marketplace.'
            : 'Your UniThrift account has been restored. You can access the marketplace again.';

        $notificationSaved = $this->createNotification(
            $id,
            $wasPending ? 'Account approved' : 'Account restored',
            $message,
            $wasPending ? 'account_approved' : 'account_restored',
            $nowMs
        );

        $redirect = redirect()
            ->route('admin.users')
            ->with(
                'success',
                $wasPending
                ? 'User account approved.'
                : 'User account restored successfully.'
            );

        if (!$notificationSaved) {
            $redirect->with(
                'warning',
                'The account status was updated, but its notification could not be saved.'
            );
        }

        return $redirect;
    }

    /**
     * Suspend an active account for 14 days.
     */
    public function restrict(Request $request, string $id)
    {
        $validated = $request->validate([
            'reason' => [
                'required',
                'string',
                Rule::in(array_keys(self::SUSPENSION_REASONS)),
            ],
            'details' => ['nullable', 'string', 'max:500'],
        ]);

        $userRef = $this->database->getReference('users/' . $id);
        $user = $userRef->getValue();

        if (!is_array($user)) {
            abort(404, 'User account not found.');
        }

        $status = strtolower(
            trim((string) ($user['status'] ?? 'pending'))
        );

        if ($status !== 'active') {
            return redirect()
                ->route('admin.users')
                ->withErrors([
                    'account' => 'Only active accounts can be suspended. Restore or approve the account first.',
                ]);
        }

        $now = now();
        $until = $now->copy()->addDays(14);

        $nowMs = $now->getTimestamp() * 1000;
        $untilMs = $until->getTimestamp() * 1000;

        $reasonLabel = self::SUSPENSION_REASONS[$validated['reason']];
        $details = trim($validated['details'] ?? '');

        $reasonText = $details !== ''
            ? $reasonLabel . ': ' . $details
            : $reasonLabel;

        $userRef->update([
            'status' => 'Suspended',
            'restriction_reason' => $reasonText,
            'restriction_code' => $validated['reason'],
            'restricted_at' => $nowMs,
            'restricted_until' => $untilMs,
            'updated_at' => $nowMs,
        ]);

        $expiryText = $until->format('d M Y, h:i A');

        $notificationSaved = $this->createNotification(
            $id,
            'Account suspended for 14 days',
            'Your UniThrift account has been suspended for 14 days. Reason: '
            . $reasonText
            . '. Your account is scheduled to be restored on '
            . $expiryText
            . '.',
            'account_suspended',
            $nowMs,
            [
                'restriction_code' => $validated['reason'],
                'restricted_until' => $untilMs,
            ]
        );

        $redirect = redirect()
            ->route('admin.users')
            ->with('success', 'Account suspended for 14 days.');

        if (!$notificationSaved) {
            $redirect->with(
                'warning',
                'The account was suspended, but its notification could not be saved.'
            );
        }

        return $redirect;
    }

    /**
     * Permanently ban an active account.
     */
    public function ban(Request $request, string $id)
    {
        $validated = $request->validate([
            'reason' => [
                'required',
                'string',
                Rule::in(array_keys(self::BAN_REASONS)),
            ],
            'details' => ['nullable', 'string', 'max:500'],
        ]);

        $userRef = $this->database->getReference('users/' . $id);
        $user = $userRef->getValue();

        if (!is_array($user)) {
            abort(404, 'User account not found.');
        }

        $status = strtolower(
            trim((string) ($user['status'] ?? 'pending'))
        );

        if ($status !== 'active') {
            return redirect()
                ->route('admin.users')
                ->withErrors([
                    'account' => 'Only active accounts can be banned. Restore or approve the account first.',
                ]);
        }

        $now = now();
        $nowMs = $now->getTimestamp() * 1000;

        $reasonLabel = self::BAN_REASONS[$validated['reason']];
        $details = trim($validated['details'] ?? '');

        $reasonText = $details !== ''
            ? $reasonLabel . ': ' . $details
            : $reasonLabel;

        $userRef->update([
            'status' => 'Banned',
            'restriction_reason' => $reasonText,
            'restriction_code' => $validated['reason'],
            'restricted_at' => $nowMs,
            'restricted_until' => 'Permanent',
            'updated_at' => $nowMs,
        ]);

        $notificationSaved = $this->createNotification(
            $id,
            'Account permanently banned',
            'Your UniThrift account has been permanently banned. Reason: '
            . $reasonText
            . '. Contact the administrator if you believe this decision was made in error.',
            'account_banned',
            $nowMs,
            [
                'restriction_code' => $validated['reason'],
                'restricted_until' => 'Permanent',
            ]
        );

        $redirect = redirect()
            ->route('admin.users')
            ->with('success', 'User account has been permanently banned.');

        if (!$notificationSaved) {
            $redirect->with(
                'warning',
                'The account was banned, but its notification could not be saved.'
            );
        }

        return $redirect;
    }

    /**
     * Save an in-app notification in Firebase Realtime Database.
     */
    private function createNotification(
        string $userId,
        string $title,
        string $message,
        string $type,
        int $createdAt,
        array $extra = []
    ): bool {
        try {
            $notificationRef = $this->database
                ->getReference('notifications/' . $userId)
                ->push();

            $notificationRef->set([
                'title' => $title,
                'message' => $message,
                'type' => $type,
                'read' => false,
                'created_at' => $createdAt,
                ...$extra,
            ]);

            return true;
        } catch (Throwable $e) {
            report($e);

            return false;
        }
    }
}