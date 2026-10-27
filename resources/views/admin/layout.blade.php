<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'UniThrift Admin')</title>
    <style>
        :root {
            --mint: #72dfc8;
            --mint-dark: #38c8ae;
            --mint-soft: #e0f8f2;
            --ink: #252c2b;
            --muted: #8a9693;
            --page: #edf2f1;
            --line: #dce4e1;
            --white: #fff;
            --green: #3cbf78;
            --red: #e98c91;
            --amber: #efc66b;
            --blue: #7ba8bf
        }

        * {
            box-sizing: border-box
        }

        html {
            min-height: 100%;
            background: #8be0cd
        }

        body {
            margin: 0;
            padding: 26px 0 0;
            background: #8be0cd;
            color: var(--ink);
            font-family: Inter, Arial, Helvetica, sans-serif;
            font-size: 14px
        }

        body:before {
            content: "";
            position: fixed;
            inset: 0;
            z-index: -1;
            background: linear-gradient(135deg, rgba(255, 255, 255, .12) 0 16%, transparent 16% 33%, rgba(36, 178, 157, .10) 33% 50%, transparent 50% 67%, rgba(255, 255, 255, .08) 67%);
            pointer-events: none
        }

        a {
            color: inherit;
            text-decoration: none
        }

        button,
        input,
        select,
        textarea {
            font: inherit
        }

        .shell {
            width: calc(100% - 64px);
            max-width: 1700px;
            min-height: calc(100vh - 26px);
            margin: 0 auto;
            background: var(--page);
            border-radius: 12px 0 0 0;
            overflow: hidden;
            display: flex;
            box-shadow: 0 10px 35px #248b7c22
        }

        .sidebar {
            width: 268px;
            flex: 0 0 268px;
            background: #eef2f1;
            border-right: 1px solid #d3dcda;
            display: flex;
            flex-direction: column;
            min-height: calc(100vh - 26px)
        }

        .brand {
            height: 112px;
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 0 30px;
            border-bottom: 1px solid #d5ddda
        }

        .brand-mark {
            width: 42px;
            height: 42px;
            border-radius: 50% 50% 50% 12px;
            background: var(--mint);
            color: #173c35;
            display: grid;
            place-items: center;
            font-weight: 900;
            font-size: 16px;
            flex-shrink: 0
        }

        .brand-name {
            font-size: 18px;
            font-weight: 800;
            line-height: 1.05
        }

        .brand-sub {
            font-size: 12px;
            color: #71807c;
            margin-top: 4px
        }

        .nav {
            padding: 25px 20px;
            display: grid;
            gap: 7px
        }

        .nav a {
            display: flex;
            align-items: center;
            gap: 13px;
            padding: 12px 13px;
            border-radius: 5px;
            color: #3d4845;
            font-size: 14px;
            min-height: 43px
        }

        .nav a:hover {
            background: #e1f8f2
        }

        .nav a.active {
            background: var(--mint);
            color: #142c28;
            font-weight: 700;
            box-shadow: 0 3px 6px #3bbba833
        }

        .nav-icon {
            width: 21px;
            text-align: center;
            font-size: 18px;
            font-weight: 400;
            flex-shrink: 0
        }

        .nav-arrow {
            margin-left: auto;
            font-size: 23px;
            line-height: 10px
        }

        .sidebar-bottom {
            margin-top: auto;
            padding: 20px 24px 28px;
            border-top: 1px solid #d8e0dd
        }

        .admin-profile {
            display: flex;
            align-items: center;
            gap: 11px
        }

        .avatar {
            width: 37px;
            height: 37px;
            border-radius: 50%;
            background: #203b35;
            color: #75e0c8;
            display: grid;
            place-items: center;
            font-weight: 800;
            flex-shrink: 0
        }

        .admin-name {
            font-weight: 700;
            font-size: 13px
        }

        .admin-role {
            font-size: 11px;
            color: var(--muted);
            margin-top: 4px
        }

        .main {
            flex: 1;
            min-width: 0;
            padding: 0 34px 38px;
            background: #edf2f1
        }

        .topbar {
            height: 112px;
            display: flex;
            align-items: center;
            gap: 24px;
            border-bottom: 1px solid #dfe6e3;
            margin-bottom: 30px
        }

        .mobile-menu {
            display: none;
            border: 0;
            background: transparent;
            font-size: 24px;
            cursor: pointer;
            color: var(--ink)
        }

        .search {
            position: relative;
            flex: 1;
            max-width: 585px
        }

        .search input {
            width: 100%;
            height: 40px;
            border: 0;
            border-radius: 3px;
            background: #fff;
            padding: 0 44px 0 18px;
            outline: 0;
            color: #33403c;
            font-size: 14px
        }

        .search-icon {
            position: absolute;
            right: 15px;
            top: 9px;
            color: #7f8b87;
            font-size: 19px;
            pointer-events: none
        }

        .top-actions {
            display: flex;
            align-items: center;
            gap: 11px;
            margin-left: auto
        }

        .top-action {
            height: 40px;
            min-width: 40px;
            padding: 0 12px;
            border: 0;
            border-radius: 4px;
            background: #fff;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 9px;
            color: #3b4643
        }

        .top-brand {
            text-align: right;
            white-space: nowrap
        }

        .top-brand strong {
            display: block;
            font-size: 13px
        }

        .top-brand span {
            display: block;
            color: var(--muted);
            font-size: 12px;
            margin-top: 4px
        }

        .page-heading {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 20px;
            margin-bottom: 24px
        }

        .page-heading h1 {
            font-size: 23px;
            margin: 0;
            font-weight: 750;
            letter-spacing: -.5px
        }

        .page-heading p {
            margin: 7px 0 0;
            color: #84908d;
            font-size: 13px;
            line-height: 1.5
        }

        .date-pill {
            background: #fff;
            border: 1px solid #e2e8e5;
            border-radius: 4px;
            padding: 11px 14px;
            color: #46534f;
            white-space: nowrap;
            font-size: 12px
        }

        .metrics {
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            gap: 18px;
            margin-bottom: 23px
        }

        .metric {
            background: #fff;
            min-height: 128px;
            padding: 20px 20px 17px;
            border-radius: 3px;
            box-shadow: 0 2px 1px #1e39330c;
            position: relative;
            min-width: 0
        }

        .metric-top {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px
        }

        .metric-label {
            font-size: 13px;
            color: #515b58
        }

        .metric-period {
            font-size: 11px;
            color: #a1aaa7;
            margin-top: 5px
        }

        .metric-icon {
            width: 37px;
            height: 37px;
            border-radius: 50%;
            display: grid;
            place-items: center;
            font-size: 18px;
            background: #e3f8f1;
            color: #38ad91;
            flex-shrink: 0
        }

        .metric:nth-child(2) .metric-icon {
            background: #e6f1f7;
            color: #5b8da3
        }

        .metric:nth-child(3) .metric-icon {
            background: #e9f5e5;
            color: #719a5c
        }

        .metric:nth-child(4) .metric-icon {
            background: #f8eee2;
            color: #bd9b69
        }

        .metric-bottom {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 8px;
            margin-top: 16px
        }

        .metric-value {
            font-size: 27px;
            font-weight: 800;
            letter-spacing: -.5px;
            overflow-wrap: anywhere
        }

        .trend {
            font-size: 11px;
            color: var(--green);
            white-space: nowrap
        }

        .trend.down {
            color: var(--red)
        }

        .analytics-grid {
            display: grid;
            grid-template-columns: minmax(0, 1.55fr) minmax(290px, 1fr);
            gap: 22px;
            margin-bottom: 23px
        }

        .panel {
            background: #fff;
            border-radius: 4px;
            padding: 22px;
            min-width: 0;
            box-shadow: 0 2px 1px #1e39330a
        }

        .panel-heading {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 14px;
            margin-bottom: 20px
        }

        .panel h2 {
            font-size: 19px;
            margin: 0;
            font-weight: 750;
            letter-spacing: -.35px
        }

        .panel-subtitle {
            font-size: 12px;
            color: #98a29f;
            margin-top: 5px;
            line-height: 1.45
        }

        .select {
            border: 1px solid #d9e1de;
            border-radius: 3px;
            background: #fff;
            padding: 8px 10px;
            color: #58635f;
            font-size: 12px
        }

        .summary-row {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            margin-bottom: 18px
        }

        .summary-item {
            padding: 5px 13px;
            border-right: 1px solid #e6ebe9;
            min-width: 0
        }

        .summary-item:first-child {
            padding-left: 0
        }

        .summary-item:last-child {
            border-right: 0
        }

        .summary-label {
            font-size: 11px;
            color: #9ba5a2;
            margin-bottom: 5px
        }

        .summary-value {
            font-size: 17px;
            font-weight: 800;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis
        }

        .summary-change {
            font-size: 10px;
            color: #40b975;
            margin-left: 4px
        }

        .chart {
            width: 100%;
            height: 180px;
            display: block
        }

        .chart-labels {
            display: flex;
            justify-content: space-between;
            gap: 4px;
            color: #a5aeab;
            font-size: 10px;
            padding: 0 5px;
            margin-top: 1px
        }

        .target-content {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 15px;
            min-height: 205px
        }

        .target-legend {
            display: grid;
            gap: 20px
        }

        .legend-label {
            font-size: 12px;
            color: #9ba5a2;
            display: flex;
            align-items: center;
            gap: 8px
        }

        .dot {
            width: 11px;
            height: 11px;
            border-radius: 9px;
            display: inline-block;
            flex-shrink: 0
        }

        .legend-value {
            font-size: 19px;
            font-weight: 800;
            margin: 6px 0 0 19px
        }

        .target-svg {
            width: min(48%, 210px);
            height: auto;
            flex-shrink: 0
        }

        .lower-grid {
            display: grid;
            grid-template-columns: minmax(0, 1.8fr) minmax(260px, .8fr);
            gap: 22px
        }

        .product-strip {
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            gap: 12px
        }

        .product-card {
            background: #f4f6f5;
            padding: 10px;
            border-radius: 3px;
            min-width: 0
        }

        .product-image {
            height: 112px;
            background: #e6eae8;
            display: grid;
            place-items: center;
            margin-bottom: 10px;
            overflow: hidden;
            color: #83908b;
            font-size: 32px
        }

        .product-image img {
            width: 100%;
            height: 100%;
            object-fit: cover
        }

        .product-name {
            font-size: 13px;
            font-weight: 750;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap
        }

        .product-meta {
            font-size: 11px;
            color: #929d99;
            margin-top: 6px
        }

        .product-status {
            font-size: 10px;
            color: #388e76;
            margin-top: 6px
        }

        .quick-list {
            display: grid;
            gap: 0
        }

        .quick-link {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 12px;
            padding: 16px 0;
            border-bottom: 1px solid #e8eeeb
        }

        .quick-link:last-child {
            border-bottom: 0
        }

        .quick-link span:first-child {
            font-size: 13px
        }

        .quick-link small {
            color: #9ba5a2;
            font-size: 11px
        }

        .quick-link:hover {
            color: #208d78
        }

        .progress {
            height: 8px;
            background: #e0e6e3;
            border-radius: 2px;
            overflow: hidden;
            margin-top: 8px
        }

        .progress span {
            display: block;
            height: 100%;
            background: #91aaa3
        }

        .progress.mint span {
            background: var(--mint)
        }

        .table-wrap {
            overflow-x: auto;
            background: #fff;
            border: 1px solid #e3eae7;
            border-radius: 4px;
            box-shadow: 0 2px 1px #1e39330a
        }

        .data-table {
            width: 100%;
            border-collapse: collapse;
            min-width: 680px
        }

        .data-table th {
            background: #eaf1ee;
            color: #55615d;
            text-align: left;
            font-size: 11px;
            text-transform: uppercase;
            letter-spacing: .5px;
            padding: 14px 15px;
            font-weight: 750;
            white-space: nowrap
        }

        .data-table td {
            padding: 15px;
            border-top: 1px solid #edf0ef;
            color: #45504c;
            vertical-align: middle;
            font-size: 13px
        }

        .data-table tbody tr:hover {
            background: #f8fbfa
        }

        .data-table .secondary {
            display: block;
            color: #98a29f;
            font-size: 11px;
            margin-top: 4px
        }

        .badge {
            display: inline-flex;
            align-items: center;
            padding: 5px 9px;
            border-radius: 20px;
            font-size: 11px;
            font-weight: 700;
            white-space: nowrap
        }

        .badge-green {
            background: #e2f7eb;
            color: #2c8957
        }

        .badge-mint {
            background: #e0f8f2;
            color: #238c78
        }

        .badge-yellow {
            background: #fff4d2;
            color: #8c6a1b
        }

        .badge-red {
            background: #fde8e7;
            color: #b94e4c
        }

        .badge-gray {
            background: #eef1f0;
            color: #68736f
        }

        .actions {
            display: flex;
            flex-wrap: wrap;
            gap: 6px;
            align-items: center
        }

        .btn {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            border: 0;
            border-radius: 3px;
            padding: 9px 12px;
            font-size: 12px;
            font-weight: 700;
            cursor: pointer;
            white-space: nowrap
        }

        .btn-primary {
            background: var(--mint);
            color: #173c35
        }

        .btn-primary:hover {
            background: #5ad6bd
        }

        .btn-secondary {
            background: #edf2f0;
            color: #4f5b56;
            border: 1px solid #dce4e1
        }

        .btn-danger {
            background: #fde8e7;
            color: #b94e4c
        }

        .btn-warning {
            background: #fff3d4;
            color: #8b6817
        }

        .btn-success {
            background: #e2f7eb;
            color: #2c8957
        }

        .btn-link {
            background: transparent;
            color: #368d7a;
            padding: 7px 5px
        }

        .form-card {
            background: #fff;
            border: 1px solid #e3eae7;
            border-radius: 4px;
            padding: 22px;
            margin-bottom: 20px;
            box-shadow: 0 2px 1px #1e39330a
        }

        .form-card h2 {
            margin: 0 0 16px;
            font-size: 18px
        }

        .form-grid {
            display: grid;
            grid-template-columns: repeat(2, minmax(0, 1fr));
            gap: 13px
        }

        .field {
            display: grid;
            gap: 7px
        }

        .field.full {
            grid-column: 1/-1
        }

        .field label {
            font-size: 12px;
            color: #68736f;
            font-weight: 700
        }

        .field input,
        .field select,
        .field textarea,
        .toolbar input,
        .toolbar select {
            width: 100%;
            border: 1px solid #dce4e1;
            background: #fff;
            border-radius: 3px;
            padding: 11px 12px;
            color: #33403c;
            outline: none
        }

        .field input:focus,
        .field select:focus,
        .field textarea:focus,
        .toolbar input:focus,
        .toolbar select:focus {
            border-color: #72dfc8;
            box-shadow: 0 0 0 3px #72dfc822
        }

        .field textarea {
            min-height: 85px;
            resize: vertical
        }

        .toolbar {
            display: flex;
            gap: 10px;
            align-items: center;
            flex-wrap: wrap;
            margin-bottom: 16px
        }

        .toolbar input {
            max-width: 280px
        }

        .toolbar select {
            max-width: 200px
        }

        .toolbar .spacer {
            flex: 1
        }

        .notice {
            border: 1px solid #f1dfab;
            background: #fff8e4;
            color: #7b651f;
            padding: 13px 15px;
            border-radius: 4px;
            margin-bottom: 18px;
            font-size: 12px;
            line-height: 1.55
        }

        .alert-success {
            border: 1px solid #c7ecd4;
            background: #e8f8ee;
            color: #2d8052;
            padding: 13px 15px;
            border-radius: 4px;
            margin-bottom: 18px;
            font-size: 13px
        }

        .alert-error {
            border: 1px solid #f2cfcd;
            background: #fff0ef;
            color: #a54643;
            padding: 13px 15px;
            border-radius: 4px;
            margin-bottom: 18px;
            font-size: 13px
        }

        .empty-state {
            background: #fff;
            border: 1px dashed #d4dfda;
            color: #899490;
            font-size: 13px;
            padding: 38px 20px;
            text-align: center;
            border-radius: 4px
        }

        .empty-icon {
            font-size: 30px;
            margin-bottom: 9px
        }

        .section-spacer {
            margin-bottom: 22px
        }

        .status-grid {
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            gap: 14px;
            margin-bottom: 22px
        }

        .status-tile {
            background: #fff;
            padding: 17px;
            border: 1px solid #e4eae7;
            border-radius: 4px
        }

        .status-tile .label {
            font-size: 12px;
            color: #86918d
        }

        .status-tile .value {
            font-size: 24px;
            font-weight: 800;
            margin-top: 8px
        }

        .barrow {
            display: grid;
            grid-template-columns: 135px 1fr 28px;
            align-items: center;
            gap: 12px;
            margin: 18px 0
        }

        .bar-label {
            color: #68736f;
            font-size: 12px
        }

        .bar-track {
            height: 8px;
            background: #edf1ef;
            border-radius: 20px;
            overflow: hidden
        }

        .bar-fill {
            height: 100%;
            border-radius: 20px;
            background: var(--mint)
        }

        .bar-count {
            text-align: right;
            font-weight: 750;
            font-size: 12px
        }

        .filters {
            display: flex;
            gap: 7px;
            flex-wrap: wrap;
            margin-bottom: 17px
        }

        .filter-chip {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            border: 1px solid #dce4e1;
            background: #fff;
            padding: 8px 12px;
            font-size: 12px;
            border-radius: 3px;
            color: #65716c
        }

        .filter-chip.active,
        .filter-chip:hover {
            background: #dff8f1;
            border-color: #a7e9dc;
            color: #235c51
        }

        .search-hidden {
            display: none !important
        }

        .footnote {
            font-size: 11px;
            color: #98a29f;
            line-height: 1.5;
            margin-top: 13px
        }

        @media(max-width:1250px) {
            .shell {
                width: calc(100% - 28px)
            }

            .sidebar {
                width: 235px;
                flex-basis: 235px
            }

            .main {
                padding: 0 23px 30px
            }

            .metrics {
                gap: 13px
            }

            .metric {
                padding: 18px
            }

            .analytics-grid,
            .lower-grid {
                gap: 16px
            }

            .target-content {
                gap: 8px
            }

            .target-svg {
                width: 43%
            }
        }

        @media(max-width:950px) {

            .metrics,
            .status-grid {
                grid-template-columns: repeat(2, minmax(0, 1fr))
            }

            .analytics-grid,
            .lower-grid {
                grid-template-columns: 1fr
            }

            .target-content {
                justify-content: space-around
            }

            .target-svg {
                width: 190px
            }

            .product-strip {
                grid-template-columns: repeat(4, minmax(0, 1fr))
            }
        }

        @media(max-width:650px) {
            body {
                padding: 0
            }

            .shell {
                width: 100%;
                min-height: 100vh;
                border-radius: 0
            }

            .sidebar {
                position: fixed;
                z-index: 10;
                inset: 0 auto 0 0;
                width: 260px;
                min-height: 100vh;
                transform: translateX(-105%);
                transition: transform .2s;
                box-shadow: 8px 0 28px #123b3022
            }

            .sidebar.open {
                transform: translateX(0)
            }

            .main {
                padding: 0 15px 25px
            }

            .topbar {
                height: 76px;
                gap: 12px;
                margin-bottom: 23px
            }

            .mobile-menu {
                display: block
            }

            .search {
                max-width: none
            }

            .top-actions .date-action,
            .top-brand {
                display: none
            }

            .page-heading {
                align-items: flex-start
            }

            .page-heading h1 {
                font-size: 22px
            }

            .date-pill {
                font-size: 11px;
                padding: 10px
            }

            .metrics {
                gap: 11px
            }

            .metric {
                min-height: 112px;
                padding: 14px
            }

            .metric-label {
                font-size: 12px
            }

            .metric-value {
                font-size: 24px
            }

            .metric-icon {
                width: 32px;
                height: 32px
            }

            .metric-period {
                font-size: 10px
            }

            .panel,
            .form-card {
                padding: 16px
            }

            .panel h2 {
                font-size: 18px
            }

            .summary-item {
                padding: 5px 9px
            }

            .summary-value {
                font-size: 14px
            }

            .summary-label {
                font-size: 10px
            }

            .chart {
                height: 145px
            }

            .target-content {
                min-height: 180px
            }

            .target-svg {
                width: 42%
            }

            .product-strip {
                grid-template-columns: repeat(2, minmax(0, 1fr))
            }

            .product-image {
                height: 115px
            }

            .form-grid {
                grid-template-columns: 1fr
            }

            .field.full {
                grid-column: auto
            }

            .barrow {
                grid-template-columns: 100px 1fr 20px;
                gap: 8px
            }

            .bar-label {
                font-size: 11px
            }
        }
    </style>
