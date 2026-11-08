<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'UniThrift Admin')</title>
    <style>
        :root {
            --mint: #5145E5;
            --mint-dark: #4338CA;
            --mint-soft: #EEEDFF;
            --ink: #252c2b;
            --muted: #8a9693;
            --page: #F7F8FC;
            --line: #E9E8F4;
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
            background: #F7F8FC
        }

        body {
            margin: 0;
            padding: 26px 0 0;
            background: #F7F8FC;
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
            box-shadow: 0 10px 35px #5145E51A
        }

        .sidebar {
            width: 268px;
            flex: 0 0 268px;
            background: #F7F8FC;
            border-right: 1px solid #E9E8F4;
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
            border-bottom: 1px solid #E9E8F4
        }

        .brand-mark {
            width: 42px;
            height: 42px;
            border-radius: 50% 50% 50% 12px;
            background: var(--mint);
            color: #FFFFFF;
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
            background: #EEEDFF
        }

        .nav a.active {
            background: var(--mint);
            color: #FFFFFF;
            font-weight: 700;
            box-shadow: 0 3px 6px #5145E533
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
            border-top: 1px solid #E9E8F4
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
            background: #5145E5;
            color: #FFFFFF;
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
            background: #F7F8FC
        }

        .topbar {
            height: 112px;
            display: flex;
            align-items: center;
            gap: 24px;
            border-bottom: 1px solid #E9E8F4;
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
            border: 1px solid #E9E8F4;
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
            background: #EEEDFF;
            color: #5145E5;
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
            border: 1px solid #E9E8F4;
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
            border-right: 1px solid #F0EFF8;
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
            color: #2F9E68;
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
            background: #F7F8FC;
            padding: 10px;
            border-radius: 3px;
            min-width: 0
        }

        .product-image {
            height: 112px;
            background: #F0EFF8;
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
            color: #5145E5;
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
            border-bottom: 1px solid #F0EFF8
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
            color: #4338CA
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
            border: 1px solid #E9E8F4;
            border-radius: 4px;
            box-shadow: 0 2px 1px #1e39330a
        }

        .data-table {
            width: 100%;
            border-collapse: collapse;
            min-width: 680px
        }

        .data-table th {
            background: #F4F3FF;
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
            background: #EEEDFF;
            color: #5145E5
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
            background: #F4F3FF;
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
            color: #FFFFFF
        }

        .btn-primary:hover {
            background: #5ad6bd
        }

        .btn-secondary {
            background: #F7F8FC;
            color: #4f5b56;
            border: 1px solid #E9E8F4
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
            color: #5145E5;
            padding: 7px 5px
        }

        .form-card {
            background: #fff;
            border: 1px solid #E9E8F4;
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
            border: 1px solid #E9E8F4;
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
            border-color: #5145E5;
            box-shadow: 0 0 0 3px #5145E522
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
            border: 1px solid #E9E8F4;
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


        /* UniThrift responsive brand theme */
        :root {
            --brand: #5145E5;
            --brand-dark: #4338CA;
            --brand-soft: #EEEDFF;
            --ink: #242330;
            --muted: #777687;
            --page: #F7F8FC;
            --line: #E9E8F4;
            --white: #FFFFFF;
        }
        html, body { min-height:100%; background:#F7F8FC; }
        body { padding:0; color:var(--ink); background:#F7F8FC; }
        body:before { display:none; }
        .shell {
            width:100%; max-width:none; min-height:100vh; margin:0;
            border-radius:0; overflow:visible; background:var(--page);
            box-shadow:none;
        }
        .sidebar {
            width:264px; flex:0 0 264px; min-height:100vh;
            background:#fff; border-right:1px solid var(--line);
        }
        .brand { height:92px; padding:0 24px; border-bottom:1px solid var(--line); }
        .brand-mark { width:48px; height:48px; border-radius:15px; background:var(--brand); color:#fff; font-size:17px; }
        .brand-name { color:var(--ink); font-size:20px; letter-spacing:-.4px; }
        .brand-sub { color:var(--muted); }
        .nav { padding:22px 16px; gap:7px; }
        .nav a { min-height:46px; padding:12px 14px; border-radius:13px; color:#555466; font-weight:600; }
        .nav a:hover { background:var(--brand-soft); color:var(--brand); }
        .nav a.active { background:var(--brand); color:#fff; box-shadow:0 7px 18px #5145E52B; }
        .nav-icon { font-size:19px; }
        .sidebar-bottom { padding:18px 20px 22px; border-top:1px solid var(--line); }
        .avatar { width:40px; height:40px; border-radius:13px; background:var(--brand-soft); color:var(--brand); }
        .main { min-width:0; padding:0 clamp(18px,3vw,42px) 38px; background:var(--page); }
        .topbar { min-height:88px; height:auto; padding:16px 0; margin-bottom:28px; border-bottom:1px solid var(--line); }
        .search input { height:44px; border:1px solid var(--line); border-radius:13px; background:#fff; }
        .top-action { min-height:42px; border:1px solid var(--line); border-radius:12px; background:#fff; }
        .page-heading h1 { color:var(--ink); font-size:clamp(22px,2vw,28px); }
        .page-heading p { color:var(--muted); }
        .date-pill { border:1px solid var(--line); border-radius:12px; }
        .metrics { gap:16px; }
        .metric, .panel, .form-card, .table-wrap {
            border:1px solid var(--line); border-radius:18px; background:#fff;
            box-shadow:0 4px 18px rgba(35,32,75,.045);
        }
        .metric { padding:20px; }
        .metric-icon { border-radius:13px; background:var(--brand-soft); color:var(--brand); }
        .panel { padding:22px; }
        .panel h2, .form-card h2 { color:var(--ink); }
        .select, .field input, .field select, .field textarea, .toolbar input, .toolbar select {
            border:1px solid var(--line); border-radius:11px;
        }
        .field input:focus, .field select:focus, .field textarea:focus,
        .toolbar input:focus, .toolbar select:focus {
            border-color:var(--brand); box-shadow:0 0 0 3px #5145E51A;
        }
        .btn { border-radius:11px; padding:10px 14px; }
        .btn-primary { background:var(--brand); color:#fff; }
        .btn-primary:hover { background:var(--brand-dark); }
        .btn-link { color:var(--brand); }
        .table-wrap { overflow-x:auto; }
        .data-table { min-width:680px; }
        .data-table th { background:#F3F2FF; color:#555466; }
        .data-table td { border-top:1px solid #F0EFF8; }
        .data-table tbody tr:hover { background:#FAFAFF; }
        .product-card { border-radius:14px; background:#F7F8FC; }
        .product-image { border-radius:10px; }
        .quick-link:hover { color:var(--brand); }
        .progress { border-radius:99px; }
        .progress span { border-radius:99px; background:var(--brand); }
        .progress.mint span { background:var(--brand); }
        .notice { border-radius:12px; }
        .alert-success, .alert-error { border-radius:12px; }
        .mobile-menu { border-radius:11px; padding:8px 10px; }
        @media (max-width: 1100px) {
            .sidebar { width:238px; flex-basis:238px; }
            .main { padding-left:22px; padding-right:22px; }
            .metrics { grid-template-columns:repeat(2,minmax(0,1fr)); }
            .lower-grid { grid-template-columns:minmax(0,1fr); }
        }
        @media (max-width: 760px) {
            .shell { display:block; }
            .sidebar {
                position:fixed; z-index:1001; inset:0 auto 0 0;
                width:min(82vw,300px); min-height:100dvh; height:100dvh;
                overflow-y:auto; transform:translateX(-110%);
                transition:transform .22s ease; box-shadow:12px 0 35px #19172B24;
            }
            .sidebar.open { transform:translateX(0); }
            .main { width:100%; padding:0 16px 28px; }
            .topbar { min-height:72px; gap:10px; margin-bottom:22px; }
            .mobile-menu { display:block; flex:0 0 auto; }
            .search { min-width:0; max-width:none; }
            .search input { height:42px; padding-left:12px; }
            .top-brand, .top-actions .date-action { display:none; }
            .top-actions { gap:7px; }
            .top-action { min-width:38px; padding:0 9px; }
            .page-heading { align-items:flex-start; flex-wrap:wrap; gap:12px; }
            .page-heading h1 { font-size:23px; }
            .date-pill { white-space:normal; }
            .metrics { grid-template-columns:repeat(2,minmax(0,1fr)); gap:11px; }
            .metric { min-height:112px; padding:14px; }
            .metric-value { font-size:clamp(20px,5vw,25px); }
            .panel, .form-card { padding:16px; border-radius:15px; }
            .lower-grid, .analytics-grid, .dashboard-grid { grid-template-columns:minmax(0,1fr); }
            .product-strip { grid-template-columns:repeat(2,minmax(0,1fr)); }
            .form-grid { grid-template-columns:minmax(0,1fr); }
            .field.full { grid-column:auto; }
            .toolbar { align-items:stretch; }
            .toolbar input, .toolbar select { max-width:none; flex:1 1 150px; }
            .table-wrap { width:100%; }
        }
        @media (max-width: 420px) {
            .main { padding-left:12px; padding-right:12px; }
            .topbar { gap:7px; }
            .search input { font-size:12px; }
            .metrics { gap:8px; }
            .metric { padding:11px; }
            .metric-label { font-size:11px; }
            .metric-value { font-size:20px; }
            .metric-period { font-size:9px; }
            .metric-icon { width:30px; height:30px; }
            .page-heading h1 { font-size:21px; }
            .product-strip { grid-template-columns:minmax(0,1fr); }
            .summary-row { grid-template-columns:1fr; gap:10px; }
            .summary-item { border-right:0; border-bottom:1px solid var(--line); padding:7px 0; }
            .summary-item:last-child { border-bottom:0; }
        }


        /* UniThrift purple brand refinements */
        .nav a:hover { background: #EEEDFF; color: #5145E5; }
        .nav a.active { background: #5145E5; color: #FFFFFF; }
        .btn-primary { background: #5145E5; color: #FFFFFF; }
        .btn-primary:hover { background: #4338CA; color: #FFFFFF; }
        .btn-link { color: #5145E5; }
        .filter-chip.active,
        .filter-chip:hover {
            background: #EEEDFF;
            border-color: #D8D4FF;
            color: #5145E5;
        }
        .bar-track { background: #EEEDFF; }
        .bar-fill { background: linear-gradient(90deg, #5145E5, #8B83F0); }
        .progress { background: #EEEDFF; }
        .progress span,
        .progress.mint span { background: #5145E5; }
        .data-table th { background: #F3F2FF; }
        .data-table tbody tr:hover { background: #FAFAFF; }
        .search input:focus,
        .select:focus,
        .field input:focus,
        .field select:focus,
        .field textarea:focus,
        .toolbar input:focus,
        .toolbar select:focus {
            border-color: #5145E5;
            box-shadow: 0 0 0 3px #5145E51A;
        }
        @media (max-width: 760px) {
            .sidebar { background: #FFFFFF; }
        }

    </style>
    @stack('styles')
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
                            border:1px solid #E9E8F4;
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
                    aria-label="Toggle navigation" aria-controls="sidebar" aria-expanded="false"
                    onclick="const side=document.getElementById('sidebar'); side.classList.toggle('open'); this.setAttribute('aria-expanded',side.classList.contains('open'))">☰</button>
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
        (function () { const side=document.getElementById('sidebar'); const menu=document.querySelector('.mobile-menu'); if(side){ side.querySelectorAll('.nav a').forEach(function(a){a.addEventListener('click',function(){side.classList.remove('open');if(menu)menu.setAttribute('aria-expanded','false');});}); } const input = document.getElementById('pageSearch'); if (!input) return; input.addEventListener('input', function () { const q = this.value.trim().toLowerCase(); document.querySelectorAll('.searchable').forEach(function (el) { el.classList.toggle('search-hidden', !!q && !el.textContent.toLowerCase().includes(q)); }); }); })();
    </script>
    @stack('scripts')
</body>
</html>