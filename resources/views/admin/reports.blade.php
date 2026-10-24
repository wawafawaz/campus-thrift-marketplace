@extends('admin.layout')
@section('title', 'UniThrift Admin | Reports & Complaints')
@section('content')
    <section class="page-heading">
        <div>
            <h1>Reports &amp; Complaints</h1>
            <p>Investigate reports about product listings, user behaviour and marketplace transactions.</p>
        </div><span class="date-pill">Safety and moderation</span>
    </section>
    <section class="metrics">
        <article class="metric">
            <div class="metric-label">Total Reports</div>
            <div class="metric-value" style="margin-top:16px">{{ $reports->count() }}</div>
            <div class="metric-period">All submitted reports</div>
        </article>
        <article class="metric">
            <div class="metric-label">Pending Review</div>
            <div class="metric-value" style="margin-top:16px">{{ $pendingCount }}</div>
            <div class="metric-period">Awaiting action</div>
        </article>
        <article class="metric">
            <div class="metric-label">Resolved</div>
            <div class="metric-value" style="margin-top:16px">{{ $resolvedCount }}</div>
            <div class="metric-period">Review completed</div>
        </article>
        <article class="metric">
            <div class="metric-label">Priority</div>
            <div class="metric-value" style="margin-top:16px">Review</div>
            <div class="metric-period">Check evidence before action</div>
        </article>
    </section>
    <section class="panel">
        <div class="panel-heading">
            <div>
                <h2>Submitted Reports</h2>
                <div class="panel-subtitle">Resolve a report after the administrator has reviewed the details.</div>
            </div><span class="select">{{ $reports->count() }} reports</span>
        </div>@if($reports->isEmpty())
            <div class="empty-state">
                <div class="empty-icon">⚑</div>No reports or complaints have been submitted.
        </div>@else<div class="table-wrap">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Report ID</th>
                        <th>Reporter</th>
                        <th>Reported User</th>
                        <th>Product</th>
                        <th>Reason</th>
                        <th>Description</th>
                        <th>Status</th>
                        <th>Action</th>
                    </tr>
                </thead>
                <tbody>@foreach($reports as $report)@php $st = strtolower((string) ($report['status'] ?? 'pending')); @endphp
                    <tr class="searchable">
                        <td><strong>{{ $report['_key'] }}</strong></td>
                        <td>{{ $report['reporter_id'] ?? '-' }}</td>
                        <td>{{ $report['reported_user_id'] ?? '-' }}</td>
                        <td>{{ $report['product_id'] ?? '-' }}</td>
                        <td>{{ $report['reason'] ?? '-' }}</td>
                        <td>{{ $report['description'] ?? '-' }}</td>
                        <td><span
                                class="badge {{ $st === 'resolved' || $st === 'closed' ? 'badge-green' : 'badge-yellow' }}">{{ ucfirst($st) }}</span>
                        </td>
                        <td>@if(!in_array($st, ['resolved', 'closed', 'rejected']))
                            <form action="/admin/reports/{{ $report['_key'] }}/resolve" method="POST"
                                onsubmit="return confirm('Mark this report as resolved?')">@csrf<button
                        class="btn btn-success" type="submit">Resolve</button></form>@else<span
                                    class="secondary">{{ $report['resolved_at'] ?? 'Closed' }}</span>@endif
                        </td>
                </tr>@endforeach
                </tbody>
            </table>
        </div>@endif
    </section>
@endsection