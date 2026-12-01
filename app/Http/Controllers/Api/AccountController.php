<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Kreait\Firebase\Contract\Auth;
use Kreait\Firebase\Contract\Database;
use Throwable;

class AccountController extends Controller
{
    protected Auth $auth;
    protected Database $database;

    public function __construct(Auth $auth, Database $database)
    {
        $this->auth = $auth;
        $this->database = $database;
    }

    public function destroy(Request $request): JsonResponse
    {
        // 1. Get Firebase ID Token
        $idToken = $request->bearerToken();

        if (!$idToken) {
            return response()->json([
                'success' => false,
                'message' => 'Firebase authentication token is required.'
            ], 401);
        }

        try {
            // 2. Verify Firebase ID Token
            $verifiedToken = $this->auth->verifyIdToken($idToken);
            $uid = $verifiedToken->claims()->get('sub');

            if (!$uid) {
                return response()->json([
                    'success' => false,
                    'message' => 'Invalid user token.'
                ], 401);
            }

            // 3. Check user profile exists
            $userRef = $this->database->getReference("users/{$uid}");
            $userSnapshot = $userRef->getSnapshot();

            if (!$userSnapshot->exists()) {
                return response()->json([
                    'success' => false,
                    'message' => 'User account was not found.'
                ], 404);
            }

            // 4. Check unfinished orders involving this user
            $orders = $this->database
                ->getReference('orders')
                ->getValue() ?? [];

            $unfinishedOrders = [];

            foreach ($orders as $orderId => $order) {
                if (!is_array($order)) {
                    continue;
                }

                $isBuyer = ($order['buyer_uid'] ?? '') === $uid;
                $isSeller = ($order['seller_uid'] ?? '') === $uid;

                if (!$isBuyer && !$isSeller) {
                    continue;
                }

                $status = strtolower(trim($order['status'] ?? ''));

                // Only Completed and Cancelled orders are finished
                if (!in_array($status, ['completed', 'cancelled'], true)) {
                    $unfinishedOrders[] = $orderId;
                }
            }

            if (!empty($unfinishedOrders)) {
                return response()->json([
                    'success' => false,
                    'message' => 'You cannot delete your account while you have unfinished transactions. Please complete or cancel them first.',
                    'unfinished_orders' => count($unfinishedOrders)
                ], 409);
            }

            // 5. Collect products created by this user
            $products = $this->database
                ->getReference('products')
                ->getValue() ?? [];

            $productIds = [];

            foreach ($products as $productId => $product) {
                if (
                    is_array($product) &&
                    ($product['created_by_uid'] ?? '') === $uid
                ) {
                    $productIds[] = $productId;
                }
            }

            // 6. Delete user's profile and own products from Realtime Database
            // Orders, complaints and reports are preserved.
            $updates = [
                "users/{$uid}" => null,
            ];

            foreach ($productIds as $productId) {
                $updates["products/{$productId}"] = null;
            }

            $this->database
                ->getReference()
                ->update($updates);

            // 7. Delete Firebase Authentication account
            try {
                $this->auth->deleteUser($uid);
            } catch (Throwable $authException) {
                report($authException);

                return response()->json([
                    'success' => false,
                    'message' => 'Your profile and listings were removed, but Firebase Authentication account deletion failed. Please contact the administrator for assistance.'
                ], 500);
            }

            // 8. Account successfully deleted
            return response()->json([
                'success' => true,
                'message' => 'Your UniThrift account has been permanently deleted.'
            ]);

        } catch (Throwable $e) {
            report($e);

            return response()->json([
                'success' => false,
                'message' => 'Unable to delete your account. Please try again.'
            ], 500);
        }
    }
}
