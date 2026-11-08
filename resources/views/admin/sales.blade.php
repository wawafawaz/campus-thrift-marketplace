@extends('admin.layout')
@section('title', 'UniThrift Admin | Sales')
@section('content')
    <section class="page-heading">
        <div>
            <h1>Sales</h1>
            <p>Review completed marketplace sales and value trends. Gross sales value is not platform revenue unless
                UniThrift collects it.</p>
        </div><span class="date-pill">Completed / paid records</span>
    </section>
    <section class="metrics">
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Total Sales Value</div>
                    <div class="metric-period">Completed or paid transactions</div>
                </div>
                <div class="metric-icon">RM</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">RM {{ number_format($totalSalesValue, 2) }}</div>
            </div>
        </article>
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Completed Sales</div>
                    <div class="metric-period">Qualifying records</div>
                </div>
                <div class="metric-icon">✓</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ $sales->count() }}</div>
            </div>
        </article>
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Average Sale</div>
                    <div class="metric-period">Sales value / completed sales</div>
                </div>
                <div class="metric-icon">↗</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">RM {{ number_format($averageSale, 2) }}</div>
            </div>
        </article>
        <article class="metric">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Last 7 Days</div>
                    <div class="metric-period">Dated sales activity</div>
                </div>
                <div class="metric-icon">◷</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">RM {{ number_format(array_sum($chart['sales']), 2) }}</div>
            </div>
        </article>
    </section>
    <section class="analytics-grid">
        <article class="panel searchable">
            <div class="panel-heading">
                <div>
                    <h2>Sales Trend</h2>
                    <div class="panel-subtitle">Calculated from transaction dates for the last seven days</div>
                </div>
            </div><svg class="chart" viewBox="0 0 650 190" preserveAspectRatio="none" role="img"
                aria-label="Sales trend over the last seven days">
                <defs>
                    <linearGradient id="saleFill" x1="0" x2="0" y1="0" y2="1">
                        <stop offset="0%" stop-color="#5145E5" stop-opacity=".35" />
                        <stop offset="100%" stop-color="#5145E5" stop-opacity=".02" />
                    </linearGradient>
                </defs>
                <g stroke="#e7eeeb" stroke-dasharray="3 5">
                    <line x1="35" y1="25" x2="640" y2="25" />
                    <line x1="35" y1="65" x2="640" y2="65" />
                    <line x1="35" y1="105" x2="640" y2="105" />
                    <line x1="35" y1="145" x2="640" y2="145" />
                    <line x1="35" y1="175" x2="640" y2="175" />
                </g>
                <path d="{{ $chart['salesAreaPath'] }}" fill="url(#saleFill)" />
                <path d="{{ $chart['salesPath'] }}" fill="none" stroke="#5145E5" stroke-width="2.5" />
            </svg>
            <div class="chart-labels">@foreach($chart['labels'] as $label)<span>{{ $label }}</span>@endforeach</div>
            <div class="footnote">Only transactions with recognized completed or paid statuses contribute to sales value.
                Records without dates remain in the overall total.</div>
        </article>
        <article class="panel">
            <div class="panel-heading">
                <div>
                    <h2>Sales Definition</h2>
                    <div class="panel-subtitle">What is included in these figures?</div>
                </div>
            </div>
            <div class="quick-list">
                <div class="quick-link"><span>Completed or paid status</span><span class="badge badge-green">Included</span>
                </div>
                <div class="quick-link"><span>Cancelled or failed status</span><span class="badge badge-red">Excluded</span>
                </div>
                <div class="quick-link"><span>Pending payment</span><span class="badge badge-yellow">Excluded</span></div>
            </div>
        </article>
    </section>
    <section class="panel">
        <div class="panel-heading">
            <div>
                <h2>Completed Sales Records</h2>
                <div class="panel-subtitle">Items that have a completed or paid status in the available records.</div>
            </div><span class="select">{{ $sales->count() }} records</span>
        </div>@if($sales->isEmpty())
        <div class="empty-state">No completed sales records are available yet.</div>@else<div class="table-wrap">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Transaction ID</th>
                        <th>Buyer</th>
                        <th>Seller</th>
                        <th>Product</th>
                        <th>Sales Value</th>
                        <th>Payment</th>
                        <th>Date</th>
                    </tr>
                </thead>
                <tbody>@foreach($sales as $sale)
                    <tr class="searchable">
                        <td><strong>{{ $sale['transaction_id'] ?? $sale['order_id'] ?? $sale['_key'] }}</strong></td>
                        <td>{{ $sale['buyer_name'] ?? $sale['buyer_id'] ?? $sale['buyer_uid'] ?? '-' }}</td>
                        <td>{{ $sale['seller_name'] ?? $sale['seller_id'] ?? $sale['seller_uid'] ?? '-' }}</td>
                        <td>{{ $sale['product_name'] ?? $sale['product_id'] ?? '-' }}</td>
                        <td>RM
                            {{ number_format((float) ($sale['amount'] ?? $sale['total_amount'] ?? $sale['price'] ?? 0), 2) }}
                        </td>
                        <td><span
                                class="badge badge-green">{{ ucfirst((string) ($sale['payment_status'] ?? 'Completed')) }}</span>
                        </td>
                        <td>{{ $sale['created_at'] ?? $sale['transaction_date'] ?? $sale['date'] ?? '-' }}</td>
                </tr>@endforeach
                </tbody>
            </table>
        </div>@endif
    </section>
@endsection