@extends('admin.layout')

@section('title', 'UniThrift Admin | Analytics')

@section('content')
    @php
        $analyticsCompletedCount = $completed->count();
        $analyticsUserCount = $users->count();
        $analyticsProductCount = $products->count();
        $analyticsTransactionCount = $transactions->count();

        $analyticsPendingReports = $reports->filter(function ($report) {
            $status = strtolower(trim((string) ($report['status'] ?? 'pending')));

            return !in_array($status, [
                'resolved',
                'closed',
                'completed',
                'dismissed'
            ], true);
        })->count();

        $analyticsCategoryTotal = (int) $categoryCounts->sum();
        $analyticsCategoryTotalSafe = max(1, $analyticsCategoryTotal);

        $analyticsPalette = [
            '#5145E5',
            '#7168EA',
            '#918AF0',
            '#B0AAF5',
            '#C8C4F8',
            '#8A82E8',
            '#6258D9',
            '#DDD9FC'
        ];

        $analyticsGradientParts = [];
        $analyticsOffset = 0;
        $analyticsIndex = 0;

        foreach ($categoryCounts as $category => $count) {
            $analyticsNextOffset = $analyticsOffset
                + (((int) $count / $analyticsCategoryTotalSafe) * 100);

            $analyticsColour = $analyticsPalette[
                $analyticsIndex % count($analyticsPalette)
            ];

            $analyticsGradientParts[] = $analyticsColour
                . ' ' . $analyticsOffset . '% '
                . $analyticsNextOffset . '%';

            $analyticsOffset = $analyticsNextOffset;
            $analyticsIndex++;
        }

        $analyticsDonutBackground = count($analyticsGradientParts)
            ? 'conic-gradient(' . implode(', ', $analyticsGradientParts) . ')'
            : 'conic-gradient(#EEEDFF 0% 100%)';

        $analyticsMaxUserStatus = max(
            1,
            (int) $userStatuses->max()
        );

        $registrationLabels = $registrationLabels ?? [];
        $registrationData = $registrationData ?? [];
        $registrationPeriod = $registrationPeriod ?? request('registration_period', 'weekly');

        $registrationMax = max(
            1,
            (int) max($registrationData ?: [0])
        );
    @endphp

    <style>
        .ua-page {
            --ua-ink: #242330;
            --ua-muted: #777687;
            --ua-line: #E9E8F4;
            --ua-green: #5145E5;
            --ua-light: #F7F8FC;
            color: var(--ua-ink);
            padding-bottom: 32px;
        }

        .ua-page * {
            box-sizing: border-box;
        }

        .ua-heading {
            display: flex;
            align-items: flex-end;
            justify-content: space-between;
            gap: 20px;
            margin: 12px 0 24px;
        }

        .ua-eyebrow {
            color: var(--ua-green);
            font-size: 11px;
            font-weight: 800;
            letter-spacing: 2px;
            text-transform: uppercase;
            margin-bottom: 8px;
        }

        .ua-heading h1 {
            color: var(--ua-ink);
            font-size: clamp(28px, 3vw, 36px);
            line-height: 1.15;
            letter-spacing: -1.2px;
            margin: 0;
        }

        .ua-heading p {
            color: var(--ua-muted);
            font-size: 13px;
            line-height: 1.7;
            margin: 9px 0 0;
        }

        .ua-period {
            flex-shrink: 0;
            padding: 10px 14px;
            background: #fff;
            border: 1px solid var(--ua-line);
            border-radius: 10px;
            color: var(--ua-green);
            font-size: 12px;
            font-weight: 700;
        }

        .ua-hero {
            position: relative;
            overflow: hidden;
            display: grid;
            grid-template-columns: 1.3fr .7fr;
            gap: 25px;
            align-items: center;
            padding: 30px;
            margin-bottom: 20px;
            border-radius: 18px;
            background: linear-gradient(125deg, #5145E5, #6257E8 68%, #7A70F0);
            color: #fff;
        }

        .ua-hero::after {
            content: "";
            position: absolute;
            width: 230px;
            height: 230px;
            right: 16%;
            top: -150px;
            border: 1px solid rgba(255, 255, 255, .13);
            border-radius: 50%;
            box-shadow: 0 0 0 28px rgba(255, 255, 255, .035),
                0 0 0 58px rgba(255, 255, 255, .025);
            pointer-events: none;
        }

        .ua-hero-label {
            color: #E3E0FF;
            font-size: 11px;
            font-weight: 800;
            letter-spacing: 1.8px;
            text-transform: uppercase;
        }

        .ua-hero h2 {
            color: #fff;
            font-size: clamp(24px, 3vw, 34px);
            line-height: 1.25;
            letter-spacing: -.8px;
            max-width: 490px;
            margin: 12px 0 10px;
        }

        .ua-hero p {
            color: #F0EEFF;
            max-width: 470px;
            font-size: 13px;
            line-height: 1.8;
            margin: 0;
        }

        .ua-hero-total {
            position: relative;
            z-index: 1;
            padding: 22px;
            border: 1px solid rgba(255, 255, 255, .2);
            border-radius: 14px;
            background: rgba(255, 255, 255, .09);
            backdrop-filter: blur(4px);
        }

        .ua-hero-total span {
            display: block;
            color: #F0EEFF;
            font-size: 12px;
            margin-bottom: 10px;
        }

        .ua-hero-total strong {
            display: block;
            color: #fff;
            font-size: clamp(25px, 3vw, 36px);
            letter-spacing: -.8px;
            overflow-wrap: anywhere;
        }

        .ua-hero-total small {
            display: block;
            color: #F0EEFF;
            font-size: 11px;
            line-height: 1.6;
            margin-top: 10px;
        }

        .ua-kpis {
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            gap: 14px;
            margin-bottom: 24px;
        }

        .ua-kpi {
            min-width: 0;
            padding: 19px;
            background: #fff;
            border: 1px solid var(--ua-line);
            border-radius: 13px;
            box-shadow: 0 4px 16px rgba(30, 65, 53, .025);
        }

        .ua-kpi-top {
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 8px;
        }

        .ua-kpi-label {
            color: var(--ua-muted);
            font-size: 11px;
            font-weight: 700;
            line-height: 1.5;
        }

        .ua-kpi-icon {
            display: grid;
            place-items: center;
            width: 34px;
            height: 34px;
            flex-shrink: 0;
            border-radius: 10px;
            background: #EEEDFF;
            color: var(--ua-green);
            font-size: 15px;
            font-weight: 800;
        }

        .ua-kpi-value {
            color: var(--ua-ink);
            font-size: clamp(22px, 2.2vw, 29px);
            font-weight: 800;
            letter-spacing: -.7px;
            margin-top: 19px;
            overflow-wrap: anywhere;
        }

        .ua-kpi-note {
            color: #777687;
            font-size: 10px;
            line-height: 1.5;
            margin-top: 7px;
        }

        .ua-grid-main,
        .ua-grid-secondary {
            display: grid;
            grid-template-columns: minmax(0, 1.4fr) minmax(260px, .9fr);
            gap: 18px;
            margin-bottom: 20px;
        }

        .ua-grid-secondary {
            grid-template-columns: minmax(0, 1.15fr) minmax(280px, .85fr);
        }

        .ua-card {
            min-width: 0;
            padding: 23px;
            background: #fff;
            border: 1px solid var(--ua-line);
            border-radius: 15px;
            box-shadow: 0 5px 18px rgba(30, 65, 53, .025);
        }

        .ua-section-heading {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            gap: 15px;
            margin-bottom: 18px;
        }

        .ua-section-heading h2 {
            color: var(--ua-ink);
            font-size: 16px;
            line-height: 1.4;
            margin: 0;
        }

        .ua-section-heading p {
            color: var(--ua-muted);
            font-size: 11px;
            line-height: 1.6;
            margin: 5px 0 0;
        }

        .ua-tag {
            flex-shrink: 0;
            padding: 6px 9px;
            border-radius: 7px;
            background: #EEEDFF;
            color: var(--ua-green);
            font-size: 10px;
            font-weight: 800;
            text-decoration: none;
        }

        .ua-chart-summary {
            display: grid;
            grid-template-columns: repeat(3, minmax(0, 1fr));
            gap: 12px;
            padding: 15px 0 20px;
            border-bottom: 1px solid #E9E8F4;
        }

        .ua-chart-summary span {
            display: block;
            color: var(--ua-muted);
            font-size: 10px;
            line-height: 1.5;
        }

        .ua-chart-summary strong {
            display: block;
            color: var(--ua-ink);
            font-size: 16px;
            margin-top: 5px;
            overflow-wrap: anywhere;
        }

        .ua-chart-pair {
            display: grid;
            grid-template-columns: repeat(2, minmax(0, 1fr));
            gap: 14px;
            padding-top: 20px;
        }

        .ua-chart-panel {
            min-width: 0;
            padding: 13px;
            border: 1px solid #E9E8F4;
            border-radius: 12px;
            background: #FFFFFF;
        }

        .ua-chart-panel h3 {
            margin: 0;
            color: var(--ua-ink);
            font-size: 12px;
        }

        .ua-chart-panel p {
            margin: 5px 0 12px;
            color: var(--ua-muted);
            font-size: 10px;
            line-height: 1.6;
        }

        .ua-chart {
            width: 100%;
            height: 150px;
            display: block;
            overflow: visible;
        }

        .ua-chart-labels {
            display: flex;
            justify-content: space-between;
            gap: 3px;
            color: #8A899A;
            font-size: 9px;
            margin-top: 8px;
        }

        .ua-donut-layout {
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 22px;
            padding: 12px 0 18px;
        }

        .ua-donut {
            display: grid;
            place-items: center;
            width: 142px;
            height: 142px;
            flex-shrink: 0;
            border-radius: 50%;
            background: var(--ua-donut-bg);
            position: relative;
        }

        .ua-donut::before {
            content: "";
            position: absolute;
            inset: 22px;
            border-radius: 50%;
            background: #fff;
        }

        .ua-donut-center {
            position: relative;
            z-index: 1;
            text-align: center;
        }

        .ua-donut-center strong {
            display: block;
            color: var(--ua-ink);
            font-size: 25px;
            line-height: 1.2;
        }

        .ua-donut-center span {
            color: var(--ua-muted);
            font-size: 10px;
        }

        .ua-category-legend {
            min-width: 0;
            flex: 1;
        }

        .ua-category-item {
            display: flex;
            align-items: center;
            gap: 8px;
            margin: 10px 0;
            color: #555466;
            font-size: 11px;
        }

        .ua-category-dot {
            width: 9px;
            height: 9px;
            flex-shrink: 0;
            border-radius: 3px;
        }

        .ua-category-name {
            flex: 1;
            min-width: 0;
            overflow-wrap: anywhere;
        }

        .ua-category-count {
            color: var(--ua-ink);
            font-weight: 800;
        }

        .ua-empty {
            padding: 28px 12px;
            color: var(--ua-muted);
            font-size: 12px;
            line-height: 1.7;
            text-align: center;
        }

        .ua-bars {
            display: flex;
            flex-direction: column;
            gap: 18px;
        }

        .ua-bar-head {
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 10px;
            margin-bottom: 8px;
            font-size: 11px;
        }

        .ua-bar-head span:first-child {
            color: #555466;
            overflow-wrap: anywhere;
        }

        .ua-bar-head strong {
            color: var(--ua-ink);
            flex-shrink: 0;
        }

        .ua-bar-track {
            height: 8px;
            overflow: hidden;
            border-radius: 20px;
            background: #EEEDFF;
        }

        .ua-bar-fill {
            height: 100%;
            border-radius: inherit;
            background: linear-gradient(90deg, #5145E5, #8B83F0);
            transition: width .25s ease;
        }

        .ua-progress-item {
            display: flex;
            flex-direction: column;
            gap: 7px;
        }

        .ua-progress-percentage {
            color: #5145E5;
            font-size: 10px;
            font-weight: 800;
            text-align: right;
        }

        .ua-progress-percentage span {
            color: #777687;
            font-weight: 400;
        }

        .ua-table-wrap {
            width: 100%;
            overflow-x: auto;
        }

        .ua-table {
            width: 100%;
            border-collapse: collapse;
            font-size: 11px;
            text-align: left;
        }

        .ua-table th {
            padding: 12px 10px;
            color: #777687;
            background: #F3F2FF;
            font-size: 10px;
            font-weight: 800;
            white-space: nowrap;
        }

        .ua-table td {
            padding: 14px 10px;
            color: #566a61;
            border-bottom: 1px solid #E9E8F4;
            vertical-align: middle;
        }

        .ua-table tbody tr:last-child td {
            border-bottom: 0;
        }

        .ua-table strong {
            color: var(--ua-ink);
            font-size: 11px;
        }

        .ua-product-name {
            display: block;
            min-width: 120px;
            max-width: 220px;
            overflow-wrap: anywhere;
        }

        .ua-subtext {
            display: block;
            margin-top: 4px;
            color: #777687;
            font-size: 10px;
        }

        .ua-badge {
            display: inline-block;
            padding: 5px 8px;
            border-radius: 6px;
            background: #EEEDFF;
            color: #5145E5;
            font-size: 10px;
            font-weight: 800;
            white-space: nowrap;
        }

        .ua-report-box {
            display: flex;
            align-items: center;
            gap: 15px;
            padding: 17px;
            margin-bottom: 12px;
            border: 1px solid #E9E8F4;
            border-radius: 12px;
            background: #fffaf0;
        }

        .ua-report-icon {
            display: grid;
            place-items: center;
            width: 43px;
            height: 43px;
            flex-shrink: 0;
            border-radius: 12px;
            background: #f8e9c7;
            color: #93651a;
            font-size: 20px;
        }

        .ua-report-box strong {
            display: block;
            color: #79591e;
            font-size: 23px;
        }

        .ua-report-box span {
            display: block;
            color: #8e7a55;
            font-size: 10px;
            line-height: 1.6;
            margin-top: 3px;
        }

        .ua-report-link {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
            padding: 13px 0;
            border-bottom: 1px solid #E9E8F4;
            color: #50665c;
            font-size: 11px;
            text-decoration: none;
        }

        .ua-report-link:last-child {
            border-bottom: 0;
        }

        .ua-report-link:hover {
            color: var(--ua-green);
        }

        .ua-footer-note {
            padding: 14px 16px;
            border: 1px solid var(--ua-line);
            border-radius: 10px;
            background: #F7F8FC;
            color: #777687;
            font-size: 10px;
            line-height: 1.8;
        }

        .ua-page a:focus-visible {
            outline: 2px solid #5145E5;
            outline-offset: 3px;
        }

        @media (max-width: 1100px) {
            .ua-kpis {
                grid-template-columns: repeat(2, minmax(0, 1fr));
            }

            .ua-grid-main,
            .ua-grid-secondary {
                grid-template-columns: minmax(0, 1fr);
            }
        }

        @media (max-width: 650px) {
            .ua-heading {
                align-items: flex-start;
                flex-direction: column;
            }

            .ua-hero {
                grid-template-columns: 1fr;
                padding: 22px;
            }

            .ua-kpis {
                gap: 10px;
            }

            .ua-kpi {
                padding: 14px;
            }

            .ua-card {
                padding: 16px;
            }

            .ua-chart-pair {
                grid-template-columns: minmax(0, 1fr);
            }

            .ua-donut-layout {
                flex-direction: column;
            }

            .ua-category-legend {
                width: 100%;
            }

            .ua-chart-summary {
                gap: 8px;
            }

            .ua-chart-summary strong {
                font-size: 13px;
            }

            .ua-chart {
                height: 165px;
            }
        }
    </style>

    <div class="ua-page">

        {{-- Page heading --}}
        <section class="ua-heading">
            <div>
                <div class="ua-eyebrow">Performance Centre</div>
                <h1>Marketplace Analytics</h1>
                <p>
                    Monitor sales performance, product categories, student
                    registrations, account statuses and marketplace reports.
                </p>
            </div>

            <div class="ua-period">
                Updated {{ now()->format('d M Y') }}
            </div>
        </section>

        {{-- Sales hero --}}
        <section class="ua-hero">
            <div>
                <div class="ua-hero-label">Marketplace performance</div>
                <h2>Understand what is happening across UniThrift.</h2>
                <p>
                    Review completed sales, discover popular listing categories
                    and identify issues that require administrator attention.
                </p>
            </div>

            <div class="ua-hero-total">
                <span>Total value of completed sales</span>
                <strong>
                    RM {{ number_format((float) $totalSalesValue, 2) }}
                </strong>
                <small>
                    Calculated from transaction records recognised as completed
                    by the application.
                </small>
            </div>
        </section>

        {{-- Main sales KPIs --}}
        <section class="ua-kpis" aria-label="Sales analytics summary">

            <article class="ua-kpi">
                <div class="ua-kpi-top">
                    <div class="ua-kpi-label">Total Sales Value</div>
                    <div class="ua-kpi-icon">RM</div>
                </div>
                <div class="ua-kpi-value">
                    {{ number_format((float) $totalSalesValue, 2) }}
                </div>
                <div class="ua-kpi-note">Total completed sales value</div>
            </article>

            <article class="ua-kpi">
                <div class="ua-kpi-top">
                    <div class="ua-kpi-label">Successful Sales</div>
                    <div class="ua-kpi-icon">✓</div>
                </div>
                <div class="ua-kpi-value">
                    {{ number_format($analyticsCompletedCount) }}
                </div>
                <div class="ua-kpi-note">
                    Records recognised as completed or paid
                </div>
            </article>

            <article class="ua-kpi">
                <div class="ua-kpi-top">
                    <div class="ua-kpi-label">Average Sale</div>
                    <div class="ua-kpi-icon">↗</div>
                </div>
                <div class="ua-kpi-value">
                    RM {{ number_format((float) $averageSale, 2) }}
                </div>
                <div class="ua-kpi-note">
                    Average value per completed sale
                </div>
            </article>

            <article class="ua-kpi">
                <div class="ua-kpi-top">
                    <div class="ua-kpi-label">Pending Reports</div>
                    <div class="ua-kpi-icon">!</div>
                </div>
                <div class="ua-kpi-value">
                    {{ number_format($analyticsPendingReports) }}
                </div>
                <div class="ua-kpi-note">
                    Reports not yet resolved or closed
                </div>
            </article>

        </section>

        {{-- Sales charts and product categories --}}
        <section class="ua-grid-main">

            <article class="ua-card">
                <div class="ua-section-heading">
                    <div>
                        <h2>Sales & Transaction Analytics</h2>
                        <p>
                            Seven-day trends for completed sales value and
                            transaction activity.
                        </p>
                    </div>
                    <span class="ua-tag">Last 7 days</span>
                </div>

                <div class="ua-chart-summary">
                    <div>
                        <span>Registered students</span>
                        <strong>{{ number_format($analyticsUserCount) }}</strong>
                    </div>
                    <div>
                        <span>All transactions</span>
                        <strong>{{ number_format($analyticsTransactionCount) }}</strong>
                    </div>
                    <div>
                        <span>All products</span>
                        <strong>{{ number_format($analyticsProductCount) }}</strong>
                    </div>
                </div>

                <div class="ua-chart-pair">

                    {{-- Completed sales value chart --}}
                    <div class="ua-chart-panel">
                        <h3>Completed Sales Value</h3>
                        <p>Daily completed sales in RM.</p>

                        <svg class="ua-chart" viewBox="0 0 650 190" preserveAspectRatio="none" role="img"
                            aria-label="Daily completed sales value chart">

                            <defs>
                                <linearGradient id="uaSalesFill" x1="0" x2="0" y1="0" y2="1">
                                    <stop offset="0%" stop-color="#766CF0" stop-opacity=".28" />
                                    <stop offset="100%" stop-color="#766CF0" stop-opacity=".015" />
                                </linearGradient>
                            </defs>

                            <g stroke="#E9E8F4" stroke-dasharray="3 5">
                                <line x1="35" y1="25" x2="640" y2="25" />
                                <line x1="35" y1="65" x2="640" y2="65" />
                                <line x1="35" y1="105" x2="640" y2="105" />
                                <line x1="35" y1="145" x2="640" y2="145" />
                                <line x1="35" y1="175" x2="640" y2="175" />
                            </g>

                            <path d="{{ $chart['salesAreaPath'] }}" fill="url(#uaSalesFill)" />

                            <path d="{{ $chart['salesPath'] }}" fill="none" stroke="#5145E5" stroke-width="3"
                                stroke-linecap="round" stroke-linejoin="round" />
                        </svg>

                        <div class="ua-chart-labels">
                            @foreach($chart['labels'] as $label)
                                <span>{{ $label }}</span>
                            @endforeach
                        </div>
                    </div>

                    {{-- Transaction activity chart --}}
                    <div class="ua-chart-panel">
                        <h3>Transaction Activity</h3>
                        <p>Number of transaction records per day.</p>

                        <svg class="ua-chart" viewBox="0 0 650 190" preserveAspectRatio="none" role="img"
                            aria-label="Daily transaction activity chart">

                            <g stroke="#E9E8F4" stroke-dasharray="3 5">
                                <line x1="35" y1="25" x2="640" y2="25" />
                                <line x1="35" y1="65" x2="640" y2="65" />
                                <line x1="35" y1="105" x2="640" y2="105" />
                                <line x1="35" y1="145" x2="640" y2="145" />
                                <line x1="35" y1="175" x2="640" y2="175" />
                            </g>

                            <path d="{{ $chart['ordersPath'] }}" fill="none" stroke="#A69FF5" stroke-width="3"
                                stroke-linecap="round" stroke-linejoin="round" />
                        </svg>

                        <div class="ua-chart-labels">
                            @foreach($chart['labels'] as $label)
                                <span>{{ $label }}</span>
                            @endforeach
                        </div>
                    </div>

                </div>
            </article>

            {{-- Category donut chart --}}
            <article class="ua-card">
                <div class="ua-section-heading">
                    <div>
                        <h2>Product Categories</h2>
                        <p>Distribution of marketplace listings by category.</p>
                    </div>
                    <span class="ua-tag">Listings</span>
                </div>

                @if($categoryCounts->isEmpty())
                    <div class="ua-empty">
                        No product categories are available to analyse yet.
                    </div>
                @else
                    <div class="ua-donut-layout">
                        <div class="ua-donut" style="--ua-donut-bg: {{ $analyticsDonutBackground }}">
                            <div class="ua-donut-center">
                                <strong>{{ $analyticsCategoryTotal }}</strong>
                                <span>Listings</span>
                            </div>
                        </div>

                        <div class="ua-category-legend">
                            @php $analyticsIndex = 0; @endphp

                            @foreach($categoryCounts as $category => $count)
                                <div class="ua-category-item">
                                    <span class="ua-category-dot"
                                        style="background: {{ $analyticsPalette[$analyticsIndex % count($analyticsPalette)] }}"></span>

                                    <span class="ua-category-name">
                                        {{ $category }}
                                    </span>

                                    <span class="ua-category-count">
                                        {{ $count }}
                                    </span>
                                </div>

                                @php $analyticsIndex++; @endphp
                            @endforeach
                        </div>
                    </div>
                @endif
            </article>

        </section>

        {{-- Top-selling products and user account status --}}
        <section class="ua-grid-secondary">

            <article class="ua-card">
                <div class="ua-section-heading">
                    <div>
                        <h2>Top-Selling Products</h2>
                        <p>
                            Products ranked using matched completed transaction
                            records.
                        </p>
                    </div>

                    <a class="ua-tag" href="{{ route('admin.products') }}">
                        Manage products →
                    </a>
                </div>

                <div class="ua-table-wrap">
                    <table class="ua-table">
                        <thead>
                            <tr>
                                <th>Product</th>
                                <th>Category</th>
                                <th>Price</th>
                                <th>Sales</th>
                            </tr>
                        </thead>

                        <tbody>
                            @forelse($topProducts as $product)
                                <tr>
                                    <td>
                                        <strong class="ua-product-name">
                                            {{ $product['name'] ?? $product['title'] ?? 'Unnamed item' }}
                                        </strong>

                                        <span class="ua-subtext">
                                            ID: {{ $product['_key'] ?? '-' }}
                                        </span>
                                    </td>

                                    <td>
                                        {{ $product['category'] ?? 'Other' }}
                                    </td>

                                    <td>
                                        RM {{ number_format((float) ($product['price'] ?? 0), 2) }}
                                    </td>

                                    <td>
                                        <span class="ua-badge">
                                            {{ $product['_sales_count'] ?? 0 }}
                                        </span>
                                    </td>
                                </tr>
                            @empty
                                <tr>
                                    <td colspan="4">
                                        <div class="ua-empty">
                                            No product records are available yet.
                                        </div>
                                    </td>
                                </tr>
                            @endforelse
                        </tbody>
                    </table>
                </div>
            </article>

            <article class="ua-card">
                <div class="ua-section-heading">
                    <div>
                        <h2>Student Account Status</h2>
                        <p>Current account distribution in the marketplace.</p>
                    </div>
                    <span class="ua-tag">Users</span>
                </div>

                @if($userStatuses->isEmpty())
                    <div class="ua-empty">
                        No user account records are available.
                    </div>
                @else
                    <div class="ua-bars">
                        @foreach($userStatuses as $label => $count)
                            <div>
                                <div class="ua-bar-head">
                                    <span>{{ $label }}</span>
                                    <strong>{{ number_format($count) }}</strong>
                                </div>

                                <div class="ua-bar-track">
                                    <div class="ua-bar-fill"
                                        style="width: {{ min(100, ((int) $count / $analyticsMaxUserStatus) * 100) }}%">
                                    </div>
                                </div>
                            </div>
                        @endforeach
                    </div>
                @endif

                <div style="margin-top:20px">
                    <a class="ua-report-link" href="{{ route('admin.users') }}">
                        <span>Open student account management</span>
                        <strong>→</strong>
                    </a>
                </div>
            </article>

        </section>

        {{-- Reports and marketplace overview --}}
        <section class="ua-grid-secondary">

            <article class="ua-card">
                <div class="ua-section-heading">
                    <div>
                        <h2>Reports & Complaints</h2>
                        <p>
                            Overview of issues requiring administrator attention.
                        </p>
                    </div>
                    <span class="ua-tag">Trust & Safety</span>
                </div>

                <div class="ua-report-box">
                    <div class="ua-report-icon">!</div>
                    <div>
                        <strong>{{ number_format($analyticsPendingReports) }}</strong>
                        <span>Reports still requiring review</span>
                    </div>
                </div>

                <a class="ua-report-link" href="{{ route('admin.reports') }}">
                    <span>Review submitted reports and complaints</span>
                    <strong>→</strong>
                </a>

                <a class="ua-report-link" href="{{ route('admin.transactions') }}">
                    <span>Review transaction records</span>
                    <strong>→</strong>
                </a>
            </article>

            <article class="ua-card">
                <div class="ua-section-heading">
                    <div>
                        <h2>Marketplace Activity Progress</h2>
                        <p>
                            Compare the number of students, product listings
                            and transaction records in UniThrift.
                        </p>
                    </div>
                    <span class="ua-tag">Activity</span>
                </div>

                <div class="ua-bars">
                    @foreach($marketplaceActivityRows as $row)
                        <div class="ua-progress-item">
                            <div class="ua-bar-head">
                                <span>{{ $row['label'] }}</span>
                                <strong>{{ number_format($row['count']) }}</strong>
                            </div>

                            <div class="ua-bar-track" role="progressbar" aria-label="{{ $row['label'] }}"
                                aria-valuenow="{{ $row['percentage'] }}" aria-valuemin="0" aria-valuemax="100">
                                <div class="ua-bar-fill"
                                    style="width: {{ $row['percentage'] }}%; background: {{ $row['colour'] }};">
                                </div>
                            </div>

                            <div class="ua-progress-percentage">
                                {{ number_format($row['percentage'], 1) }}%
                                <span>of highest activity</span>
                            </div>
                        </div>
                    @endforeach
                </div>

                <br/>

                <div class="ua-overview-note">
                    Bar length compares each category with the highest recorded
                    count. The highest value is 100%. These percentages are
                    comparisons, not completion targets.
                </div>

                <div style="margin-top:20px">
                    <a class="ua-report-link" href="{{ route('admin.transactions') }}">
                        <span>View all transaction records</span>
                        <strong>→</strong>
                    </a>
                </div>
            </article>

        </section>

        {{-- Registration trends --}}
        <section class="ua-card" style="margin-bottom:20px;">
            <div class="ua-section-heading" style="align-items:flex-start;">
                <div>
                    <h2>Student Registration Trends</h2>
                    <p>
                        @if($registrationPeriod === 'weekly')
                            New student accounts recorded over the last 7 days.
                        @elseif($registrationPeriod === 'monthly')
                            New student accounts recorded over the last 12 months.
                        @else
                            New student accounts recorded over the last 5 years.
                        @endif
                    </p>
                </div>

                <form method="GET" action="{{route('admin.analytics.index') }}"
                    style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;">
                    <label for="registration_period" style="font-size:11px;color:#777687;font-weight:700;">
                        Period
                    </label>
                    <select id="registration_period" name="registration_period"
                        onchange="this.form.submit()"
                        style="border:1px solid #E9E8F4;border-radius:8px;padding:9px 12px;background:#fff;color:#242330;font-size:11px;font-weight:700;">
                        <option value="weekly" {{ $registrationPeriod === 'weekly' ? 'selected' : '' }}>Weekly</option>
                        <option value="monthly" {{ $registrationPeriod === 'monthly' ? 'selected' : '' }}>Monthly</option>
                        <option value="yearly" {{ $registrationPeriod === 'yearly' ? 'selected' : '' }}>Yearly</option>
                    </select>
                </form>
            </div>

            @if(count($registrationLabels) === 0)
                <div class="ua-empty">
                    Registration trend data is not available.
                    Check that the controller provides registrationLabels
                    and registrationData.
                </div>
            @else
                <div class="ua-bars">
                    @foreach($registrationLabels as $index => $label)
                        @php
                            $registrationCount = (int) (
                                $registrationData[$index] ?? 0
                            );

                            $registrationWidth = (
                                $registrationCount / $registrationMax
                            ) * 100;
                        @endphp

                        <div>
                            <div class="ua-bar-head">
                                <span>{{ $label }}</span>
                                <strong>
                                    {{ number_format($registrationCount) }}
                                    {{ $registrationCount === 1 ? 'student' : 'students' }}
                                </strong>
                            </div>

                            <div class="ua-bar-track">
                                <div class="ua-bar-fill" style="width: {{ $registrationWidth }}%">
                                </div>
                            </div>
                        </div>
                    @endforeach
                </div>
            @endif

            <div style="margin-top:20px">
                <a class="ua-report-link" href="{{ route('admin.users') }}">
                    <span>Manage student accounts</span>
                    <strong>→</strong>
                </a>
            </div>
        </section>

        {{-- Data note --}}
        <div class="ua-footer-note">
            <strong>Data note:</strong>
            Sales values are calculated from transaction records recognised
            as completed by the application. The charts display relative
            seven-day trends. Product sales counts depend on matching product
            identifiers between product and transaction records. Registration
            trends depend on valid student registration dates. Categories,
            account statuses and reports reflect the records stored in Firebase.
        </div>

    </div>
@endsection