<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Login | UniThrift</title>

    <style>
        * {
            box-sizing: border-box;
        }

        body {
            margin: 0;
            min-height: 100vh;
            display: grid;
            place-items: center;
            padding: 24px;
            font-family: Inter, Arial, sans-serif;
            color: #252c2b;
            background: linear-gradient(135deg, #8be0cd, #e0f8f2);
        }

        .login-card {
            width: 100%;
            max-width: 430px;
            padding: 38px;
            background: #fff;
            border-radius: 14px;
            box-shadow: 0 18px 50px #248b7c25;
        }

        .brand {
            display: flex;
            align-items: center;
            gap: 13px;
            margin-bottom: 30px;
        }

        .brand-mark {
            width: 48px;
            height: 48px;
            display: grid;
            place-items: center;
            border-radius: 50% 50% 50% 12px;
            background: #72dfc8;
            color: #173c35;
            font-weight: 900;
            font-size: 18px;
        }

        h1 {
            margin: 0;
            font-size: 25px;
        }

        .subtitle {
            margin: 7px 0 28px;
            color: #7b8984;
            line-height: 1.5;
        }

        label {
            display: block;
            margin: 18px 0 8px;
            font-size: 13px;
            font-weight: 700;
        }

        input {
            width: 100%;
            padding: 13px;
            border: 1px solid #dce4e1;
            border-radius: 6px;
            outline: none;
        }

        input:focus {
            border-color: #38c8ae;
            box-shadow: 0 0 0 3px #72dfc822;
        }

        button {
            width: 100%;
            margin-top: 24px;
            padding: 14px;
            border: 0;
            border-radius: 6px;
            background: #72dfc8;
            color: #173c35;
            font-weight: 800;
            cursor: pointer;
        }

        button:hover {
            background: #5ad6bd;
        }

        .error {
            margin: 12px 0;
            padding: 12px;
            border-radius: 6px;
            background: #fff0ef;
            color: #a54643;
            font-size: 13px;
        }

        .success {
            margin-bottom: 14px;
            color: #2d8052;
            font-size: 13px;
        }

        .footer {
            margin-top: 24px;
            text-align: center;
            color: #8a9693;
            font-size: 12px;
        }
    </style>
</head>

<body>
    <main class="login-card">
        <div class="brand">
            <div class="brand-mark">UT</div>
            <div>
                <h1>UniThrift</h1>
                <div style="color:#7b8984;margin-top:5px;font-size:13px">
                    Campus Marketplace
                </div>
            </div>
        </div>

        <h2 style="font-size:20px;margin-bottom:8px">Admin Login</h2>
        <p class="subtitle">Sign in to access the management portal.</p>

        @if(session('success'))
            <div class="success">{{ session('success') }}</div>
        @endif

        @if(session('error'))
            <div class="error">{{ session('error') }}</div>
        @endif

        @if($errors->any())
            <div class="error">{{ $errors->first() }}</div>
        @endif

        <form method="POST" action="{{ url('/admin/login') }}">
            @csrf

            <label for="email">Admin Email</label>
            <input id="email" name="email" type="email" value="{{ old('email') }}" autocomplete="username" required
                autofocus>

            <label for="password">Password</label>
            <input id="password" name="password" type="password" autocomplete="current-password" required>

            <button type="submit">Sign In</button>
        </form>

        <div class="footer">
            UniThrift Admin Portal &copy; {{ date('Y') }}
        </div>
    </main>
</body>

</html>