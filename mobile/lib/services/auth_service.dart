import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  // REGISTER
  Future<User?> register(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      print("Register error: $e");
      return null;
    }
  }

  // LOGIN
  Future<User?> login(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      print("Login error: $e");
      return null;
    }
  }

  // CHECK ACCOUNT STATUS
  Future<String?> checkAccountStatus(User user) async {
    final snapshot = await _database.ref('users/${user.uid}').get();

    if (!snapshot.exists || snapshot.value is! Map) {
      return 'Your account profile could not be found. Please contact the administrator.';
    }

    final data = Map<String, dynamic>.from(snapshot.value as Map);

    // Existing accounts without a status are treated as Active.
    final status = (data['status'] ?? 'Active').toString().trim().toLowerCase();

    if (status == 'active') {
      return null;
    }

    if (status == 'suspended') {
      final reason = data['restriction_reason'] ?? 'Policy violation';
      final restrictedUntil = data['restricted_until'];

      if (restrictedUntil is num) {
        final expiry = DateTime.fromMillisecondsSinceEpoch(
          restrictedUntil.toInt(),
        );

        if (!DateTime.now().isBefore(expiry)) {
          return 'Your suspension period has expired. '
              'Please wait for account restoration or contact the administrator.';
        }

        final formattedDate =
            '${expiry.day.toString().padLeft(2, '0')}/'
            '${expiry.month.toString().padLeft(2, '0')}/'
            '${expiry.year}';

        return 'Your account is suspended until $formattedDate. '
            'Reason: $reason';
      }

      return 'Your account is suspended. Reason: $reason';
    }

    if (status == 'banned') {
      final reason = data['restriction_reason'] ?? 'Policy violation';

      return 'Your account has been permanently banned. Reason: $reason';
    }

    return 'Your account is not active. Please contact the administrator.';
  }

  // FORGOT PASSWORD
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim().toLowerCase(),
    );
  }

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
  }
}
