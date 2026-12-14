import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/l10n/app_strings.dart';

void main() {
  test('korte datum', () {
    const nl = AppStrings(AppTaal.nederlands);
    const en = AppStrings(AppTaal.engels);
    final jaar = DateTime.now().year;
    final dec = DateTime(jaar, 12, 14).millisecondsSinceEpoch;
    final mrt = DateTime(jaar, 3, 2).millisecondsSinceEpoch;
    expect(nl.datumKort(dec), '14 dec');
    expect(nl.datumKort(mrt), '2 mrt');
    expect(en.datumKort(dec), 'Dec 14');
    final oud = DateTime(jaar - 1, 5, 1).millisecondsSinceEpoch;
    expect(nl.datumKort(oud), '1 mei ${jaar - 1}');
  });

  test('teekleur met hoofdletter', () {
    const nl = AppStrings(AppTaal.nederlands);
    expect(nl.teeNaam('geel', true), 'Geel · Heren');
    expect(nl.kleurNaam(''), '');
  });

  test('PH met correctie', () {
    const nl = AppStrings(AppTaal.nederlands);
    expect(nl.phMet(6, 2), 'PH 6 (−2)');
    expect(nl.phMet(8, 0), 'PH 8');
  });
}
