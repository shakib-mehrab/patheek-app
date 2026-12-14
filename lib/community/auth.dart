// Sign-in with the same Firebase Auth as the website, and the same users/{uid} document (see firestore.rules).
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/i18n.dart';
import '../firebase_options.dart';

final db = FirebaseFirestore.instance;

/// The parts of users/{uid} the app shows.
class Profile {
  final String uid, displayName, email, photoURL, role;
  final int points;
  final Map<String, int> stats;
  Profile.fromDoc(String id, Map<String, dynamic> d)
      : uid = id,
        displayName = (d['displayName'] as String?) ?? '',
        email = (d['email'] as String?) ?? '',
        photoURL = (d['photoURL'] as String?) ?? '',
        role = (d['role'] as String?) ?? 'user',
        points = (d['contributionPoints'] as num?)?.toInt() ?? 0,
        stats = {for (final e in ((d['stats'] as Map?) ?? {}).entries) '${e.key}': (e.value as num?)?.toInt() ?? 0};
}

class Auth {
  static final user = ValueNotifier<User?>(null);
  static final profile = ValueNotifier<Profile?>(null);
  static StreamSubscription? _profileSub;
  static bool _googleReady = false;

  static User? get me => user.value;
  static String get name => profile.value?.displayName.isNotEmpty == true ? profile.value!.displayName : (me?.displayName ?? tx('পথিক', 'Pathik user'));

  static void init() {
    FirebaseAuth.instance.authStateChanges().listen((u) {
      user.value = u;
      _profileSub?.cancel();
      profile.value = null;
      if (u != null) {
        _profileSub = db.doc('users/${u.uid}').snapshots().listen((s) {
          profile.value = s.exists ? Profile.fromDoc(s.id, s.data()!) : null;
        }, onError: (_) {});
      }
    });
  }

  static Future<void> signInWithGoogle() async {
    UserCredential cred;
    if (kIsWeb) {
      cred = await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
    } else {
      final g = GoogleSignIn.instance;
      if (!_googleReady) {
        await g.initialize(serverClientId: DefaultFirebaseOptions.googleServerClientId);
        _googleReady = true;
      }
      final account = await g.authenticate();
      final idToken = account.authentication.idToken;
      cred = await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
    }
    await _ensureUserDoc(cred.user!);
  }

  static Future<void> signInWithEmail(String email, String password) async {
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: password);
    await _ensureUserDoc(cred.user!);
  }

  static Future<void> signUpWithEmail(String name, String email, String password) async {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await cred.user!.updateDisplayName(name.trim());
    await _ensureUserDoc(cred.user!, displayName: name.trim());
  }

  static Future<void> resetPassword(String email) => FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());

  static Future<void> signOut() async {
    if (!kIsWeb && _googleReady) {
      try { await GoogleSignIn.instance.signOut(); } catch (_) {}
    }
    await FirebaseAuth.instance.signOut();
  }

  /// Same document the website creates (the rules only accept role 'user' and zero points on create).
  static Future<void> _ensureUserDoc(User u, {String? displayName}) async {
    final ref = db.doc('users/${u.uid}');
    final snap = await ref.get();
    final name = displayName ?? u.displayName ?? 'Anonymous';
    if (!snap.exists) {
      await ref.set({
        'uid': u.uid,
        'email': u.email ?? '',
        'displayName': name,
        'photoURL': u.photoURL ?? '',
        'role': 'user',
        'contributionPoints': 0,
        'stats': {'restaurantsSubmitted': 0, 'hotelsSubmitted': 0, 'marketsSubmitted': 0, 'travelGuidesCreated': 0, 'approvedSubmissions': 0},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else if (u.displayName != null && u.displayName!.isNotEmpty) {
      await ref.update({'displayName': u.displayName, 'photoURL': u.photoURL ?? '', 'updatedAt': FieldValue.serverTimestamp()});
    }
  }

  /// Friendly message for the common Firebase Auth errors.
  static String errorText(Object e) {
    final code = e is FirebaseAuthException ? e.code : (e is GoogleSignInException ? e.code.name : '');
    return switch (code) {
      'invalid-credential' || 'wrong-password' || 'user-not-found' || 'invalid-email' => tx('ইমেইল বা পাসওয়ার্ড ঠিক নেই।', 'Email or password is wrong.'),
      'email-already-in-use' => tx('এই ইমেইলে আগেই অ্যাকাউন্ট আছে। লগইন করুন।', 'There is already an account with this email. Log in instead.'),
      'weak-password' => tx('পাসওয়ার্ড অন্তত ৬ অক্ষরের দিন।', 'Use a password of at least 6 characters.'),
      'network-request-failed' => tx('ইন্টারনেট সংযোগ নেই।', 'No internet connection.'),
      'canceled' || 'popup-closed-by-user' => '',
      'too-many-requests' => tx('অনেকবার চেষ্টা হয়েছে, একটু পরে আবার চেষ্টা করুন।', 'Too many attempts, try again a bit later.'),
      _ => tx('লগইন হয়নি, আবার চেষ্টা করুন।', 'Couldn\'t sign in, please try again.') + (kDebugMode ? ' ($e)' : ''),
    };
  }
}
