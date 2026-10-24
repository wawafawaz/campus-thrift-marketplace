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

        // Apply the selected status filter to the displayed listings only.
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
}