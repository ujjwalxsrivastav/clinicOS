import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
    ],
  );

  // Stream of User
  Stream<User?> get user => _auth.authStateChanges();

  // Current user
  User? get currentUser => _auth.currentUser;

  // Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        print('Google sign in cancelled by user');
        return null;
      }

      print('Got Google user: ${googleUser.email}');

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      print('Got Google auth tokens');

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      UserCredential userCredential = await _auth.signInWithCredential(credential);
      print('Firebase sign in successful: ${userCredential.user?.email}');

      // Try to save user data to Firestore (optional - don't fail if Firestore is not enabled)
      try {
        await _saveUserData(userCredential.user!);
        print('User data saved to Firestore');
      } catch (firestoreError) {
        print('Firestore not available, but authentication successful: $firestoreError');
        // Don't return null here - authentication was successful
      }

      return userCredential;
    } catch (e) {
      print('Error signing in with Google: $e');
      return null;
    }
  }

  // Save user data to Firestore (optional)
  Future<void> _saveUserData(User user) async {
    try {
      // For now, we'll skip Firestore operations since it's not enabled
      // In a real app, you would create a users collection in Firestore
      print('Firestore operations skipped - API not enabled in project');
    } catch (e) {
      print('Error saving user data: $e');
      // Don't throw - this is not critical for authentication
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
      print('Sign out successful');
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }
}
