// AuthService — inloggen met Google (zelfde aanpak als Gym Tracker), of
// met e-mail en wachtwoord voor adressen die geen Google-account zijn.
//
// Wachtwoord: "Eerste keer of wachtwoord kwijt?" maakt zo nodig het account
// aan (met een willekeurig wachtwoord dat niemand kent), logt meteen uit en
// laat Firebase een mail sturen met een link om een wachtwoord te kiezen.
// Alleen een bevestigd adres krijgt toegang (app én rules).
//
// Web gebruikt de popup van Firebase; Android haalt via google_sign_in (v7)
// een ID-token op en geeft dat aan Firebase. Firebase onthoudt de sessie,
// dus de app weet bij de volgende start wie je bent.
//
// Met --dart-define=EMULATOR=true praat de app met de lokale Firebase
// emulators en kun je inloggen met een willekeurig e-mailadres (testen).
import 'dart:math';

import 'package:flutter/foundation.dart'
    show ValueNotifier, kIsWeb, debugPrint, defaultTargetPlatform, TargetPlatform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as gsi;

import 'auth_fouten.dart';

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

  /// Melding voor het inlogscherm (bv. geen toegang), na het uitloggen.
  final melding = ValueNotifier<String?>(null);

  /// Firebase-fout → vaste melding; de rest ongewijzigd doorgeven.
  Future<T> _vertaal<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      debugPrint('Auth: ${e.code}');
      throw AuthFoutMelding(authFoutVan(e.code));
    }
  }

  void _controleerAdres(String email) {
    if (!lijktOpAdres(email)) throw const AuthFoutMelding(AuthFout.ongeldigAdres);
    if (isGoogleAdres(email)) throw const AuthFoutMelding(AuthFout.gebruikGoogle);
  }

  /// Inloggen met e-mail en wachtwoord. Is het adres (nog) niet bevestigd,
  /// dan gaat er een bevestigingsmail uit en volgt uitloggen; geeft false.
  Future<bool> meldAanMetWachtwoord(String email, String wachtwoord) async {
    final e = schoonAdres(email);
    _controleerAdres(e);
    final cred = await _vertaal(
        () => _auth.signInWithEmailAndPassword(email: e, password: wachtwoord));
    final u = cred.user;
    if (u != null && !u.emailVerified) {
      await _vertaal(() => u.sendEmailVerification());
      await _auth.signOut();
      return false;
    }
    return true;
  }

  /// Eerste keer of wachtwoord kwijt: account zo nodig aanmaken, dan een mail
  /// met een link om een wachtwoord te kiezen. Altijd dezelfde uitkomst voor
  /// de gebruiker, of het adres nu bestond of niet.
  Future<void> stuurWachtwoordMail(String email) async {
    final e = schoonAdres(email);
    _controleerAdres(e);
    try {
      await _auth.createUserWithEmailAndPassword(email: e, password: _willekeurig());
      await _auth.signOut();
    } on FirebaseAuthException catch (x) {
      if (x.code != 'email-already-in-use') {
        debugPrint('Auth: ${x.code}');
        throw AuthFoutMelding(authFoutVan(x.code));
      }
    }
    await _vertaal(() => _auth.sendPasswordResetEmail(email: e));
  }

  static String _willekeurig() {
    const tekens =
        'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#%&*-_';
    final r = Random.secure();
    return List.generate(32, (_) => tekens[r.nextInt(tekens.length)]).join();
  }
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
