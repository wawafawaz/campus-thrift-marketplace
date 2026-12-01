
@extends('admin.layout')

@section('title', 'UniThrift Admin | Manage Product Listings')

@section('content')
    <section class="page-heading">
        <div>
            <h1>Manage Product Listings</h1>
            <p>Review student listings, manage availability, and monitor marketplace inventory.</p>
        </div>
    </section>

    <div class="notice">
        Review submitted products, inspect images, and approve or reject listings.
        The inventory summary below shows the current status of all product records.
    </div>

    {{-- Inventory summary merged into Manage Product Listings --}}
    <section class="status-grid">
        @foreach ($counts as $label => $count)
            <article class="status-tile searchable">
                <div class="label">{{ $label }}</div>
                <div class="value">{{ $count }}</div>
            </article>
        @endforeach
    </section>

    {{-- Administrator-created product form --}}
    <div class="form-card section-spacer">
        <div class="panel-heading">
            <div>
                <h2>Add Product</h2>
                <div class="panel-subtitle">Create an administrator-managed item listing.</div>
            </div>
        </div>

        <form action="{{ url('/admin/products') }}" method="POST">
            @csrf

            <div class="form-grid">
                <div class="field">
                    <label for="name">Product name</label>
                    <input
                        id="name"
                        type="text"
                        name="name"
                        value="{{ old('name') }}"
                        placeholder="e.g. Database textbook"
                        required>
                </div>

                <div class="field">
                    <label for="category">Category</label>
                    <input
                        id="category"
                        type="text"
                        name="category"
                        value="{{ old('category') }}"
                        placeholder="Books, Electronics, Clothes"
                        required>
                </div>

                <div class="field">
                    <label for="price">Price (RM)</label>
                    <input
                        id="price"
                        type="number"
                        min="0"
                        step="0.01"
                        name="price"
                        value="{{ old('price') }}"
                        placeholder="0.00"
                        required>
                </div>

                <div class="field">
                    <label for="condition">Condition</label>
                    <select id="condition" name="condition" required>
                        <option value="">Select condition</option>
                        <option value="New" @selected(old('condition') === 'New')>New</option>
                        <option value="Like New" @selected(old('condition') === 'Like New')>Like New</option>
                        <option value="Good" @selected(old('condition') === 'Good')>Good</option>
                        <option value="Fair" @selected(old('condition') === 'Fair')>Fair</option>
                    </select>
                </div>

                <div class="field full">
                    <label for="description">Description</label>
                    <textarea
                        id="description"
                        name="description"
                        placeholder="Provide item details">{{ old('description') }}</textarea>
                </div>
            </div>

            <div class="actions" style="margin-top: 15px;">
                <button class="btn btn-primary" type="submit">
                    ＋ Add product
                </button>
            </div>
        </form>
    </div>

    {{-- Product listing filters --}}
    <section class="section-spacer">
        <div class="filters">
            <a
                class="filter-chip {{ !$status && ($filter ?? '') !== 'relist' ? 'active' : '' }}"
                href="{{ url('/admin/products') }}">
                All items
            </a>

            <a
                class="filter-chip {{ strtolower((string) $status) === 'approved' ? 'active' : '' }}"
                href="{{ url('/admin/products?status=Approved') }}">
                Available
            </a>

            <a
                class="filter-chip {{ strtolower((string) $status) === 'pending' ? 'active' : '' }}"
                href="{{ url('/admin/products?status=Pending') }}">
                Pending
            </a>

            <a
                class="filter-chip {{ strtolower((string) $status) === 'sold' ? 'active' : '' }}"
                href="{{ url('/admin/products?status=Sold') }}">
                Sold
            </a>

            <a
                class="filter-chip {{ strtolower((string) $status) === 'rejected' ? 'active' : '' }}"
                href="{{ url('/admin/products?status=Rejected') }}">
                Rejected
            </a>

            <a
                class="filter-chip {{ ($filter ?? '') === 'relist' ? 'active' : '' }}"
                href="{{ url('/admin/products?filter=relist') }}">
                Re-list Requests ({{ $relistRequests->count() }})
            </a>
        </div>
    </section>

    {{-- Seller Re-list Requests --}}
    @if (($filter ?? '') === 'relist')
        <section class="panel section-spacer">
            <div class="panel-heading">
                <div>
                    <h2>Seller Re-list Requests</h2>
                    <div class="panel-subtitle">
                        Review requests submitted by sellers to restore sold products.
                    </div>
                </div>

                <span class="select">
                    {{ $relistRequests->count() }} pending
                </span>
            </div>

            @if ($relistRequests->isEmpty())
                <div class="empty-state">
                    <div class="empty-icon">◇</div>
                    No eligible pending re-list requests.
                </div>
            @else
                <div class="table-wrap">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Product</th>
                                <th>Seller UID</th>
                                <th>Reason</th>
                                <th>Requested At</th>
                                <th>Actions</th>
                            </tr>
                        </thead>

                        <tbody>
                            @foreach ($relistRequests as $id => $product)
                                @php
                                    $productId = $product['_key'] ?? $id;
                                    $relist = $product['relist_request'] ?? [];
                                @endphp

                                <tr class="searchable">
                                    <td>
                                        <strong>
                                            {{ $product['name'] ?? $product['title'] ?? 'Unnamed item' }}
                                        </strong>

                                        <span class="secondary">
                                            ID: {{ $productId }}
                                        </span>

                                        <span class="secondary">
                                            RM {{ number_format((float) ($product['price'] ?? 0), 2) }}
                                        </span>
                                    </td>

                                    <td>
                                        {{ $product['created_by_uid'] ?? $product['seller_uid'] ?? '-' }}
                                    </td>

                                    <td>
                                        {{ $relist['reason'] ?? 'No reason provided' }}
                                    </td>

                                    <td>
                                        @if (!empty($relist['requested_at']))
                                            {{ \Carbon\Carbon::createFromTimestampMs((int) $relist['requested_at'])->format('d M Y, h:i A') }}
                                        @else
                                            -
                                        @endif
                                    </td>

                                    <td>
                                        <div class="actions">
                                            {{-- Approve re-list request --}}
                                            <form
                                                action="{{ url('/admin/products/' . $productId . '/relist/approve') }}"
                                                method="POST"
                                                onsubmit="return confirm('Approve this re-list request?')">
                                                @csrf

                                                <button class="btn btn-success" type="submit">
                                                    Approve
                                                </button>
                                            </form>

                                            {{-- Reject re-list request --}}
                                            <form
                                                action="{{ url('/admin/products/' . $productId . '/relist/reject') }}"
                                                method="POST">
                                                @csrf

                                                <div class="field">
                                                    <input
                                                        type="text"
                                                        name="admin_reason"
                                                        placeholder="Reason for rejection"
                                                        maxlength="1000"
                                                        required>
                                                </div>

                                                <button
                                                    class="btn btn-warning"
                                                    type="submit"
                                                    onclick="return confirm('Reject this re-list request?')">
                                                    Reject
                                                </button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                </div>
            @endif
        </section>
    @endif

    {{-- Product listings and inventory records --}}
    @if (($filter ?? '') !== 'relist')
        <section class="panel section-spacer">
            <div class="panel-heading">
                <div>
                    <h2>Product Listings and Inventory</h2>
                    <div class="panel-subtitle">
                        View product details, seller information, listing status, and dates.
                    </div>
                </div>

                <span class="select">{{ $products->count() }} shown</span>
            </div>

            @if ($products->isEmpty())
                <div class="empty-state">
                    <div class="empty-icon">◇</div>
                    No product listings match this filter.
                </div>
            @else
                <div class="table-wrap">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Image</th>
                                <th>Product</th>
                                <th>Category</th>
                                <th>Seller ID</th>
                                <th>Price</th>
                                <th>Condition</th>
                                <th>Status</th>
                                <th>Updated / Created</th>
                                <th>Actions</th>
                            </tr>
                        </thead>

                        <tbody>
                            @foreach ($products as $id => $product)
                                @php
                                    $productStatus = strtolower(
                                        (string) ($product['status'] ?? 'pending')
                                    );

                                    $imageUrl = $product['_admin_image_url'] ?? null;
                                    $productId = $product['_key'] ?? $id;
                                @endphp

                                <tr class="searchable">
                                    {{-- Product image --}}
                                    <td style="min-width: 105px;">
                                        @if ($imageUrl)
                                            <a
                                                href="{{ $imageUrl }}"
                                                target="_blank"
                                                rel="noopener noreferrer"
                                                title="Open full-size product image">

                                                <img
                                                    src="{{ $imageUrl }}"
                                                    alt="{{ $product['name'] ?? $product['title'] ?? 'Product image' }}"
                                                    loading="lazy"
                                                    style="width: 76px; height: 76px;
                                                        object-fit: cover; display: block;
                                                        border-radius: 8px;
                                                        border: 1px solid #dce5e2;"
                                                    onerror="this.style.display='none';
                                                        this.parentElement.nextElementSibling.style.display='block';">
                                            </a>

                                            <span style="display: none; color: #87918e; font-size: 12px;">
                                                Image unavailable
                                            </span>

                                            <a
                                                href="{{ $imageUrl }}"
                                                target="_blank"
                                                rel="noopener noreferrer"
                                                style="display: inline-block; margin-top: 6px;
                                                    font-size: 12px; color: #16856b;">
                                                View image ↗
                                            </a>
                                        @else
                                            <div style="width: 76px; height: 76px;
                                                display: flex; align-items: center;
                                                justify-content: center;
                                                text-align: center;
                                                background: #f1f5f3;
                                                color: #87918e;
                                                border-radius: 8px;
                                                font-size: 11px;
                                                border: 1px dashed #cbd6d1;">
                                                No image
                                            </div>
                                        @endif
                                    </td>

                                    {{-- Product details --}}
                                    <td>
                                        <strong>
                                            {{ $product['name'] ?? $product['title'] ?? 'Unnamed item' }}
                                        </strong>

                                        <span class="secondary">
                                            ID: {{ $productId }}
                                        </span>
                                    </td>

                                    <td>{{ $product['category'] ?? 'Other' }}</td>

                                    <td>
                                        {{ $product['seller_id'] ?? $product['seller_uid'] ?? '-' }}
                                    </td>

                                    <td>
                                        RM {{ number_format((float) ($product['price'] ?? 0), 2) }}
                                    </td>

                                    <td>{{ $product['condition'] ?? '-' }}</td>

                                    {{-- Availability / listing status --}}
                                    <td>
                                        <span class="badge {{
                                            $productStatus === 'approved'
                                                ? 'badge-green'
                                                : ($productStatus === 'sold'
                                                    ? 'badge-gray'
                                                    : ($productStatus === 'rejected'
                                                        ? 'badge-red'
                                                        : 'badge-yellow'))
                                        }}">
                                            {{ ucfirst($productStatus) }}
                                        </span>
                                    </td>

                                    <td>
                                        {{ $product['updated_at'] ?? $product['created_at'] ?? '-' }}
                                    </td>

                                    {{-- Existing product management actions --}}
                                    <td>
                                        <div class="actions">
                                            @if (!in_array($productStatus, ['approved', 'sold'], true))
                                                <form
                                                    action="{{ url('/admin/products/' . $productId . '/approve') }}"
                                                    method="POST">
                                                    @csrf

                                                    <button class="btn btn-success" type="submit">
                                                        Approve
                                                    </button>
                                                </form>
                                            @endif

                                            @if (!in_array($productStatus, ['rejected', 'sold'], true))
                                                <form
                                                    action="{{ url('/admin/products/' . $productId . '/reject') }}"
                                                    method="POST"
                                                    onsubmit="return confirm('Reject this product listing?')">
                                                    @csrf

                                                    <button class="btn btn-warning" type="submit">
                                                        Reject
                                                    </button>
                                                </form>
                                            @endif

                                            <form
                                                action="{{ url('/admin/products/' . $productId) }}"
                                                method="POST"
                                                onsubmit="return confirm('Remove this listing? This will delete its product record from Firebase.')">
                                                @csrf
                                                @method('DELETE')

                                                <button class="btn btn-danger" type="submit">
                                                    Remove
                                                </button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                </div>
            @endif

            <div class="footnote">
                Available items are approved listings. Sold and rejected items remain visible
                for monitoring. Removing a listing deletes its product record from Firebase.
            </div>
        </section>
    @endif
@endsection