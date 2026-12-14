// Pathik's Firebase project (pathik-db6ee): the same database, sign-in and rules as the website.
// These are public client identifiers, not secrets; Firestore security rules protect the data.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => kIsWeb ? web : android;

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyAjPbTy92HDgi9eQt9lqv2XJXcq-fh0_20',
    appId: '1:818804528246:android:2824eabd6bf72fb152fb57',
    messagingSenderId: '818804528246',
    projectId: 'pathik-db6ee',
    storageBucket: 'pathik-db6ee.firebasestorage.app',
  );

  // The website's app registration, used by the Flutter web build (local preview).
  static const web = FirebaseOptions(
    apiKey: 'AIzaSyCSS0cfSdTNptc4_YOhqVoJSPh6IWClGC0',
    appId: '1:818804528246:web:d5613baf05cca1c052fb57',
    messagingSenderId: '818804528246',
    projectId: 'pathik-db6ee',
    authDomain: 'pathik-db6ee.firebaseapp.com',
    storageBucket: 'pathik-db6ee.firebasestorage.app',
  );

  /// OAuth "web client" of the project: Google sign-in on Android needs it to issue an ID token for Firebase.
  static const googleServerClientId = '818804528246-g0i5lh62toi74es4ddualvbl1a0rcj74.apps.googleusercontent.com';
}
