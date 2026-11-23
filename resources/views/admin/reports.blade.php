@extends('admin.layout')

@section('title', 'UniThrift Admin | Reports & Complaints')

@section('content')

    <style>
        /* Reports table layout */
        .reports-table {
            width: 100%;
            min-width: 1250px;
            border-collapse: separate;
            border-spacing: 0;
        }

        .reports-table th,
        .reports-table td {
            vertical-align: middle;
        }

        /* Type column */
        .reports-table .type-column {
            width: 165px;
            min-width: 165px;
            white-space: nowrap;
            text-align: center;
        }

        .type-badge {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            white-space: nowrap;
            min-width: 135px;
            padding: 9px 12px;
            border-radius: 8px;
            font-size: 12px;
            font-weight: 600;
            line-height: 1.3;
        }

        .report-badge {
            background: #e8efff;
            color: #3157b7;
        }

        .complaint-badge {
            background: #fff0e5;
            color: #c56a24;
        }

        /* Keep long IDs and descriptions readable */
        .reports-table .id-column {
            min-width: 145px;
            max-width: 170px;
            overflow-wrap: anywhere;
        }

        .reports-table .description-column {
            min-width: 150px;
            max-width: 220px;
            overflow-wrap: anywhere;
        }

        .reports-table .order-column {
            min-width: 150px;
            max-width: 180px;
            overflow-wrap: anywhere;
        }

        .reports-table .action-column {
            min-width: 105px;
            white-space: nowrap;
        }

        .reports-table .status-column {
            min-width: 100px;
            white-space: nowrap;
        }

        .reports-table .product-column {
            min-width: 120px;
        }

        .reports-table .reason-column {
            min-width: 125px;
        }

        /* Table scrolling */
        .reports-table-wrap {
            width: 100%;
            overflow-x: auto;
            -webkit-overflow-scrolling: touch;
        }

        /* Status badges */
        .reports-table .badge {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            white-space: nowrap;
        }

        /* Resolve button */
        .reports-table .btn-success {
            white-space: nowrap;
        }
    </style>

    <section class="page-heading">
        <div>
            <h1>Reports &amp; Complaints</h1>
            <p>Investigate reports about product listings, user behaviour and marketplace transactions.</p>
        </div>

        <span class="date-pill">Safety and moderation</span>
    </section>

    {{-- REPORT METRICS --}}
    <section class="metrics">

        <article class="metric">
            <div class="metric-label">Total Reports</div>
            <div class="metric-value" style="margin-top:16px">
                {{ $reports->count() }}
            </div>
            <div class="metric-period">All submitted reports and complaints</div>
        </article>

        <article class="metric">
            <div class="metric-label">Pending Review</div>
            <div class="metric-value" style="margin-top:16px">
                {{ $pendingCount }}
            </div>
            <div class="metric-period">Awaiting administrator action</div>
        </article>

        <article class="metric">
            <div class="metric-label">Resolved</div>
            <div class="metric-value" style="margin-top:16px">
                {{ $resolvedCount }}
            </div>
            <div class="metric-period">Review completed</div>
        </article>

        <article class="metric">
            <div class="metric-label">Priority</div>
            <div class="metric-value" style="margin-top:16px">
                Review
            </div>
            <div class="metric-period">Check evidence before action</div>
        </article>

    </section>

    {{-- SUCCESS / ERROR MESSAGES --}}
    @if(session('success'))
        <div class="alert alert-success" role="alert">
            {{ session('success') }}
        </div>
    @endif

    @if(session('error'))
        <div class="alert alert-danger" role="alert">
            {{ session('error') }}
        </div>
    @endif

    {{-- SUBMITTED REPORTS --}}
    <section class="panel">

        <div class="panel-heading">
            <div>
                <h2>Submitted Reports</h2>
                <div class="panel-subtitle">
                    Review listing reports and order complaints submitted by students.
                </div>
            </div>

            <span class="select">
                {{ $reports->count() }} records
            </span>
        </div>

        @if($reports->isEmpty())

            <div class="empty-state">
                <div class="empty-icon">⚑</div>
                No reports or complaints have been submitted.
            </div>

        @else

            <div class="table-wrap reports-table-wrap">

                <table class="data-table reports-table">

                    <thead>
                        <tr>
                            <th>Report ID</th>
                            <th class="type-column">Type</th>
                            <th>Reporter</th>
                            <th>Reported User</th>
                            <th>Product</th>
                            <th>Order ID</th>
                            <th>Reason</th>
                            <th>Description</th>
                            <th>Status</th>
                            <th>Action</th>
                        </tr>
                    </thead>

                    <tbody>

                        @foreach($reports as $report)

                                @php
                                    $st = strtolower(trim(
                                        (string) ($report['status'] ?? 'pending')
                                    ));

                                    $source = $report['_source'] ?? 'reports';

                                    $reportType = $source === 'complaints'
                                        ? 'Order Complaint'
                                        : 'Listing Report';

                                    $reporterName = $report['reporter_name']
                                        ?? 'Unknown User';

                                    $reportedUserName = $report['reported_user_name']
                                        ?? 'Unknown User';

                                    $productName = $report['display_product_name']
                                        ?? $report['product_name_display']
                                        ?? $report['product_name']
                                        ?? 'Unknown Product';

                                    $orderId = $report['display_order_id']
                                        ?? $report['order_id']
                                        ?? '-';

                                    $reason = $report['reason'] ?? '-';

                                    $description = $report['description'] ?? '-';

                                    $isComplaint = $source === 'complaints';

                                    $isResolved = in_array(
                                        $st,
                                        ['resolved', 'closed'],
                                        true
                                    );

                                    $isRejected = $st === 'rejected';
                                @endphp

                                <tr class="searchable">

                                    {{-- REPORT ID --}}
                                    <td class="id-column">
                                        <strong>
                                            {{ $report['_key'] ?? '-' }}
                                        </strong>
                                    </td>

                                    {{-- REPORT TYPE --}}
                                    <td class="type-column">

                                        @if($isComplaint)

                                            <span class="type-badge complaint-badge">
                                                Order Complaint
                                            </span>

                                        @else

                                            <span class="type-badge report-badge">
                                                Listing Report
                                            </span>

                                        @endif

                                    </td>

                                    {{-- REPORTER --}}
                                    <td>
                                        {{ $reporterName }}
                                    </td>

                                    {{-- REPORTED USER --}}
                                    <td>
                                        {{ $reportedUserName }}
                                    </td>

                                    {{-- PRODUCT --}}
                                    <td class="product-column">
                                        {{ $productName }}
                                    </td>

                                    {{-- ORDER ID --}}
                                    <td class="order-column">
                                        {{ $orderId }}
                                    </td>

                                    {{-- REASON --}}
                                    <td class="reason-column">
                                        {{ $reason }}
                                    </td>

                                    {{-- DESCRIPTION --}}
                                    <td class="description-column">
                                        {{ $description }}
                                    </td>

                                    {{-- STATUS --}}
                                    <td class="status-column">

                                        <span class="badge
                                                        {{ $isResolved
                            ? 'badge-green'
                            : ($isRejected
                                ? 'badge-red'
                                : 'badge-yellow') }}">

                                            {{ ucfirst($st) }}

                                        </span>

                                    </td>

                                    {{-- ACTION --}}
                                    <td class="action-column">

                                        @if(!$isResolved && !$isRejected)

                                            <form action="{{ route('admin.reports.resolve', $report['_key']) }}" method="POST"
                                                onsubmit="return confirm('Mark this {{ strtolower($reportType) }} as resolved?')">

                                                @csrf

                                                <input type="hidden" name="source" value="{{ $source }}">

                                                <button type="submit" class="btn btn-success">

                                                    Resolve

                                                </button>

                                            </form>

                                        @else

                                            <span class="secondary">
                                                {{ $report['resolved_at'] ?? ucfirst($st) }}
                                            </span>

                                        @endif

                                    </td>

                                </tr>

                        @endforeach

                    </tbody>

                </table>

            </div>

        @endif

    </section>

@endsection