@extends('admin.layout')
@section('title', 'UniThrift Admin | Orders')
@section('content')
    <section class="page-heading">
        <div>
            <h1>Orders</h1>
            <p>Monitor purchase records and the order lifecycle between campus buyers and sellers.</p>
        </div><span class="date-pill">Order monitoring</span>
    </section>
    <section class="metrics">
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Total Orders</div>
                    <div class="metric-period">Order records</div>
                </div>
                <div class="metric-icon">▱</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ $orders->count() }}</div>
            </div>
        </article>
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Completed</div>
                    <div class="metric-period">Completed or paid</div>
                </div>
                <div class="metric-icon">✓</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ $completedCount }}</div>
            </div>
        </article>
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Pending</div>
                    <div class="metric-period">Awaiting next step</div>
                </div>
                <div class="metric-icon">◷</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ $pendingCount }}</div>
            </div>
        </article>
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Cancelled / Failed</div>
                    <div class="metric-period">Not completed</div>
                </div>
                <div class="metric-icon">×</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ $cancelledCount }}</div>
            </div>
        </article>
    </section>
    <section class="panel">
        <div class="panel-heading">
            <div>
                <h2>Order Records</h2>
                <div class="panel-subtitle">Uses the orders collection when available, otherwise transaction records.</div>
            </div><span class="select">{{ $orders->count() }} records</span>
        </div>
        @if($orders->isEmpty())
            <div class="empty-state">
                <div class="empty-icon">▱</div>No order records are available yet.
        </div>@else<div class="table-wrap">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Order ID</th>
                        <th>Buyer</th>
                        <th>Seller</th>
                        <th>Product</th>
                        <th>Amount</th>
                        <th>Payment</th>
                        <th>Order Status</th>
                        <th>Date</th>
                    </tr>
                </thead>
                <tbody>@foreach($orders as $order)
                    <tr class="searchable">
                        <td><strong>{{ $order['order_id'] ?? $order['transaction_id'] ?? $order['_key'] }}</strong></td>
                        <td>{{ $order['buyer_name'] ?? $order['buyer_id'] ?? $order['buyer_uid'] ?? '-' }}</td>
                        <td>{{ $order['seller_name'] ?? $order['seller_id'] ?? $order['seller_uid'] ?? '-' }}</td>
                        <td>{{ $order['product_name'] ?? $order['product_id'] ?? '-' }}</td>
                        <td>RM
                            {{ number_format((float) ($order['amount'] ?? $order['total_amount'] ?? $order['price'] ?? 0), 2) }}
                        </td>
                        <td>{{ ucfirst((string) ($order['payment_status'] ?? 'Not recorded')) }}</td>
                        <td>@php $s = strtolower((string) ($order['order_status'] ?? $order['transaction_status'] ?? $order['status'] ?? 'Pending')); @endphp<span
                                class="badge {{ in_array($s, ['completed', 'paid', 'success', 'successful']) ? 'badge-green' : (in_array($s, ['cancelled', 'canceled', 'failed']) ? 'badge-red' : 'badge-yellow') }}">{{ ucfirst($s) }}</span>
                        </td>
                        <td>{{ $order['created_at'] ?? $order['order_date'] ?? $order['date'] ?? '-' }}</td>
                </tr>@endforeach
                </tbody>
            </table>
        </div>@endif
    </section>
@endsection