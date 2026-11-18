<?php

namespace App\Providers;

use Illuminate\Support\Facades\View;
use Kreait\Firebase\Contract\Database;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        View::composer('admin.*', function ($view) {
            $database = app(Database::class);

            $rawProducts = $database
                ->getReference('products')
                ->getValue();

            $adminNotifications = collect($rawProducts ?? [])
                ->filter(function ($product) {
                    if (!is_array($product)) {
                        return false;
                    }

                    return strtolower(
                        trim((string) ($product['status'] ?? 'pending'))
                    ) === 'pending';
                })
                ->map(function ($product, $key) {
                    $product['notification_id'] = (string) $key;
                    return $product;
                })
                ->sortByDesc('created_at')
                ->values();

            $view->with('adminNotifications', $adminNotifications);
        });
    }
}
