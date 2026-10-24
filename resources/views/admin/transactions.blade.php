@extends('admin.layout')

@section('title', 'UniThrift Admin | Transactions')

@section('content')
    <section class="page-heading">
        <div>
            <h1>Transactions</h1>
            <p>Monitor transaction records, buyer and seller details, and payment status.</p>
        </div>
        <span class="date-pill">Financial activity</span>
    </section>

    <section class="metrics">
        <article class="metric">
            <div class="metric-label">Total Transactions</div>
            <div class="metric-value" style="margin-top:16px">{{ $transactions->count() }}</div>
            <div class="metric-period">All records</div>
        </article>

        <article class="metric">
            <div class="metric-label">Completed</div>
            <div class="metric-value" style="margin-top:16px">{{ $completedCount }}</div>
            <div class="metric-period">Completed or paid</div>
        </article>

        <article class="metric">
            <div class="metric-label">Pending</div>
            <div class="metric-value" style="margin-top:16px">{{ $pendingCount }}</div>
            <div class="metric-period">Awaiting processing</div>
        </article>

        <article class="metric">
            <div class="metric-label">Cancelled / Failed</div>
            <div class="metric-value" style="margin-top:16px">{{ $failedCount }}</div>
            <div class="metric-period">Not completed</div>
        </article>
    </section>

    <section class="panel">
        <div class="panel-heading">
            <div>
                <h2>Transaction Records</h2>
                <div class="panel-subtitle">
                    Each row is read from Firebase transaction/order records.
                </div>
            </div>
            <span class="select">{{ $transactions->count() }} records</span>
        </div>

        @if($transactions->isEmpty())
            <div class="empty-state">
                <div class="empty-icon">⇄</div>
                No transactions recorded yet.
            </div>
        @else
            <div class="table-wrap">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Transaction ID</th>
                            <th>Buyer</th>
                            <th>Seller</th>
                            <th>Product</th>
                            <th>Amount</th>
                            <th>Payment Status</th>
                            <th>Transaction Status</th>
                            <th>Date</th>
                        </tr>
                    </thead>

                    <tbody>
                        @foreach($transactions as $transaction)
                                    <tr class="searchable">
                                        <td>
                                            <strong>{{ $transaction['_key'] ?? '-' }}</strong>
                                        </td>

                                        <td>
                                            {{ $transaction['buyer_name'] ?? 'Unknown user' }}
                                        </td>

                                        <td>
                                            {{ $transaction['seller_name'] ?? 'Unknown user' }}
                                        </td>

                                        <td>
                                            {{ $transaction['product_name'] ?? $transaction['product_id'] ?? '-' }}
                                        </td>

                                        <td>
                                            RM {{ number_format(
                                (float) (
                                    $transaction['amount']
                                    ?? $transaction['total_amount']
                                    ?? $transaction['price']
                                    ?? 0
                                ),
                                2
                            ) }}
                                        </td>

                                        <td>
                                            @php
                                                $pay = strtolower(
                                                    (string) ($transaction['payment_status'] ?? 'not recorded')
                                                );
                                            @endphp

                                            <span class="badge {{ in_array($pay, ['paid', 'completed', 'success', 'successful'])
                                ? 'badge-green'
                                : (in_array($pay, ['failed', 'cancelled', 'canceled'])
                                    ? 'badge-red'
                                    : 'badge-yellow') }}">
                                                {{ ucfirst($pay) }}
                                            </span>
                                        </td>

                                        <td>
                                            @php
                                                $st = strtolower(
                                                    (string) (
                                                        $transaction['transaction_status']
                                                        ?? $transaction['order_status']
                                                        ?? $transaction['status']
                                                        ?? 'pending'
                                                    )
                                                );
                                            @endphp

                                            <span class="badge {{ in_array($st, ['completed', 'success', 'successful'])
                                ? 'badge-green'
                                : (in_array($st, ['cancelled', 'canceled', 'failed'])
                                    ? 'badge-red'
                                    : 'badge-yellow') }}">
                                                {{ ucfirst($st) }}
                                            </span>
                                        </td>

                                        <td>
                                            @php
                                                $rawDate = $transaction['created_at']
                                                    ?? $transaction['transaction_date']
                                                    ?? $transaction['order_date']
                                                    ?? $transaction['date']
                                                    ?? null;

                                                $formattedDate = '-';

                                                if (is_numeric($rawDate) && (float) $rawDate > 0) {
                                                    // Firebase timestamps may be in seconds or milliseconds.
                                                    $timestamp = (float) $rawDate;

                                                    if ($timestamp > 9999999999) {
                                                        $timestamp /= 1000;
                                                    }

                                                    try {
                                                        $formattedDate = \Carbon\Carbon::createFromTimestamp(
                                                            (int) $timestamp,
                                                            'Asia/Kuala_Lumpur'
                                                        )->format('d M Y, h:i A');
                                                    } catch (\Throwable $e) {
                                                        $formattedDate = 'Invalid date';
                                                    }
                                                } elseif (is_string($rawDate) && trim($rawDate) !== '') {
                                                    try {
                                                        $formattedDate = \Carbon\Carbon::parse($rawDate)
                                                            ->setTimezone('Asia/Kuala_Lumpur')
                                                            ->format('d M Y, h:i A');
                                                    } catch (\Throwable $e) {
                                                        $formattedDate = $rawDate;
                                                    }
                                                }
                                            @endphp

                                            {{ $formattedDate }}
                                        </td>
                                    </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
        @endif
    </section>
@endsection