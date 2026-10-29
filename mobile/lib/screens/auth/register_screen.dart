
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  final DatabaseReference userRef =
  FirebaseDatabase.instance.ref('users');

  final DatabaseReference usernamesRef =
  FirebaseDatabase.instance.ref('usernames');

  bool isUniKLEmail(String email) {
    return email.endsWith('@s.unikl.edu.my');
  }

  bool isValidUsername(String username) {
    return RegExp(r'^[a-zA-Z0-9_.]{3,20}$').hasMatch(username);
  }

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  InputDecoration inputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(
        icon,
        color: Colors.grey.shade600,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFF4F46E5),
          width: 1.5,
        ),
      ),
    );
  }

  Future<void> register() async {
    final name = nameController.text.trim();

    final username = usernameController.text
        .trim()
        .replaceFirst(RegExp(r'^@'), '')
        .toLowerCase();

    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text;
    final confirm = confirmController.text;

    // Validate required fields.
    if (name.isEmpty ||
        username.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirm.isEmpty) {
      showMessage('Please fill in all fields.');
      return;
    }

    // Validate username format.
    if (!isValidUsername(username)) {
      showMessage(
        'Username must be 3-20 characters using letters, numbers, _ or .',
      );
      return;
    }

    // Validate UniKL email.
    if (!isUniKLEmail(email)) {
      showMessage('Only UniKL email allowed.');
      return;
    }

    // Validate password confirmation.
    if (password != confirm) {
      showMessage('Passwords do not match.');
      return;
    }

    setState(() => isLoading = true);

    UserCredential? userCredential;
    String? reservedUsername;
    bool profileSaved = false;

    try {
      // 1. Create the Firebase Authentication account.
      userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;

      if (user == null) {
        throw Exception('Unable to create account.');
      }

      final uid = user.uid;

      // 2. Reserve the username atomically.
      final usernameRef = usernamesRef.child(username);

      final transaction = await usernameRef.runTransaction(
            (currentData) {
          // Stop if another user already owns this username.
          if (currentData != null) {
            return Transaction.abort();
          }

          return Transaction.success(uid);
        },
        applyLocally: false,
      );

      if (!transaction.committed) {
        // The account was created, so remove it to avoid
        // leaving an orphaned Authentication account.
        await user.delete();

        showMessage(
          'Username already exists. Please choose another.',
        );
        return;
      }

      reservedUsername = username;

      // 3. Save the user's profile in Realtime Database.
      await userRef.child(uid).set({
        'uid': uid,
        'name': name,
        'username': username,
        'phone': '',
        'bio': '',
        'photo': '',
        'gender': '',
        'email': email,
      });

      profileSaved = true;

      if (!mounted) return;

      showMessage(
        'Account created successfully! Please log in.',
      );

      // 4. Sign out so the user can log in normally.
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'weak-password':
          message = 'Password is too weak.';
          break;
        case 'network-request-failed':
          message = 'Network error. Please check your connection.';
          break;
        case 'operation-not-allowed':
          message =
          'Email/password registration is not enabled in Firebase.';
          break;
        default:
          message = e.message ?? 'Registration failed.';
      }

      showMessage(message);
    } catch (e) {
      // Roll back the username reservation if the profile
      // was not successfully saved.
      if (reservedUsername != null && !profileSaved) {
        try {
          final uid = userCredential?.user?.uid;

          if (uid != null) {
            await usernamesRef
                .child(reservedUsername)
                .runTransaction((currentData) {
              if (currentData == uid) {
                return Transaction.success(null);
              }

              return Transaction.abort();
            });
          }
        } catch (_) {
          // Keep the original error for debugging.
        }
      }

      if (mounted) {
        showMessage('Registration failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                const Text(
                  'Create Account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  'Join UniThrift and start your campus marketplace journey.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),

                const SizedBox(height: 35),

                // FULL NAME
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: inputDecoration(
                    hintText: 'Full Name',
                    icon: Icons.person_outline,
                  ),
                ),

                const SizedBox(height: 16),

                // USERNAME
                TextField(
                  controller: usernameController,
                  autocorrect: false,
                  decoration: inputDecoration(
                    hintText: 'Username',
                    icon: Icons.alternate_email,
                  ),
                ),

                const SizedBox(height: 16),

                // STUDENT EMAIL
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: inputDecoration(
                    hintText: '@s.unikl.edu.my',
                    icon: Icons.email_outlined,
                  ),
                ),

                const SizedBox(height: 16),

                // PASSWORD
                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  decoration: inputDecoration(
                    hintText: 'Password',
                    icon: Icons.lock_outline,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // CONFIRM PASSWORD
                TextField(
                  controller: confirmController,
                  obscureText: obscureConfirmPassword,
                  decoration: inputDecoration(
                    hintText: 'Confirm Password',
                    icon: Icons.lock_outline,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureConfirmPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () {
                        setState(() {
                          obscureConfirmPassword =
                          !obscureConfirmPassword;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // CREATE ACCOUNT BUTTON
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Text(
                      'Create Account',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // GO TO LOGIN
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                      ),
                    ),
                    GestureDetector(
                      onTap: isLoading
                          ? null
                          : () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                            const LoginScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        'Login',
                        style: TextStyle(
                          color: Color(0xFF4F46E5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
