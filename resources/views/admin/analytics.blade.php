
@extends('admin.layout')
@section('title', 'UniThrift Admin | Analytics')
@section('content')
<section class="page-heading">
    <div>
        <h1>Analytics</h1>
        <p>Understand sales, product performance and user activity across the campus marketplace.</p>
    </div>
    <div class="date-pill">Last 7 days · Live database records</div>
</section>

<section class="metrics">
    <article class="metric searchable">
        <div class="metric-top">
            <div>
                <div class="metric-label">Completed Sales Value</div>
                <div class="metric-period">Verified completed/paid records</div>
            </div>
            <div class="metric-icon">RM</div>
        </div>
        <div class="metric-bottom">
            <div class="metric-value">RM {{ number_format($totalSalesValue, 2) }}</div>
        </div>
    </article>

    <article class="metric searchable">
        <div class="metric-top">
            <div>
                <div class="metric-label">Completed Sales</div>
                <div class="metric-period">Completed or paid records</div>
            </div>
            <div class="metric-icon">✓</div>
        </div>
        <div class="metric-bottom">
            <div class="metric-value">{{ $completed->count() }}</div>
        </div>
    </article>

    <article class="metric searchable">
        <div class="metric-top">
            <div>
                <div class="metric-label">Registered Users</div>
                <div class="metric-period">All registered marketplace users</div>
            </div>
            <div class="metric-icon">♙</div>
        </div>
        <div class="metric-bottom">
            <div class="metric-value">{{ $users->count() }}</div>
        </div>
    </article>

    <article class="metric searchable">
        <div class="metric-top">
            <div>
                <div class="metric-label">Product Listings</div>
                <div class="metric-period">All current records</div>
            </div>
            <div class="metric-icon">◇</div>
        </div>
        <div class="metric-bottom">
            <div class="metric-value">{{ $products->count() }}</div>
        </div>
    </article>
</section>

<section class="analytics-grid">
    <article class="panel searchable">
        <div class="panel-heading">
            <div>
                <h2>Sales Analytics</h2>
                <div class="panel-subtitle">Completed sales by transaction date</div>
            </div>
            <span class="select">Last 7 days</span>
        </div>

        <div class="summary-row">
            <div class="summary-item">
                <div class="summary-label">Total sales value</div>
                <div class="summary-value">RM {{ number_format($totalSalesValue, 2) }}</div>
            </div>
            <div class="summary-item">
                <div class="summary-label">Average sale</div>
                <div class="summary-value">RM {{ number_format($averageSale, 2) }}</div>
            </div>
            <div class="summary-item">
                <div class="summary-label">Records</div>
                <div class="summary-value">{{ $completed->count() }}</div>
            </div>
        </div>

        <svg class="chart" viewBox="0 0 650 190" preserveAspectRatio="none"
             role="img" aria-label="Sales value over the last seven days">
            <defs>
                <linearGradient id="salesFillA" x1="0" x2="0" y1="0" y2="1">
                    <stop offset="0%" stop-color="#72dfc8" stop-opacity=".35" />
                    <stop offset="100%" stop-color="#72dfc8" stop-opacity=".02" />
                </linearGradient>
            </defs>

            <g stroke="#e7eeeb" stroke-dasharray="3 5">
                <line x1="35" y1="25" x2="640" y2="25" />
                <line x1="35" y1="65" x2="640" y2="65" />
                <line x1="35" y1="105" x2="640" y2="105" />
                <line x1="35" y1="145" x2="640" y2="145" />
                <line x1="35" y1="175" x2="640" y2="175" />
            </g>

            <path d="{{ $chart['salesAreaPath'] }}" fill="url(#salesFillA)" />
            <path d="{{ $chart['salesPath'] }}" fill="none"
                  stroke="#55ceb3" stroke-width="2.5" />
            <path d="{{ $chart['ordersPath'] }}" fill="none"
                  stroke="#d5a7a2" stroke-width="1.7" stroke-dasharray="5 5" />
        </svg>

        <div class="chart-labels">
            @foreach($chart['labels'] as $label)
                <span>{{ $label }}</span>
            @endforeach
        </div>

        <div class="footnote">
            Dated transactions are required for the daily graph.
            Undated records still appear in overall totals.
        </div>
    </article>

    <article class="panel searchable">
        <div class="panel-heading">
            <div>
                <h2>Product Categories</h2>
                <div class="panel-subtitle">Listings grouped by category</div>
            </div>
        </div>

        @if($categoryCounts->isEmpty())
            <div class="empty-state">No product categories to analyse yet.</div>
        @else
            @php
                $maxCategory = max($categoryCounts->values()->all() ?: [1]);
            @endphp

            @foreach($categoryCounts as $category => $count)
                <div class="barrow searchable">
                    <span class="bar-label">{{ $category }}</span>
                    <div class="bar-track">
                        <div class="bar-fill"
                             style="width:{{ $maxCategory ? ($count / $maxCategory) * 100 : 0 }}%">
                        </div>
                    </div>
                    <span class="bar-count">{{ $count }}</span>
                </div>
            @endforeach
        @endif
    </article>
</section>

