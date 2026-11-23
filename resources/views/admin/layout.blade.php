<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'UniThrift Admin')</title>
    <link rel="stylesheet" href="{{ asset('css/admin.css') }}">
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



                <button class="mobile-menu" type="button" aria-label="Toggle navigation" aria-controls="sidebar"
                    aria-expanded="false"
                    onclick="const side=document.getElementById('sidebar'); side.classList.toggle('open'); this.setAttribute('aria-expanded',side.classList.contains('open'))">☰</button>



                <div class="search"><input id="pageSearch" type="search" placeholder="Search this page"
                        aria-label="Search this page"><span class="search-icon">⌕</span></div>



                <div class="top-actions">



                    <div class="top-brand"><strong>UniThrift Admin Portal</strong><span>Campus Marketplace



                            Management</span></div>



                    <div class="top-action date-action">▦ &nbsp; {{ now()->format('d M') }}</div>



                    <div class="notification-wrapper">

                        @php
                            $pendingNotifications = $adminNotifications ?? collect();
                            $issueNotifications = $adminIssueNotifications ?? collect();

                            $pendingCount = $adminNotificationCount
                                ?? ($pendingNotifications->count() + $issueNotifications->count());
                        @endphp

                        <button type="button" class="top-action notification-button" id="notificationButton"
                            title="Administrator notifications" aria-label="Administrator notifications"
                            aria-expanded="false" aria-controls="notificationDropdown">
                            <svg xmlns="http://www.w3.org/2000/svg" width="19" height="19" viewBox="0 0 24 24"
                                fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"
                                stroke-linejoin="round" aria-hidden="true">
                                <path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9" />
                                <path d="M10 21h4" />
                            </svg>

                            @if($pendingCount > 0)
                                <span class="notification-count">
                                    {{ $pendingCount > 99 ? '99+' : $pendingCount }}
                                </span>
                            @endif
                        </button>

                        <div class="notification-dropdown" id="notificationDropdown">

                            <div class="notification-header">
                                <strong>Notifications</strong>
                                <span style="font-size:11px;color:#777687">
                                    {{ $pendingCount }} Pending
                                </span>
                            </div>

                            <!-- Product approvals -->
                            <div class="notification-section-label">
                                Product Approval
                            </div>

                            @forelse($pendingNotifications as $notification)
                                <a href="{{ route('admin.products', ['status' => 'Pending']) }}" class="notification-item">
                                    <strong>New product awaiting approval</strong>
                                    <small>{{ $notification['name'] ?? 'Unnamed product' }}</small>
                                    <small>Submitted for admin review</small>
                                    <small>
                                        {{ $notification['created_at'] ?? 'Date unavailable' }}
                                    </small>
                                </a>
                            @empty
                                <div class="notification-empty">
                                    No pending product notifications.
                                </div>
                            @endforelse

                            <!-- Reports and complaints -->
                            <div class="notification-section-label">
                                Reports &amp; Complaints
                            </div>

                            @forelse($issueNotifications as $notification)

                                <a href="{{ route('admin.reports') }}" class="notification-item">
                                    <strong>
                                        @if(($notification['_record_type'] ?? '') === 'complaint')
                                            New order complaint submitted
                                        @else
                                            New {{ strtolower($notification['report_type'] ?? 'customer') }} report submitted
                                        @endif
                                    </strong>

                                    <small>
                                        @if(($notification['_record_type'] ?? '') === 'complaint')
                                            Complainant: {{ $notification['complainant_uid'] ?? 'Unknown' }}
                                        @else
                                            Reporter: {{ $notification['reporter_uid'] ?? 'Unknown' }}
                                        @endif
                                    </small>

                                    @if(!empty($notification['product_name']))
                                        <small>
                                            Product: {{ $notification['product_name'] }}
                                        </small>
                                    @elseif(!empty($notification['product_id']))
                                        <small>
                                            Product ID: {{ $notification['product_id'] }}
                                        </small>
                                    @endif

                                    @if(($notification['_record_type'] ?? '') === 'complaint')
                                        <small>
                                            Order ID: {{ $notification['order_id'] ?? 'Not provided' }}
                                        </small>
                                    @else
                                        @if(!empty($notification['reported_user_uid']))
                                            <small>
                                                Reported user: {{ $notification['reported_user_uid'] }}
                                            </small>
                                        @endif
                                    @endif

                                    <small>
                                        Reason: {{ $notification['reason'] ?? 'Not specified' }}
                                    </small>

                                    <small>
                                        {{ $notification['created_at'] ?? 'Date unavailable' }}
                                    </small>
                                </a>

                            @empty
                                <div class="notification-empty">
                                    No pending reports or complaints.
                                </div>
                            @endforelse

                            <div class="notification-footer">
                                <a href="{{ route('admin.products') }}">
                                    View All Products
                                </a>

                                <a href="{{ route('admin.reports') }}">
                                    View Reports &amp; Complaints
                                </a>
                            </div>

                        </div>
                    </div>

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



        (function () {



            const side = document.getElementById('sidebar');



            const menu = document.querySelector('.mobile-menu');



            if (side) {



                side.querySelectorAll('.nav a').forEach(function (a) {



                    a.addEventListener('click', function () {



                        side.classList.remove('open');



                        if (menu) menu.setAttribute('aria-expanded', 'false');



                    });



                });



            } const input = document.getElementById('pageSearch');



            if (!input) return;



            input.addEventListener('input', function () {



                const q = this.value.trim().toLowerCase();



                document.querySelectorAll('.searchable').forEach(function (el) {



                    el.classList.toggle('search-hidden', !!q && !el.textContent.toLowerCase().includes(q));



                });



            });



        })



            ();







        /* ========================================

   ADMIN NOTIFICATION DROPDOWN

\======================================== */

        (function () {

            const notificationButton = document.getElementById('notificationButton');

            const notificationDropdown = document.getElementById('notificationDropdown');



            if (!notificationButton || !notificationDropdown) {

                return;

            }



            notificationButton.addEventListener('click', function (event) {

                event.stopPropagation();

                const isOpen = notificationDropdown.classList.toggle('show');

                notificationButton.setAttribute('aria-expanded', isOpen ? 'true' : 'false');

            });



            document.addEventListener('click', function (event) {

                if (!event.target.closest('.notification-wrapper')) {

                    notificationDropdown.classList.remove('show');

                    notificationButton.setAttribute('aria-expanded', 'false');

                }

            });



            document.addEventListener('keydown', function (event) {

                if (event.key === 'Escape') {

                    notificationDropdown.classList.remove('show');

                    notificationButton.setAttribute('aria-expanded', 'false');

                }

            });

        })();



    </script>



    @stack('scripts')



</body>



</html>