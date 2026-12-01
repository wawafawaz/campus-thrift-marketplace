import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/product/create_listing_screen.dart';
import 'screens/product/product_details_screen.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'screens/profile/notification_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'UniThrift',
      theme: ThemeData(primarySwatch: Colors.teal, fontFamily: 'Poppins'),
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const AccountStatusGuard(child: HomeScreen()),
        '/profile': (context) => const ProfileScreen(),
        '/createListing': (context) => const CreateListingScreen(),
        '/productDetails': (context) => const ProductDetailsScreen(),
        '/notifications': (context) => const NotificationScreen(),
      },
    );
  }
}

class AccountStatusGuard extends StatefulWidget {
  final Widget child;

  const AccountStatusGuard({super.key, required this.child});

  @override
  State<AccountStatusGuard> createState() => _AccountStatusGuardState();
}

class _AccountStatusGuardState extends State<AccountStatusGuard> {
  StreamSubscription<DatabaseEvent>? _statusSubscription;

  bool _restrictionHandled = false;

  @override
  void initState() {
    super.initState();
    _startStatusListener();
  }

  void _startStatusListener() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      debugPrint('STATUS LISTENER: No logged-in user.');
      return;
    }

    debugPrint('STATUS LISTENER: Starting for UID ${user.uid}');

    _statusSubscription = FirebaseDatabase.instance
        .ref('users/${user.uid}/status')
        .onValue
        .listen(
          (event) async {
            debugPrint('===== ACCOUNT STATUS LISTENER =====');
            debugPrint('Firebase status: ${event.snapshot.value}');

            if (!mounted || _restrictionHandled) return;

            final status = (event.snapshot.value ?? 'Active')
                .toString()
                .trim()
                .toLowerCase();

            debugPrint('Processed status: $status');

            if (status != 'suspended' && status != 'banned') {
              debugPrint('Account is active. Access allowed.');
              return;
            }

            debugPrint('Restriction detected. Signing out.');

            _restrictionHandled = true;

            String message;

            try {
              message =
                  await AuthService().checkAccountStatus(user) ??
                  'Your account is restricted. Please contact the administrator.';
            } catch (e) {
              debugPrint('Account verification error: $e');
              message =
                  'Unable to verify your account. Please contact the administrator.';
            }

            await FirebaseAuth.instance.signOut();

            if (!mounted) return;

            navigatorKey.currentState?.pushNamedAndRemoveUntil(
              '/login',
              (route) => false,
              arguments: message,
            );
          },
          onError: (error) {
            debugPrint('===== ACCOUNT STATUS LISTENER ERROR =====');
            debugPrint('$error');
          },
        );
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