<section class="analytics-grid">
    <article class="panel searchable">
        <div class="panel-heading">
            <div>
                <h2>Top-Selling Products</h2>
                <div class="panel-subtitle">Ranked by matching completed transaction records</div>
            </div>
            <a class="select" href="/admin/products">Product list →</a>
        </div>

        <div class="table-wrap">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Product</th>
                        <th>Category</th>
                        <th>Price</th>
                        <th>Completed Sales</th>
                        <th>Status</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse($topProducts as $product)
                        <tr class="searchable">
                            <td>
                                <strong>{{ $product['name'] ?? $product['title'] ?? 'Unnamed item' }}</strong>
                                <span class="secondary">{{ $product['_key'] }}</span>
                            </td>
                            <td>{{ $product['category'] ?? 'Other' }}</td>
                            <td>RM {{ number_format((float) ($product['price'] ?? 0), 2) }}</td>
                            <td>{{ $product['_sales_count'] ?? 0 }}</td>
                            <td>
                                <span class="badge badge-mint">
                                    {{ ucfirst((string) ($product['status'] ?? 'Unknown')) }}
                                </span>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="5">
                                <div class="empty-state">No products found.</div>
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </article>

    <article class="panel searchable">
        <div class="panel-heading">
            <div>
                <h2>User Status</h2>
                <div class="panel-subtitle">Accounts grouped by status</div>
            </div>
        </div>

        @if($userStatuses->isEmpty())
            <div class="empty-state">No user records are available.</div>
        @else
            @php
                $maxUsers = max($userStatuses->values()->all() ?: [1]);
            @endphp

            @foreach($userStatuses as $label => $count)
                <div class="barrow searchable">
                    <span class="bar-label">{{ $label }}</span>
                    <div class="bar-track">
                        <div class="bar-fill"
                             style="width:{{ $maxUsers ? ($count / $maxUsers) * 100 : 0 }}%">
                        </div>
                    </div>
                    <span class="bar-count">{{ $count }}</span>
                </div>
            @endforeach
        @endif
    </article>
</section>

<section class="analytics-grid">
    <article class="panel searchable">
        <div class="panel-heading">
            <div>
                <h2>Reports &amp; Complaints</h2>
                <div class="panel-subtitle">Current report status distribution from Firebase</div>
            </div>
            <a class="select" href="/admin/reports">View reports →</a>
        </div>

        @php
            $reportStatuses = $reports->groupBy(function ($report) {
                return ucfirst(
                    strtolower(trim((string) ($report['status'] ?? 'Pending')) ?: 'Pending')
                );
            })->map->count()->sortDesc();

            $reportStatusColors = [
                'Resolved' => '#35b88f',
                'Closed' => '#7ba7bd',
                'Pending' => '#e9b44c',
                'In progress' => '#7c83db',
                'Rejected' => '#d86b6b',
            ];

            $maxReports = max($reportStatuses->values()->all() ?: [1]);
        @endphp

        @if($reportStatuses->isEmpty())
            <div class="empty-state">No reports or complaints have been submitted yet.</div>
        @else
            @foreach($reportStatuses as $status => $count)
                <div class="barrow searchable">
                    <span class="bar-label">{{ $status }}</span>
                    <div class="bar-track">
                        <div class="bar-fill"
                             style="width:{{ ($count / $maxReports) * 100 }}%; background:{{ $reportStatusColors[$status] ?? '#55ceb3' }}">
                        </div>
                    </div>
                    <span class="bar-count">{{ $count }}</span>
                </div>
            @endforeach
        @endif
    </article>

    <article class="panel searchable">
        <div class="panel-heading">
            <div>
                <h2>Marketplace Overview</h2>
                <div class="panel-subtitle">Current inventory and transaction activity</div>
            </div>
        </div>

        <div class="barrow">
            <span class="bar-label">Pending listings</span>
            <div class="bar-track">
                <div class="bar-fill"
                     style="width:{{ $products->count() ? ($pendingProducts / $products->count()) * 100 : 0 }}%">
                </div>
            </div>
            <span class="bar-count">{{ $pendingProducts }}</span>
        </div>

        <div class="barrow">
            <span class="bar-label">Approved listings</span>
            <div class="bar-track">
                <div class="bar-fill"
                     style="width:{{ $products->count() ? ($approvedProducts / $products->count()) * 100 : 0 }}%; background:#7ba7bd">
                </div>
            </div>
            <span class="bar-count">{{ $approvedProducts }}</span>
        </div>

        <div class="barrow">
            <span class="bar-label">Sold listings</span>
            <div class="bar-track">
                <div class="bar-fill"
                     style="width:{{ $products->count() ? ($soldProducts / $products->count()) * 100 : 0 }}%; background:#d5a7a2">
                </div>
            </div>
            <span class="bar-count">{{ $soldProducts }}</span>
        </div>

        <div class="barrow">
            <span class="bar-label">All transactions</span>
            <div class="bar-track">
                <div class="bar-fill"
                     style="width:{{ $transactions->count() ? ($completed->count() / $transactions->count()) * 100 : 0 }}%; background:#55ceb3">
                </div>
            </div>
            <span class="bar-count">{{ $transactions->count() }}</span>
        </div>

        <div class="footnote">
            These figures are read from the existing Firebase marketplace records.
        </div>
    </article>
</section>
@endsection