</head>

<body>
    <div class="shell">
        <aside class="sidebar" id="sidebar">
            <a class="brand" href="{{ route('admin.dashboard') }}">
                <div class="brand-mark">UT</div>
                <div>
                    <div class="brand-name">UniThrift</div>
                    <div class="brand-sub">Campus Marketplace</div>
                </div>
            </a>

            <nav class="nav" aria-label="Main navigation">
                <a class="{{ ($activePage ?? '') === 'dashboard' ? 'active' : '' }}"
                    href="{{ route('admin.dashboard') }}">
                    <span class="nav-icon">⌂</span>
                    Dashboard
                    @if(($activePage ?? '') === 'dashboard')
                        <span class="nav-arrow">›</span>
                    @endif
                </a>

                <a class="{{ ($activePage ?? '') === 'analytics' ? 'active' : '' }}"
                    href="{{ route('admin.analytics.index') }}">
                    <span class="nav-icon">▥</span>
                    Analytics
                    @if(($activePage ?? '') === 'analytics')
                        <span class="nav-arrow">›</span>
                    @endif
                </a>

                <a class="{{ ($activePage ?? '') === 'products' ? 'active' : '' }}"
                    href="{{ route('admin.products') }}">
                    <span class="nav-icon">◇</span>
                    Manage Product Listings
                    @if(($activePage ?? '') === 'products')
                        <span class="nav-arrow">›</span>
                    @endif
                </a>

                <a class="{{ ($activePage ?? '') === 'users' ? 'active' : '' }}" href="{{ route('admin.users') }}">
                    <span class="nav-icon">♙</span>
                    Manage Users
                    @if(($activePage ?? '') === 'users')
                        <span class="nav-arrow">›</span>
                    @endif
                </a>

                <a class="{{ ($activePage ?? '') === 'transactions' ? 'active' : '' }}"
                    href="{{ route('admin.transactions') }}">
                    <span class="nav-icon">⇄</span>
                    Monitor Transactions
                    @if(($activePage ?? '') === 'transactions')
                        <span class="nav-arrow">›</span>
                    @endif
                </a>

                <a class="{{ ($activePage ?? '') === 'reports' ? 'active' : '' }}" href="{{ route('admin.reports') }}">
                    <span class="nav-icon">⚑</span>
                    Reports &amp; Complaints
                    @if(($activePage ?? '') === 'reports')
                        <span class="nav-arrow">›</span>
                    @endif
                </a>
            </nav>
            <div class="sidebar-bottom">
                <div class="admin-profile">
                    <div class="avatar">A</div>
                    <div>
                        <div class="admin-name">Administrator</div>
                        <div class="admin-role">UniThrift Management</div>

                        <form method="POST" action="{{ route('admin.logout') }}" style="margin-top:18px">
                            @csrf
                            <button type="submit" style="
                            width:100%;
                            padding:11px;
                            border:1px solid #dce4e1;
                            border-radius:4px;
                            background:#fff;
                            color:#45504c;
                            font-weight:700;
                            cursor:pointer;
                            text-align:left">
                                &nbsp; Log Out
                            </button>
                        </form>

                    </div>
                </div>
            </div>
        </aside>
        <main class="main">
            <header class="topbar">
                <button class="mobile-menu" type="button"
                    onclick="document.getElementById('sidebar').classList.toggle('open')"
                    aria-label="Toggle navigation">☰</button>
                <div class="search"><input id="pageSearch" type="search" placeholder="Search this page"
                        aria-label="Search this page"><span class="search-icon">⌕</span></div>
                <div class="top-actions">
                    <div class="top-brand"><strong>UniThrift Admin Portal</strong><span>Campus Marketplace
                            Management</span></div>
                    <div class="top-action date-action">▦ &nbsp; {{ now()->format('d M') }}</div>
                    <div class="top-action" title="Administrator notifications">♧</div>
                    <div class="top-action" title="Admin profile">A</div>
                </div>
            </header>
            @if(session('success'))
            <div class="alert-success">{{ session('success') }}</div>@endif
            @if(session('error'))
            <div class="alert-error">{{ session('error') }}</div>@endif
            @if($errors->any())
            <div class="alert-error">{{ $errors->first() }}</div>@endif
            @yield('content')
        </main>
    </div>
    <script>
        (function () { const input = document.getElementById('pageSearch'); if (!input) return; input.addEventListener('input', function () { const q = this.value.trim().toLowerCase(); document.querySelectorAll('.searchable').forEach(function (el) { el.classList.toggle('search-hidden', !!q && !el.textContent.toLowerCase().includes(q)); }); }); })();
    </script>
    @stack('scripts')
</body>

</html>