@extends('admin.layout')
@section('title', 'UniThrift Admin | Settings')
@section('content')
    <section class="page-heading">
        <div>
            <h1>Settings</h1>
            <p>Administrator account information and system configuration overview.</p>
        </div><span class="date-pill">Admin settings</span>
    </section>
    <section class="analytics-grid">
        <article class="panel">
            <div class="panel-heading">
                <div>
                    <h2>Administrator Profile</h2>
                    <div class="panel-subtitle">Current web dashboard profile label</div>
                </div>
            </div>
            <div class="admin-profile">
                <div class="avatar">A</div>
                <div>
                    <div class="admin-name">Administrator</div>
                    <div class="admin-role">UniThrift Management</div>
                </div>
            </div>
            <p class="footnote">This starter admin panel currently uses a display-only administrator profile. Connect this
                section to a protected administrator authentication system before deployment.</p>
        </article>
        <article class="panel">
            <div class="panel-heading">
                <div>
                    <h2>System Services</h2>
                    <div class="panel-subtitle">Configured integrations in the project</div>
                </div>
            </div>
            <div class="quick-list">
                <div class="quick-link"><span>Laravel administrator website</span><span class="badge badge-mint">Local
                        app</span></div>
                <div class="quick-link"><span>Firebase database</span><span class="badge badge-green">Configured</span>
                </div>
                <div class="quick-link"><span>ToyyibPay</span><span class="badge badge-yellow">Verify environment</span>
                </div>
            </div>
        </article>
    </section>
    <div class="notice">Before deploying this website, protect all administrator routes with authentication and role-based
        authorization. Never store private credentials in publicly accessible files.</div>
@endsection