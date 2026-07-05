import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService({
    required FirebaseAuth auth,
    required GoogleSignIn googleSignIn,
    required FirebaseFirestore firestore,
  }) : _auth = auth,
       _googleSignIn = googleSignIn,
       _firestore = firestore;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  final FirebaseFirestore _firestore;
  Future<void>? _googleInit;

  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _upsertUserProfile(credential.user);
    return credential;
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      await credential.user?.updateDisplayName(name);
      await credential.user?.reload();
    }

    await _upsertUserProfile(credential.user);
    return credential;
  }

  Future<void> _ensureGoogleInitialized() {
    return _googleInit ??= _googleSignIn.initialize();
  }

  Future<UserCredential> signInWithGoogle() async {
    await _ensureGoogleInitialized();

    GoogleSignInAccount googleUser;
    try {
      googleUser = await _googleSignIn.authenticate();
    } on GoogleSignInException catch (error) {
      final code = error.code == GoogleSignInExceptionCode.canceled
          ? 'google_sign_in_canceled'
          : 'google_sign_in_failed';
      throw FirebaseAuthException(
        code: code,
        message: error.description ?? 'Google sign-in failed.',
      );
    }

    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing_id_token',
        message: 'Google sign-in failed to return an ID token.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await _auth.signInWithCredential(credential);
    await _upsertUserProfile(userCredential.user);
    return userCredential;
  }

  Future<void> _upsertUserProfile(User? user) async {
    if (user == null) {
      return;
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final userDoc = await userRef.get();

    final baseProfile = {
      'id': user.uid,
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'phone': user.phoneNumber,
      'profilePicture': user.photoURL,
      'fcmToken': null,
    };

    if (!userDoc.exists) {
      await userRef.set({
        ...baseProfile,
        'rating': 0.0,
        'reviewCount': 0,
        'favorites': const <String>[],
      });
      return;
    }

    await userRef.set(baseProfile, SetOptions(merge: true));
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _ensureGoogleInitialized();
    await _googleSignIn.signOut();
  }

  Future<void> deleteAccountAndListings() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'not_authenticated',
        message: 'Please sign in again to delete your account.',
      );
    }

    try {
      await _deleteUserChatRooms(user.uid);
      await _deleteUserListings(user.uid);
      await _deleteUserOwnedSubcollections(user.uid);
      await _firestore.collection('users').doc(user.uid).delete();
      
      // Delete the Firebase Auth user last
      await user.delete();
      
      await _ensureGoogleInitialized();
      await _googleSignIn.signOut();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw FirebaseAuthException(
          code: 'requires-recent-login',
          message: 'This operation is sensitive and requires recent authentication. Please log out and log back in to delete your account.',
        );
      }
      rethrow;
    }
  }

  Future<void> _deleteUserListings(String userId) async {
    final listingsSnapshot = await _firestore
        .collection('listings')
        .where('sellerId', isEqualTo: userId)
        .get();

    for (final doc in listingsSnapshot.docs) {
      // Delete the listing itself
      await doc.reference.delete();
      
      // Also delete the listing reference in the user's listings subcollection (if it exists)
      await _firestore.collection('users').doc(userId).collection('listings').doc(doc.id).delete();
    }
  }

  Future<void> _deleteUserChatRooms(String userId) async {
    // We must query specifically for rooms the user belongs to, 
    // otherwise Firestore rules will deny the 'list' operation.
    final buyerRooms = await _firestore
        .collection('chat_rooms')
        .where('buyerId', isEqualTo: userId)
        .get();
        
    final sellerRooms = await _firestore
        .collection('chat_rooms')
        .where('sellerId', isEqualTo: userId)
        .get();

    final allRooms = [...buyerRooms.docs, ...sellerRooms.docs];
    
    for (final doc in allRooms) {
      // Note: This only deletes the room document. 
      // Subcollections (messages) remain but are inaccessible without the room ID.
      if (doc.exists) {
        await doc.reference.delete();
      }
    }
  }

  Future<void> _deleteUserOwnedSubcollections(String userId) async {
    final favoritesSnapshot = await _firestore.collection('users').doc(userId).collection('favorites').get();
    for (final doc in favoritesSnapshot.docs) {
      await doc.reference.delete();
    }

    final notificationsSnapshot = await _firestore.collection('users').doc(userId).collection('notifications').get();
    for (final doc in notificationsSnapshot.docs) {
      await doc.reference.delete();
    }

    final userListingsSnapshot = await _firestore.collection('users').doc(userId).collection('listings').get();
    for (final doc in userListingsSnapshot.docs) {
      await doc.reference.delete();
    }
  }

}
