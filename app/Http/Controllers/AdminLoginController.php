<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;

class AdminLoginController extends Controller
{
    public function showLogin()
    {
        if (session('admin_authenticated') === true) {
            return redirect()->route('admin.dashboard');
        }

        return view('admin.auth.login');
    }

    public function login(Request $request)
    {
        $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $email = Str::lower(trim($request->input('email')));
        $key = 'admin-login:' . $email . '|' . $request->ip();

        if (RateLimiter::tooManyAttempts($key, 5)) {
            return back()
                ->withErrors([
                    'email' => 'Too many login attempts. Please try again in '
                        . RateLimiter::availableIn($key) . ' seconds.',
                ])
                ->onlyInput('email');
        }

        $configuredEmail = Str::lower(
            trim((string) config('admin.login_email'))
        );

        $passwordHash = (string) config('admin.login_password_hash');

        $emailMatches = $configuredEmail !== ''
            && hash_equals($configuredEmail, $email);

        $passwordMatches = $passwordHash !== ''
            && Hash::check($request->input('password'), $passwordHash);

        if (! $emailMatches || ! $passwordMatches) {
            RateLimiter::hit($key, 60);

            return back()
                ->withErrors([
                    'email' => 'The email or password is incorrect.',
                ])
                ->onlyInput('email');
        }

        RateLimiter::clear($key);

        $request->session()->regenerate();
        $request->session()->put('admin_authenticated', true);

        return redirect()->intended(route('admin.dashboard'));
    }

    public function logout(Request $request)
    {
        $request->session()->forget('admin_authenticated');
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()
            ->route('admin.login')
            ->with('success', 'You have logged out successfully.');
    }
}
