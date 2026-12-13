import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/services/auth_fouten.dart';

void main() {
  test('onbekend account en verkeerd wachtwoord: dezelfde melding', () {
    for (final c in ['invalid-credential', 'wrong-password', 'user-not-found',
        'invalid-login-credentials']) {
      expect(authFoutVan(c), AuthFout.onjuist, reason: c);
    }
  });

  test('overige codes', () {
    expect(authFoutVan('invalid-email'), AuthFout.ongeldigAdres);
    expect(authFoutVan('too-many-requests'), AuthFout.teVaak);
    expect(authFoutVan('network-request-failed'), AuthFout.geenVerbinding);
    expect(authFoutVan('iets-nieuws'), AuthFout.overig);
  });

  test('adressen: kleine letters, Google herkennen', () {
    expect(schoonAdres('  Piet@Ziggo.NL '), 'piet@ziggo.nl');
    expect(isGoogleAdres('Jan@Gmail.com'), isTrue);
    expect(isGoogleAdres('jan@googlemail.com'), isTrue);
    expect(isGoogleAdres('jan@ziggo.nl'), isFalse);
    expect(lijktOpAdres('jan@ziggo.nl'), isTrue);
    expect(lijktOpAdres('jan@ziggo'), isFalse);
    expect(lijktOpAdres('jan ziggo.nl'), isFalse);
  });
}
