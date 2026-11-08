@extends('admin.layout')

@section('title', 'UniThrift Admin | Analytics')

@section('content')
    <div class="container-fluid py-4 analytics-index">
        <div class="d-flex justify-content-between align-items-center flex-wrap gap-3 mb-4">
            <div>
                <h1 class="h3 mb-1">Analytics</h1>
                <p class="text-muted mb-0">Monitor user registrations and account statuses.</p>
            </div>
            <a href="{{ route('admin.analytics.export', request()->only('from', 'to')) }}" class="btn btn-outline-primary">
                Export CSV
            </a>
        </div>

        <form method="GET" action="{{ route('admin.analytics.index') }}" class="card card-body mb-4">
            <div class="row g-3 align-items-end">
                <div class="col-12 col-md-4">
                    <label for="from" class="form-label">From date</label>
                    <input type="date" id="from" name="from" class="form-control"
                        value="{{ request('from', $from->toDateString()) }}" required>
                </div>
                <div class="col-12 col-md-4">
                    <label for="to" class="form-label">To date</label>
                    <input type="date" id="to" name="to" class="form-control"
                        value="{{ request('to', $to->toDateString()) }}" required>
                </div>
                <div class="col-12 col-md-4 d-flex flex-wrap gap-2">
                    <button type="submit" class="btn btn-primary">Apply Filters</button>
                    <a href="{{ route('admin.analytics.index') }}" class="btn btn-outline-secondary">Reset</a>
                </div>
            </div>
            @if ($errors->any())
                <div class="alert alert-danger mt-3 mb-0">Please check the selected date range.</div>
            @endif
        </form>

        <div class="row g-3 mb-4">
            <div class="col-12 col-sm-6 col-xl-3">
                <div class="card h-100 shadow-sm"><div class="card-body">
                    <div class="text-muted small">Total Users</div>
                    <div class="h2 mb-0">{{ number_format($totalUsers) }}</div>
                </div></div>
            </div>
            <div class="col-12 col-sm-6 col-xl-3">
                <div class="card h-100 shadow-sm"><div class="card-body">
                    <div class="text-muted small">Active Accounts</div>
                    <div class="h2 text-success mb-0">{{ number_format($activeUsers) }}</div>
                </div></div>
            </div>
            <div class="col-12 col-sm-6 col-xl-3">
                <div class="card h-100 shadow-sm"><div class="card-body">
                    <div class="text-muted small">Suspended Accounts</div>
                    <div class="h2 text-warning mb-0">{{ number_format($suspendedUsers) }}</div>
                </div></div>
            </div>
            <div class="col-12 col-sm-6 col-xl-3">
                <div class="card h-100 shadow-sm"><div class="card-body">
                    <div class="text-muted small">Permanently Banned</div>
                    <div class="h2 text-danger mb-0">{{ number_format($bannedUsers) }}</div>
                </div></div>
            </div>
        </div>

        <div class="row g-4 mb-4">
            <div class="col-12 col-xl-8">
                <div class="card h-100 shadow-sm">
                    <div class="card-header bg-white py-3">
                        <h2 class="h5 mb-0">Registration Trends</h2>
                        <small class="text-muted">New registrations in the selected period</small>
                    </div>
                    <div class="card-body">
                        <div style="position:relative;height:320px;min-height:240px;">
                            <canvas id="registrationChart" aria-label="New registrations over time" role="img"></canvas>
                        </div>
                    </div>
                </div>
            </div>
            <div class="col-12 col-xl-4">
                <div class="card h-100 shadow-sm">
                    <div class="card-header bg-white py-3">
                        <h2 class="h5 mb-0">Account Status</h2>
                        <small class="text-muted">Current account distribution</small>
                    </div>
                    <div class="card-body">
                        <div style="position:relative;height:320px;min-height:240px;">
                            <canvas id="statusChart" aria-label="Distribution of account statuses" role="img"></canvas>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <div class="card shadow-sm">
            <div class="card-header bg-white py-3">
                <h2 class="h5 mb-0">Registration Report</h2>
            </div>
            <div class="table-responsive">
                <table class="table table-hover align-middle mb-0">
                    <thead>
                        <tr><th scope="col">Date</th><th scope="col" class="text-end">New Registrations</th></tr>
                    </thead>
                    <tbody>
                        @forelse ($reportRows as $row)
                            <tr>
                                <td>{{ \Carbon\Carbon::parse($row->report_date)->format('d M Y') }}</td>
                                <td class="text-end">{{ number_format($row->registrations) }}</td>
                            </tr>
                        @empty
                            <tr><td colspan="2" class="text-center text-muted py-4">No registrations found for this date range.</td></tr>
                        @endforelse
                    </tbody>
                </table>
            </div>
        </div>
    </div>
