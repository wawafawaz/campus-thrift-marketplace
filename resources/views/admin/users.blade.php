@extends('admin.layout')

@section('title', 'UniThrift Admin | Users')

@section('content')
    <section class="page-heading">
        <div>
            <h1>Users</h1>
            <p>Manage student accounts and enforce marketplace rules.</p>
        </div>
        <span class="date-pill">Account moderation</span>
    </section>

    @if (session('success'))
        <div class="notice" role="status">{{ session('success') }}</div>
    @endif

    @if (session('warning'))
        <div class="notice" role="alert">{{ session('warning') }}</div>
    @endif

    @if ($errors->any())
        <div class="notice" role="alert">
            <strong>Please check the following:</strong>
            <ul>
                @foreach ($errors->all() as $error)
                    <li>{{ $error }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    <div class="notice">
        New accounts are activated automatically. Suspensions last 14 days.
        Permanent bans remain in effect until an administrator restores the account.
    </div>

    @php
        $normaliseStatus = fn($user) =>
            strtolower(trim((string) ($user['status'] ?? 'active')));

        $isSuspendedStatus = fn($status) =>
            in_array($status, ['restricted', 'suspended'], true);
    @endphp

    <section class="metrics">
        <article class="metric">
            <div class="metric-label">Total Users</div>
            <div class="metric-value" style="margin-top:16px">
                {{ $users->count() }}
            </div>
            <div class="metric-period">Registered accounts</div>
        </article>

        <article class="metric">
            <div class="metric-label">Active</div>
            <div class="metric-value" style="margin-top:16px">
                {{ $users->filter(fn($u) => $normaliseStatus($u) === 'active')->count() }}
            </div>
            <div class="metric-period">Normal access</div>
        </article>

        <article class="metric">
            <div class="metric-label">Suspended</div>
            <div class="metric-value" style="margin-top:16px">
                {{ $users->filter(fn($u) => $isSuspendedStatus($normaliseStatus($u)))->count() }}
            </div>
            <div class="metric-period">Temporary restriction</div>
        </article>

        <article class="metric">
            <div class="metric-label">Banned</div>
            <div class="metric-value" style="margin-top:16px">
                {{ $users->filter(fn($u) => $normaliseStatus($u) === 'banned')->count() }}
            </div>
            <div class="metric-period">Permanent restriction</div>
        </article>
    </section>

    <section class="panel">
        <div class="panel-heading">
            <div>
                <h2>Student Accounts</h2>
                <div class="panel-subtitle">
                    Review account status and take moderation action.
                </div>
            </div>
            <span class="select">{{ $users->count() }} accounts</span>
        </div>

        @if ($users->isEmpty())
            <div class="empty-state">
                <div class="empty-icon">♙</div>
                No registered users found.
            </div>
        @else
            <div class="table-wrap">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>User</th>
                            <th>University Email</th>
                            <th>Status</th>
                            <th>Restriction Details</th>
                            <th>Actions</th>
                        </tr>
                    </thead>

                    <tbody>
                        @foreach ($users as $id => $user)
                            @php
                                $status = $normaliseStatus($user);
                                $isSuspended = $isSuspendedStatus($status);
                                $isBanned = $status === 'banned';
                                $isActive = $status === 'active';

                                $restrictedUntil = $user['restricted_until'] ?? null;
                                $expiryDisplay = '-';

                                if ($isBanned || $restrictedUntil === 'Permanent') {
                                    $expiryDisplay = 'Permanent';
                                } elseif (is_numeric($restrictedUntil) && (float) $restrictedUntil > 0) {
                                    try {
                                        $timestamp = (float) $restrictedUntil;

                                        if ($timestamp > 9999999999) {
                                            $timestamp /= 1000;
                                        }

                                        $expiryDisplay = \Illuminate\Support\Carbon::createFromTimestamp(
                                            (int) $timestamp
                                        )->format('d M Y, h:i A');
                                    } catch (\Throwable $e) {
                                        $expiryDisplay = (string) $restrictedUntil;
                                    }
                                } elseif (is_string($restrictedUntil) && trim($restrictedUntil) !== '') {
                                    try {
                                        $expiryDisplay = \Illuminate\Support\Carbon::parse(
                                            $restrictedUntil
                                        )->format('d M Y, h:i A');
                                    } catch (\Throwable $e) {
                                        $expiryDisplay = $restrictedUntil;
                                    }
                                }

                                $modalKey = preg_replace('/[^a-zA-Z0-9_-]/', '', (string) $id);
                            @endphp

                            <tr class="searchable">
                                <td>
                                    <strong>{{ $user['name'] ?? 'Unnamed user' }}</strong>
                                    <span class="secondary">ID: {{ $id }}</span>
                                </td>

                                <td>{{ $user['email'] ?? '-' }}</td>

                                <td>
                                    <span class="badge {{ $isActive ? 'badge-green' : ($isBanned ? 'badge-red' : 'badge-yellow') }}">
                                        {{ $isSuspended
                                            ? 'Suspended'
                                            : ($isBanned ? 'Banned' : ($isActive ? 'Active' : ucfirst($status))) }}
                                    </span>
                                </td>

                                <td>
                                    @if ($isSuspended || $isBanned)
                                        <strong>
                                            {{ $user['restriction_reason'] ?? 'Policy violation' }}
                                        </strong>
                                        <span class="secondary">
                                            {{ $isBanned
                                                ? 'Permanent ban'
                                                : 'Suspended until: ' . $expiryDisplay }}
                                        </span>
                                    @else
                                        <span class="secondary">No restrictions recorded</span>
                                    @endif
                                </td>

                                <td>
                                    <div class="user-action-buttons">
                                        @if ($isSuspended || $isBanned)
                                            <form
                                                action="{{ url('/admin/users/' . $id . '/active') }}"
                                                method="POST"
                                                onsubmit="return confirm('Restore this account and allow marketplace access again?')"
                                            >
                                                @csrf
                                                <button class="btn btn-success" type="submit">
                                                    Restore access
                                                </button>
                                            </form>

                                        @elseif ($isActive)
                                            <button
                                                class="btn btn-warning"
                                                type="button"
                                                onclick="openRestrictionModal('suspend-modal-{{ $modalKey }}')"
                                            >
                                                Suspend
                                            </button>

                                            <button
                                                class="btn btn-danger"
                                                type="button"
                                                onclick="openRestrictionModal('ban-modal-{{ $modalKey }}')"
                                            >
                                                Ban permanently
                                            </button>
                                        @else
                                            <span class="secondary">
                                                Review account status before taking action.
                                            </span>
                                        @endif
                                    </div>
                                </td>
                            </tr>

                            @if ($isActive)
                                {{-- Suspension popup --}}
                                <div
                                    id="suspend-modal-{{ $modalKey }}"
                                    class="restriction-modal"
                                    aria-hidden="true"
                                    onclick="closeRestrictionModalOnBackdrop(event, this)"
                                >
                                    <div
                                        class="restriction-modal-content"
                                        role="dialog"
                                        aria-modal="true"
                                        aria-labelledby="suspend-title-{{ $modalKey }}"
                                    >
                                        <button
                                            type="button"
                                            class="restriction-modal-close"
                                            onclick="closeRestrictionModal('suspend-modal-{{ $modalKey }}')"
                                            aria-label="Close popup"
                                        >&times;</button>

                                        <div class="modal-icon suspend-icon">!</div>

                                        <h2 id="suspend-title-{{ $modalKey }}">
                                            Suspend User Account
                                        </h2>

                                        <p class="restriction-modal-description">
                                            Suspend <strong>{{ $user['name'] ?? 'this user' }}</strong>
                                            for 14 days. The student will not be able to access
                                            the marketplace during the suspension.
                                        </p>

                                        <form
                                            action="{{ url('/admin/users/' . $id . '/restrict') }}"
                                            method="POST"
                                            onsubmit="return confirm('Confirm suspending this account for 14 days?')"
                                        >
                                            @csrf

                                            <div class="restriction-field">
                                                <label for="suspend-reason-{{ $modalKey }}">
                                                    Restriction reason <span class="required">*</span>
                                                </label>

                                                <select
                                                    id="suspend-reason-{{ $modalKey }}"
                                                    name="reason"
                                                    required
                                                >
                                                    <option value="">Select a reason</option>
                                                    @foreach ($suspensionReasons as $code => $label)
                                                        <option value="{{ $code }}">{{ $label }}</option>
                                                    @endforeach
                                                </select>
                                            </div>

                                            <div class="restriction-field">
                                                <label for="suspend-details-{{ $modalKey }}">
                                                    Additional details
                                                </label>

                                                <textarea
                                                    id="suspend-details-{{ $modalKey }}"
                                                    name="details"
                                                    rows="4"
                                                    maxlength="500"
                                                    placeholder="Explain why this account needs to be suspended..."
                                                ></textarea>

                                                <small>Optional. Maximum 500 characters.</small>
                                            </div>

                                            <div class="restriction-modal-actions">
                                                <button
                                                    type="button"
                                                    class="btn btn-secondary"
                                                    onclick="closeRestrictionModal('suspend-modal-{{ $modalKey }}')"
                                                >
                                                    Cancel
                                                </button>

                                                <button type="submit" class="btn btn-warning">
                                                    Confirm suspension
                                                </button>
                                            </div>
                                        </form>
                                    </div>
                                </div>

                                {{-- Permanent-ban popup --}}
                                <div
                                    id="ban-modal-{{ $modalKey }}"
                                    class="restriction-modal"
                                    aria-hidden="true"
                                    onclick="closeRestrictionModalOnBackdrop(event, this)"
                                >
                                    <div
                                        class="restriction-modal-content"
                                        role="dialog"
                                        aria-modal="true"
                                        aria-labelledby="ban-title-{{ $modalKey }}"
                                    >
                                        <button
                                            type="button"
                                            class="restriction-modal-close"
                                            onclick="closeRestrictionModal('ban-modal-{{ $modalKey }}')"
                                            aria-label="Close popup"
                                        >&times;</button>

                                        <div class="modal-icon ban-icon">!</div>

                                        <h2 id="ban-title-{{ $modalKey }}">
                                            Permanently Ban User
                                        </h2>

                                        <p class="restriction-modal-description">
                                            Permanently ban <strong>{{ $user['name'] ?? 'this user' }}</strong>.
                                            The student will remain restricted until an administrator
                                            restores the account.
                                        </p>

                                        <form
                                            action="{{ url('/admin/users/' . $id . '/ban') }}"
                                            method="POST"
                                            onsubmit="return confirm('Permanently ban this account? The user will remain banned until an administrator restores access.')"
                                        >
                                            @csrf

                                            <div class="restriction-field">
                                                <label for="ban-reason-{{ $modalKey }}">
                                                    Restriction reason <span class="required">*</span>
                                                </label>

                                                <select
                                                    id="ban-reason-{{ $modalKey }}"
                                                    name="reason"
                                                    required
                                                >
                                                    <option value="">Select a reason</option>
                                                    @foreach ($banReasons as $code => $label)
                                                        <option value="{{ $code }}">{{ $label }}</option>
                                                    @endforeach
                                                </select>
                                            </div>

                                            <div class="restriction-field">
                                                <label for="ban-details-{{ $modalKey }}">
                                                    Additional details
                                                </label>

                                                <textarea
                                                    id="ban-details-{{ $modalKey }}"
                                                    name="details"
                                                    rows="4"
                                                    maxlength="500"
                                                    placeholder="Explain why this account needs to be permanently banned..."
                                                ></textarea>

                                                <small>Optional. Maximum 500 characters.</small>
                                            </div>

                                            <div class="restriction-modal-actions">
                                                <button
                                                    type="button"
                                                    class="btn btn-secondary"
                                                    onclick="closeRestrictionModal('ban-modal-{{ $modalKey }}')"
                                                >
                                                    Cancel
                                                </button>

                                                <button type="submit" class="btn btn-danger">
                                                    Confirm permanent ban
                                                </button>
                                            </div>
                                        </form>
                                    </div>
                                </div>
                            @endif
                        @endforeach
                    </tbody>
                </table>
            </div>
        @endif
    </section>
@endsection

<style>
    .user-action-buttons {
        display: flex;
        flex-direction: column;
        align-items: flex-start;
        gap: 8px;
        min-width: 140px;
    }

    .user-action-buttons form {
        margin: 0;
    }

    .user-action-buttons .btn {
        white-space: nowrap;
    }

    .restriction-modal {
        display: none;
        position: fixed;
        inset: 0;
        z-index: 99999;
        align-items: center;
        justify-content: center;
        padding: 20px;
        background: rgba(25, 43, 35, 0.56);
        backdrop-filter: blur(3px);
        overflow-y: auto;
    }

    .restriction-modal.is-open {
        display: flex;
    }

    .restriction-modal-content {
        position: relative;
        width: 100%;
        max-width: 480px;
        max-height: calc(100vh - 40px);
        overflow-y: auto;
        box-sizing: border-box;
        padding: 30px;
        border: 1px solid #e2ebe6;
        border-radius: 16px;
        background: #fff;
        box-shadow: 0 22px 70px rgba(0, 0, 0, 0.2);
        animation: restrictionModalIn 0.18s ease-out;
    }

    @keyframes restrictionModalIn {
        from {
            opacity: 0;
            transform: translateY(8px) scale(0.99);
        }
        to {
            opacity: 1;
            transform: translateY(0) scale(1);
        }
    }

    .restriction-modal-content h2 {
        margin: 0 35px 8px 0;
        color: #243b33;
        font-size: 21px;
        line-height: 1.35;
    }

    .restriction-modal-description {
        margin: 0 0 24px;
        color: #75847d;
        font-size: 13px;
        line-height: 1.7;
    }

    .restriction-modal-close {
        position: absolute;
        top: 15px;
        right: 15px;
        width: 34px;
        height: 34px;
        display: flex;
        align-items: center;
        justify-content: center;
        border: 0;
        border-radius: 9px;
        background: #f0f5f2;
        color: #52645a;
        font-size: 25px;
        cursor: pointer;
    }

    .restriction-modal-close:hover {
        background: #e3ece7;
    }

    .modal-icon {
        width: 42px;
        height: 42px;
        display: flex;
        align-items: center;
        justify-content: center;
        margin-bottom: 16px;
        border-radius: 12px;
        font-size: 22px;
        font-weight: 700;
    }

    .suspend-icon {
        color: #986600;
        background: #fff2d4;
    }

    .ban-icon {
        color: #c73939;
        background: #fde8e8;
    }

    .restriction-field {
        display: flex;
        flex-direction: column;
        gap: 8px;
        margin-bottom: 19px;
    }

    .restriction-field label {
        color: #34483e;
        font-size: 13px;
        font-weight: 600;
    }

    .restriction-field .required {
        color: #dc4545;
    }

    .restriction-field select,
    .restriction-field textarea {
        display: block;
        width: 100%;
        box-sizing: border-box;
        padding: 11px 12px;
        border: 1px solid #d8e3dd;
        border-radius: 8px;
        background: #fff;
        color: #2f4038;
        font: inherit;
        font-size: 13px;
    }

    .restriction-field select {
        min-height: 42px;
    }

    .restriction-field select:focus,
    .restriction-field textarea:focus {
        outline: none;
        border-color: #67bba0;
        box-shadow: 0 0 0 3px rgba(103, 187, 160, 0.15);
    }

    .restriction-field textarea {
        min-height: 100px;
        resize: vertical;
        line-height: 1.5;
    }

    .restriction-field small {
        color: #87938d;
        font-size: 11px;
    }

    .restriction-modal-actions {
        display: flex;
        justify-content: flex-end;
        flex-wrap: wrap;
        gap: 10px;
        margin-top: 25px;
        padding-top: 18px;
        border-top: 1px solid #edf1ee;
    }

    .btn-secondary {
        border: 1px solid #dce5e0;
        background: #edf2ef;
        color: #43564c;
    }

    .btn-secondary:hover {
        background: #e1eae5;
    }

    body.restriction-modal-open {
        overflow: hidden;
    }

    @media (max-width: 520px) {
        .restriction-modal {
            padding: 12px;
        }

        .restriction-modal-content {
            padding: 24px 18px;
            max-height: calc(100vh - 24px);
        }

        .restriction-modal-actions {
            flex-direction: column-reverse;
        }

        .restriction-modal-actions button {
            width: 100%;
        }
    }
</style>

<script>
    function openRestrictionModal(modalId) {
        const modal = document.getElementById(modalId);

        if (!modal) return;

        modal.classList.add('is-open');
        modal.setAttribute('aria-hidden', 'false');
        document.body.classList.add('restriction-modal-open');

        const firstField = modal.querySelector('select');
        if (firstField) firstField.focus();
    }

    function closeRestrictionModal(modalId) {
        const modal = document.getElementById(modalId);

        if (!modal) return;

        modal.classList.remove('is-open');
        modal.setAttribute('aria-hidden', 'true');

        if (!document.querySelector('.restriction-modal.is-open')) {
            document.body.classList.remove('restriction-modal-open');
        }
    }

    function closeRestrictionModalOnBackdrop(event, modal) {
        if (event.target === modal) {
            closeRestrictionModal(modal.id);
        }
    }

    document.addEventListener('keydown', function (event) {
        if (event.key === 'Escape') {
            document.querySelectorAll('.restriction-modal.is-open')
                .forEach(function (modal) {
                    closeRestrictionModal(modal.id);
                });
        }
    });
</script>