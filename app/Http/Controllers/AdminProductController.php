<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Kreait\Firebase\Contract\Database;

class AdminProductController extends Controller
{
    protected $database;

    public function __construct(Database $database)
    {
        $this->database = $database;
    }

    /**
     * Display product listings and inventory information.
     */
    public function index(Request $request)
    {
        $status = $request->query('status');

        $raw = $this->database
            ->getReference('products')
            ->getValue();

        // Read all existing products from Firebase.
        $allProducts = collect($raw ?? [])
            ->map(function ($product, $key) {
                $product = is_array($product) ? $product : [];

                // Preserve the Firebase record key.
                $product['_key'] = (string) $key;

                // Support common product image field names.
                $imageUrl = $product['image_url']
                    ?? $product['imageUrl']
                    ?? $product['productImage']
                    ?? $product['product_image']
                    ?? $product['photo']
                    ?? $product['image']
                    ?? null;

                // Support products with an images array.
                if (empty($imageUrl) && !empty($product['images'])) {
                    $images = $product['images'];

                    if (is_array($images)) {
                        $firstImage = reset($images);

                        if (is_string($firstImage)) {
                            $imageUrl = $firstImage;
                        } elseif (is_array($firstImage)) {
                            $imageUrl = $firstImage['url']
                                ?? $firstImage['image_url']
                                ?? $firstImage['downloadURL']
                                ?? $firstImage['downloadUrl']
                                ?? null;
                        }
                    }
                }

                // Support an image stored as an object/array.
                if (is_array($imageUrl)) {
                    $imageUrl = $imageUrl['url']
                        ?? $imageUrl['downloadURL']
                        ?? $imageUrl['downloadUrl']
                        ?? null;
                }

                $product['_admin_image_url'] =
                    is_string($imageUrl) ? $imageUrl : null;

                return $product;
            });

        // Calculate inventory counts BEFORE applying the filter.
        $counts = [
            'Total Listings' => $allProducts->count(),

            'Available' => $allProducts->filter(
                fn($product) =>
                    strtolower((string) ($product['status'] ?? 'pending'))
                    === 'approved'
            )->count(),

            'Pending Review' => $allProducts->filter(
                fn($product) =>
                    strtolower((string) ($product['status'] ?? 'pending'))
                    === 'pending'
            )->count(),

            'Sold' => $allProducts->filter(
                fn($product) =>
                    strtolower((string) ($product['status'] ?? 'pending'))
                    === 'sold'
            )->count(),

            'Rejected' => $allProducts->filter(
                fn($product) =>
                    strtolower((string) ($product['status'] ?? 'pending'))
                    === 'rejected'
            )->count(),
        ];

        // Read orders once to check re-list eligibility.
        $ordersRaw = $this->database
            ->getReference('orders')
            ->getValue();

        $orders = collect($ordersRaw ?? []);

        // Get pending re-list requests.
        // Legacy sold products without sold_source are also considered.
        $relistRequests = $allProducts->filter(function ($product) use ($orders) {
            $relist = $product['relist_request'] ?? [];

            if (
                strtolower((string) ($product['status'] ?? '')) !== 'sold' ||
                strtolower((string) ($relist['status'] ?? '')) !== 'pending'
            ) {
                return false;
            }

            return $this->getRelistBlockReason(
                $product,
                $product['_key'],
                $orders
            ) === null;
        });

        // Count eligible pending re-list requests.
        $counts['Pending Re-list Requests'] = $relistRequests->count();

        // Get selected page filter.
        $filter = $request->query('filter');

        // Apply the selected status filter to displayed listings only.
        $products = $allProducts;

        if ($status) {
            $products = $products->filter(
                fn($product) =>
                    strtolower((string) ($product['status'] ?? 'pending'))
                    === strtolower($status)
            );
        }

        return view('admin.products', [
            'products' => $products,
            'allProducts' => $allProducts,
            'counts' => $counts,
            'status' => $status,
            'activePage' => 'products',
            'relistRequests' => $relistRequests,
            'filter' => $filter,
        ]);
    }

    /**
     * Create a product from the admin panel.
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'name' => 'required|string|max:150',
            'category' => 'required|string|max:100',
            'price' => 'required|numeric|min:0',
            'condition' => 'required|string|max:50',
            'description' => 'nullable|string|max:2000',
        ]);

        $validated['status'] = 'Approved';
        $validated['created_by'] = 'Admin';
        $validated['created_at'] = now()->toDateTimeString();

        $this->database
            ->getReference('products')
            ->push($validated);

        return redirect()
            ->back()
            ->with('success', 'Product added successfully.');
    }

    /**
     * Approve a product listing.
     */
    public function approve($id)
    {
        $this->database
            ->getReference('products/' . $id)
            ->update([
                'status' => 'Approved',
                'reviewed_at' => now()->toDateTimeString(),
            ]);

        return redirect()
            ->back()
            ->with('success', 'Product approved successfully.');
    }

