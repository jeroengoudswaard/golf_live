// AuthService — inloggen met Google (zelfde aanpak als Gym Tracker).
//
// Web gebruikt de popup van Firebase; Android haalt via google_sign_in (v7)
// een ID-token op en geeft dat aan Firebase. Firebase onthoudt de sessie,
// dus de app weet bij de volgende start wie je bent.
//
// Met --dart-define=EMULATOR=true praat de app met de lokale Firebase
// emulators en kun je inloggen met een willekeurig e-mailadres (testen).
import 'package:flutter/foundation.dart'
    show kIsWeb, debugPrint, defaultTargetPlatform, TargetPlatform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as gsi;

const bool kEmulator = bool.fromEnvironment('EMULATOR');
const bool kDemo = bool.fromEnvironment('DEMO');

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  /// OAuth-client van type 3 (web) van het Firebase-project; nodig als
  /// serverClientId op Android. Niet geheim.
  static const _androidServerClientId =
      '1005673927948-j757a2js01ruameonek6mpmairran0jr.apps.googleusercontent.com';

  FirebaseAuth get _auth => FirebaseAuth.instance;

  User? get gebruiker => _auth.currentUser;
  Stream<User?> get wijzigingen => _auth.authStateChanges();

  bool _gsiKlaar = false;
  Future<void> _zorgVoorGsi() async {
    if (_gsiKlaar) return;
    await gsi.GoogleSignIn.instance
        .initialize(serverClientId: _androidServerClientId);
    _gsiKlaar = true;
  }

  /// Inloggen met Google. Weggedrukte keuzelijst = stil terug.
  Future<void> meldAan() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(
          GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}));
      return;
    }
    await _zorgVoorGsi();
    final gsi.GoogleSignInAccount account;
    try {
      account = await gsi.GoogleSignIn.instance.authenticate();
    } on gsi.GoogleSignInException catch (e) {
      if (e.code == gsi.GoogleSignInExceptionCode.canceled) return;
      rethrow;
    }
    final idToken = account.authentication.idToken;
    await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken));
  }

  /// Alleen tegen de emulator: inloggen als een Google-account met dit adres.
  Future<void> meldAanTest(String email, String naam) async {
    if (!kEmulator) return;
    final token = '{"sub":"${email.hashCode.abs()}","email":"$email",'
        '"email_verified":true,"name":"$naam"}';
    await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: token));
  }

  Future<void> meldAf() async {
    await _auth.signOut();
    if (_isAndroid) {
      try {
        await _zorgVoorGsi();
        await gsi.GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('AuthService.meldAf: $e');
      }
    }
  }

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
}
