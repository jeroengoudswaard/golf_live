// Firebase-configuratie voor project strokes-gained-91d78 (gedeeld met
// Strokes Gained en Gym Tracker). Web gebruikt de bestaande web-app; Android
// is geregistreerd als "golf_live (android)" (nl.goudswaard.golf_live).
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('Golf Live draait op web en Android.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBq1HmDItRKLC0etlTuPN3sypuz1nEW_jg',
    appId: '1:1005673927948:web:23039d7ed68a8b4a892529',
    messagingSenderId: '1005673927948',
    projectId: 'strokes-gained-91d78',
    authDomain: 'strokes-gained-91d78.firebaseapp.com',
    storageBucket: 'strokes-gained-91d78.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDNlWufMblOv7uBdD78mFar_y1QMGqcYmQ',
    appId: '1:1005673927948:android:c80c962a89c48480892529',
    messagingSenderId: '1005673927948',
    projectId: 'strokes-gained-91d78',
    storageBucket: 'strokes-gained-91d78.firebasestorage.app',
  );
}