    /**
     * Reject a product listing.
     */
    public function reject($id)
    {
        $this->database
            ->getReference('products/' . $id)
            ->update([
                'status' => 'Rejected',
                'reviewed_at' => now()->toDateTimeString(),
            ]);

        return redirect()
            ->back()
            ->with('success', 'Product rejected successfully.');
    }

    /**
     * Remove a product listing.
     */
    public function destroy($id)
    {
        $this->database
            ->getReference('products/' . $id)
            ->remove();

        return redirect()
            ->back()
            ->with('success', 'Product removed successfully.');
    }

    /**
     * Approve a seller's re-list request.
     */
    public function approveRelist($id)
    {
        $productRef = $this->database->getReference('products/' . $id);

        $product = $productRef->getValue();

        if (!is_array($product)) {
            return redirect()->back()
                ->with('error', 'Product not found.');
        }

        $relist = $product['relist_request'] ?? [];

        if (
            strtolower((string) ($product['status'] ?? '')) !== 'sold' ||
            strtolower((string) ($relist['status'] ?? '')) !== 'pending'
        ) {
            return redirect()->back()
                ->with('error', 'This re-list request is no longer pending.');
        }

        // Recheck all orders before approving.
        $ordersRaw = $this->database
            ->getReference('orders')
            ->getValue();

        $orders = collect($ordersRaw ?? []);

        $blockReason = $this->getRelistBlockReason(
            $product,
            $id,
            $orders
        );

        if ($blockReason !== null) {
            return redirect()->back()
                ->with('error', $blockReason);
        }

        $now = now()->getTimestamp() * 1000;

        // Restore product availability.
        $productRef->update([
            'status' => 'Approved',
            'reviewed_at' => now()->toDateTimeString(),
        ]);

        // Remove old sold and reservation information.
        $productRef->getChild('sold_source')->remove();
        $productRef->getChild('sold_at')->remove();
        $productRef->getChild('sold_to_uid')->remove();
        $productRef->getChild('reserved_at')->remove();
        $productRef->getChild('reserved_by_uid')->remove();

        // Preserve the original re-list request history.
        $productRef->getChild('relist_request')->update([
            'status' => 'Approved',
            'reviewed_at' => $now,
            'reviewed_by' => 'Admin',
            'admin_reason' => '',
        ]);

        return redirect()->back()
            ->with('success', 'Re-list request approved successfully.');
    }

    /**
     * Reject a seller's re-list request.
     */
    public function rejectRelist(Request $request, $id)
    {
        $validated = $request->validate([
            'admin_reason' => 'required|string|max:1000',
        ]);

        $productRef = $this->database->getReference('products/' . $id);

        $product = $productRef->getValue();

        if (!is_array($product)) {
            return redirect()->back()
                ->with('error', 'Product not found.');
        }

        $relist = $product['relist_request'] ?? [];

        if (
            strtolower((string) ($product['status'] ?? '')) !== 'sold' ||
            strtolower((string) ($relist['status'] ?? '')) !== 'pending'
        ) {
            return redirect()->back()
                ->with('error', 'This re-list request is no longer pending.');
        }

        $now = now()->getTimestamp() * 1000;

        // Keep product sold and save the administrator's decision.
        $productRef->getChild('relist_request')->update([
            'status' => 'Rejected',
            'reviewed_at' => $now,
            'reviewed_by' => 'Admin',
            'admin_reason' => $validated['admin_reason'],
        ]);

        return redirect()->back()
            ->with('success', 'Re-list request rejected successfully.');
    }

    /**
     * Check whether a sold product can be re-listed.
     */
    private function getRelistBlockReason($product, $productId, $orders)
    {
        // Products sold through completed orders cannot be re-listed.
        if (
            strtolower((string) ($product['sold_source'] ?? '')) === 'order'
        ) {
            return 'This product was sold through an order and cannot be re-listed.';
        }

        $sellerUid = (string) ($product['created_by_uid'] ?? '');
        $requestedByUid = (string) (
            $product['relist_request']['requested_by_uid'] ?? ''
        );

        // Verify that the request was submitted by the product owner.
        if (
            empty($sellerUid) ||
            empty($requestedByUid) ||
            $sellerUid !== $requestedByUid
        ) {
            return 'The re-list request could not be verified against the product owner.';
        }

        $activeStatuses = [
            'pending payment',
            'paid',
            'processing',
        ];

        foreach ($orders as $order) {
            if (!is_array($order)) {
                continue;
            }

            // Match both product ID and seller UID.
            $sameProduct =
                (string) ($order['product_id'] ?? '') === (string) $productId;

            $sameSeller =
                (string) ($order['seller_uid'] ?? '') === $sellerUid;

            if (!$sameProduct || !$sameSeller) {
                continue;
            }

            $orderStatus = strtolower(
                trim((string) ($order['status'] ?? ''))
            );

            if ($orderStatus === 'completed') {
                return 'This product already has a completed order and cannot be re-listed.';
            }

            if (in_array($orderStatus, $activeStatuses, true)) {
                return 'This product has an active order. Resolve the order before re-listing.';
            }
        }

        return null;
    }
}
