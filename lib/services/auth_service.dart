import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // user login/signup status check karta hai
  Stream<User?> get user => _auth.authStateChanges();

  // Email aur password se naya account banata hai
  Future<UserCredential> signUpWithEmail(String email, String password) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Email aur password se login karta hai
  Future<UserCredential> signInWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Google account se sign-in karta hai
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Pehle sign-out karo taki account picker hamesha dikhe
      await GoogleSignIn().signOut();
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return null;
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      return null;
    }
  }

  // Anonymous account banata hai (student ke liye)
  Future<UserCredential> signInAnonymously() async {
    return await _auth.signInAnonymously();
  }

  // Current user ka ID return karta hai
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  // User sign-out karta hai
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