@endsection

@push('styles')
<style>
    .analytics-index { color:#242330; }
    .analytics-index .card {
        border:1px solid #E9E8F4;
        border-radius:16px;
        box-shadow:0 4px 18px rgba(35,32,75,.045) !important;
        overflow:hidden;
    }
    .analytics-index .card-header { border-bottom:1px solid #E9E8F4; }
    .analytics-index .form-control {
        min-height:44px;
        border:1px solid #E9E8F4;
        border-radius:11px;
    }
    .analytics-index .form-control:focus {
        border-color:#5145E5;
        box-shadow:0 0 0 3px #5145E51A;
    }
    .analytics-index .btn { border-radius:11px; font-weight:700; }
    .analytics-index .btn-primary { background:#5145E5; border-color:#5145E5; }
    .analytics-index .btn-primary:hover { background:#4338CA; border-color:#4338CA; }
    .analytics-index .btn-outline-primary { color:#5145E5; border-color:#5145E5; }
    .analytics-index .btn-outline-primary:hover { color:#fff; background:#5145E5; }
    .analytics-index .table thead th { background:#F3F2FF; color:#555466; border-bottom:0; }
    .analytics-index .table td { border-color:#F0EFF8; }
    @media(max-width:575px) {
        .analytics-index .card-body { padding:16px; }
    }
</style>
@endpush

@push('scripts')
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function () {
            const registrationCanvas = document.getElementById('registrationChart');
            const statusCanvas = document.getElementById('statusChart');

            if (registrationCanvas) {
                new Chart(registrationCanvas, {
                    type: 'line',
                    data: {
                        labels: @json($registrationLabels),
                        datasets: [{
                            label: 'New registrations',
                            data: @json($registrationData),
                            borderColor: '#5145E5',
                            backgroundColor: 'rgba(81, 69, 229, 0.12)',
                            fill: true,
                            tension: 0.35,
                            pointRadius: 3,
                            pointBackgroundColor: '#5145E5',
                            pointBorderColor: '#FFFFFF',
                            pointBorderWidth: 2
                        }]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: { legend: { labels: { color: '#555466' } } },
                        scales: {
                            x: { grid: { display: false }, ticks: { color: '#777687' } },
                            y: {
                                beginAtZero: true,
                                ticks: { precision: 0, color: '#777687' },
                                grid: { color: '#E9E8F4' }
                            }
                        }
                    }
                });
            }

            if (statusCanvas) {
                new Chart(statusCanvas, {
                    type: 'doughnut',
                    data: {
                        labels: @json($statusLabels),
                        datasets: [{
                            data: @json($statusData),
                            backgroundColor: ['#5145E5', '#918AF0', '#D0CCFA'],
                            borderColor: '#FFFFFF',
                            borderWidth: 3,
                            hoverOffset: 5
                        }]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        cutout: '68%',
                        plugins: {
                            legend: {
                                position: 'bottom',
                                labels: { color: '#555466', padding: 18, usePointStyle: true }
                            }
                        }
                    }
                });
            }
        });
    </script>
@endpush