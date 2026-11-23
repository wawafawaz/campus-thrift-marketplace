@extends('admin.layout')
@section('title', 'UniThrift Admin | Dashboard')
@section('content')
    <section class="page-heading">
        <div>
            <h1>Overview</h1>
            <p>Monitor your marketplace and manage the UniThrift community.</p>
        </div>
        <div class="date-pill">⌁ &nbsp; Sustainable campus marketplace</div>
    </section>
    <section class="metrics" aria-label="Marketplace statistics">
        <article class="metric searchable">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Total Users</div>
                    <div class="metric-period">Registered student accounts</div>
                </div>
                <div class="metric-icon">♙</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ number_format($totalUsers) }}</div>
                <div class="trend">● Users</div>
            </div>
        </article>
        <article class="metric searchable">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Total Products</div>
                    <div class="metric-period">All marketplace listings</div>
                </div>
                <div class="metric-icon">◇</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ number_format($totalProducts) }}</div>
                <div class="trend">● Listings</div>
            </div>
        </article>
        <article class="metric searchable">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Total Transactions</div>
                    <div class="metric-period">Marketplace records</div>
                </div>
                <div class="metric-icon">⇄</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ number_format($totalTransactions) }}</div>
                <div class="trend">● Records</div>
            </div>
        </article>
        <article class="metric searchable">
            <div class="metric-top">
                <div>
                    <div class="metric-label">Pending Reports</div>
                    <div class="metric-period">Require administrator review</div>
                </div>
                <div class="metric-icon">⚑</div>
            </div>
            <div class="metric-bottom">
                <div class="metric-value">{{ number_format($totalReports) }}</div>
                <div class="trend down">Review needed</div>
            </div>
        </article>
    </section>
    <section class="analytics-grid" id="analytics">
        <article class="panel searchable">
            <div class="panel-heading">
                <div>
                    <h2>Marketplace Analytics</h2>
                    <div class="panel-subtitle">
                        Monthly sales and completed transaction activity over the last 12 months
                    </div>
                </div><a class="select" href="{{ route('admin.analytics.index') }}">View analytics →</a>
            </div>
            <div class="summary-row">
                <div class="summary-item">
                    <div class="summary-label">Completed sales value</div>
                    <div class="summary-value">RM {{ number_format($totalSalesValue, 2) }}</div>
                </div>
                <div class="summary-item">
                    <div class="summary-label">Registered users</div>
                    <div class="summary-value">{{ number_format($totalUsers) }}</div>
                </div>
                <div class="summary-item">
                    <div class="summary-label">Transactions</div>
                    <div class="summary-value">{{ number_format($totalTransactions) }}</div>
                </div>
            </div>
            <svg class="chart" viewBox="0 0 650 190" preserveAspectRatio="none" role="img"
                aria-label="Daily completed sales value. Values are calculated from dated transaction records.">
                <defs>
                    <linearGradient id="salesFill" x1="0" x2="0" y1="0" y2="1">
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
                <path d="{{ $chart['salesAreaPath'] }}" fill="url(#salesFill)" />
                <path d="{{ $chart['salesPath'] }}" fill="none" stroke="#5145E5" stroke-width="2.5" />
                <path d="{{ $chart['ordersPath'] }}" fill="none" stroke="#d5a7a2" stroke-width="1.8"
                    stroke-dasharray="5 5" />
            </svg>
            <div class="chart-labels">@foreach($chart['labels'] as $label)<span>{{ $label }}</span>@endforeach</div>
            <div class="footnote">
                Solid line: completed sales value. Dashed line: number of completed transactions.
                Cancelled and unpaid orders are excluded.
            </div>
        </article>
        <article class="panel searchable">
            <div class="panel-heading">
                <div>
                    <h2>Listing Status</h2>
                    <div class="panel-subtitle">Current moderation and availability</div>
                </div><span class="select">{{ $totalProducts }} listings</span>
            </div>
            @php $statuses = [['Approved', $approvedProducts, '#5145E5'], ['Pending review', $pendingProducts, '#efc66b'], ['Sold', $soldProducts, '#9baaa5'], ['Rejected / other', max(0, $totalProducts - $approvedProducts - $pendingProducts - $soldProducts), '#e98c91']]; @endphp
            @foreach($statuses as $stat) @php $percent = $totalProducts ? ($stat[1] / $totalProducts) * 100 : 0; @endphp
                <div class="barrow searchable"><span class="bar-label">{{ $stat[0] }}</span>
                    <div class="bar-track">
                        <div class="bar-fill" style="width:{{ $percent }}%;background:{{ $stat[2] }}"></div>
                    </div><span class="bar-count">{{ $stat[1] }}</span>
            </div>@endforeach
            <div class="footnote">Select Products to review, approve, reject or remove listings.</div>
        </article>
    </section>
    <section class="lower-grid">
        <article class="panel searchable">
            <div class="panel-heading">
                <div>
                    <h2>Latest Product Listings</h2>
                    <div class="panel-subtitle">Recently added marketplace items</div>
                </div><a class="select" href="{{ route('admin.products') }}">View products →</a>
            </div>
            @if($topProducts->count())
                <div class="product-strip">@foreach($topProducts as $product)
                    <div class="product-card searchable">
                        <div class="product-image">@if(!empty($product['image_url'] ?? $product['image'] ?? null))<img
                            src="{{ $product['image_url'] ?? $product['image'] }}" alt="Product image"
                        onerror="this.style.display='none';this.parentElement.textContent='◇'">@else<span>◇</span>@endif
                        </div>
                        <div class="product-name" title="{{ $product['name'] ?? $product['title'] ?? 'Campus item' }}">
                            {{ $product['name'] ?? $product['title'] ?? 'Campus item' }}
                        </div>
                        <div class="product-meta">
                            {{ isset($product['price']) ? 'RM ' . number_format((float) $product['price'], 2) : 'Campus listing' }}
                        </div>
                        <div class="product-status">{{ ucfirst((string) ($product['status'] ?? 'Pending')) }}</div>
                </div>@endforeach
            </div>@else<div class="empty-state">
                <div class="empty-icon">◇</div>No product listings are available yet.
            </div>@endif
        </article>
        <article class="panel searchable">
            <div class="panel-heading">
                <div>
                    <h2>Quick Management</h2>
                    <div class="panel-subtitle">Common administrator tasks</div>
                </div>
            </div>
            <div class="quick-list">
                <a class="quick-link" href="{{ route('admin.products') }}">
                    <span>Manage product listings</span>
                    <small>{{ $pendingProducts }} pending ›</small>
                </a>

                <a class="quick-link" href="{{ route('admin.users') }}">
                    <span>Manage student accounts</span>
                    <small>{{ $totalUsers }} users ›</small>
                </a>

                <a class="quick-link" href="{{ route('admin.transactions') }}">
                    <span>Monitor transactions</span>
                    <small>{{ $totalTransactions }} records ›</small>
                </a>

                <a class="quick-link" href="{{ route('admin.reports') }}">
                    <span>Reports &amp; complaints</span>
                    <small>{{ $totalReports }} pending ›</small>
                </a>

                <a class="quick-link" href="{{ route('admin.analytics.index') }}">
                    <span>Marketplace analytics</span>
                    <small>Sales and marketplace insights ›</small>
                </a>
            </div>
        </article>
    </section>
@endsection