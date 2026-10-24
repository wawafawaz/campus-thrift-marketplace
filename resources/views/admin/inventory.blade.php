@extends('admin.layout')
@section('title', 'UniThrift Admin | Inventory')
@section('content')
    <section class="page-heading">
        <div>
            <h1>Inventory</h1>
            <p>Track item availability and listing status across UniThrift.</p>
        </div><a class="date-pill" href="/admin/products">Manage product listings →</a>
    </section>
    <section class="status-grid">@foreach($counts as $label => $count)
        <article class="status-tile searchable">
            <div class="label">{{ $label }}</div>
            <div class="value">{{ $count }}</div>
    </article>@endforeach
    </section>
    <div class="panel section-spacer">
        <div class="panel-heading">
            <div>
                <h2>Inventory Records</h2>
                <div class="panel-subtitle">Availability reflects each listing's current status. Inventory does not
                    represent warehouse stock.</div>
            </div><span class="select">{{ $allProducts->count() }} total items</span>
        </div>
        <div class="filters"><a class="filter-chip {{ !$status ? 'active' : '' }}" href="/admin/inventory">All items</a><a
                class="filter-chip {{ strtolower((string) $status) === 'approved' ? 'active' : '' }}"
                href="/admin/inventory?status=Approved">Available</a><a
                class="filter-chip {{ strtolower((string) $status) === 'pending' ? 'active' : '' }}"
                href="/admin/inventory?status=Pending">Pending</a><a
                class="filter-chip {{ strtolower((string) $status) === 'sold' ? 'active' : '' }}"
                href="/admin/inventory?status=Sold">Sold</a><a
                class="filter-chip {{ strtolower((string) $status) === 'rejected' ? 'active' : '' }}"
                href="/admin/inventory?status=Rejected">Rejected</a></div>
        @if($products->isEmpty())
            <div class="empty-state">
                <div class="empty-icon">▣</div>No inventory records match this filter.
        </div>@else<div class="table-wrap">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Item</th>
                        <th>Category</th>
                        <th>Seller ID</th>
                        <th>Price</th>
                        <th>Condition</th>
                        <th>Status</th>
                        <th>Updated / Created</th>
                    </tr>
                </thead>
                <tbody>@foreach($products as $product)
                    <tr class="searchable">
                        <td><strong>{{ $product['name'] ?? $product['title'] ?? 'Unnamed item' }}</strong><span
                                class="secondary">ID: {{ $product['_key'] }}</span></td>
                        <td>{{ $product['category'] ?? 'Other' }}</td>
                        <td>{{ $product['seller_id'] ?? $product['seller_uid'] ?? '-' }}</td>
                        <td>RM {{ number_format((float) ($product['price'] ?? 0), 2) }}</td>
                        <td>{{ $product['condition'] ?? '-' }}</td>
                        <td>@php $s = strtolower((string) ($product['status'] ?? 'pending')); @endphp<span
                                class="badge {{ $s === 'approved' ? 'badge-green' : ($s === 'sold' ? 'badge-gray' : ($s === 'rejected' ? 'badge-red' : 'badge-yellow')) }}">{{ ucfirst($s) }}</span>
                        </td>
                        <td>{{ $product['updated_at'] ?? $product['created_at'] ?? '-' }}</td>
                </tr>@endforeach
                </tbody>
            </table>
        </div>@endif
        <div class="footnote">Product approval and removal actions are available in Products. Item status updates should
            remain consistent with transactions.</div>
    </div>
@endsection