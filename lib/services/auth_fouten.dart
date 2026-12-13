// Firebase Auth-foutcodes → vaste meldingen (pure Dart, getest). Nooit de
// ruwe Firebase-tekst tonen. Onbekend account en verkeerd wachtwoord geven
// bewust dezelfde melding: niemand kan zo nagaan welke adressen bestaan.

enum AuthFout { onjuist, ongeldigAdres, teVaak, geenVerbinding, gebruikGoogle, overig }

AuthFout authFoutVan(String code) => switch (code) {
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'wrong-password' ||
      'user-not-found' ||
      'user-disabled' ||
      'missing-password' =>
        AuthFout.onjuist,
      'invalid-email' || 'missing-email' => AuthFout.ongeldigAdres,
      'too-many-requests' || 'quota-exceeded' => AuthFout.teVaak,
      'network-request-failed' => AuthFout.geenVerbinding,
      _ => AuthFout.overig,
    };

/// E-mailadressen altijd zonder spaties en in kleine letters.
String schoonAdres(String email) => email.trim().toLowerCase();

bool lijktOpAdres(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(schoonAdres(email));

/// Adressen die altijd een Google-account zijn: daar geen wachtwoord.
bool isGoogleAdres(String email) =>
    RegExp(r'@(gmail|googlemail)\.com$').hasMatch(schoonAdres(email));

/// Fout die de app zelf meldt (met een vaste tekst).
class AuthFoutMelding implements Exception {
  final AuthFout fout;
  const AuthFoutMelding(this.fout);
  @override
  String toString() => 'AuthFoutMelding($fout)';
}
