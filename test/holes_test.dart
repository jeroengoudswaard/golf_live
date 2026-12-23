import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/screens/beheer/holes_scherm.dart';

import 'helpers.dart';
import 'widget_helpers.dart';

void main() {
  group('metSi', () {
    final vol = [for (var i = 1; i <= 18; i++) i];

    test('vrij nummer: alleen die hole', () {
      final l = [1, 2, 0, 4];
      expect(metSi(l, 2, 3), [1, 2, 3, 4]);
    });

    test('gebruikt nummer: de twee holes wisselen om', () {
      final uit = metSi(vol, 2, 7); // hole 3 krijgt 7, hole 7 krijgt 3
      expect(uit[2], 7);
      expect(uit[6], 3);
      expect(siCompleet(uit), isTrue);
      expect(vol[2], 3, reason: 'origineel blijft ongewijzigd');
    });

    test('lege hole kiest een gebruikt nummer: de andere wordt leeg', () {
      expect(metSi([1, 0, 3], 1, 3), [1, 3, 0]);
      expect(metSi<int?>([1, null, 3], 1, 3), [1, 3, null]);
    });

    test('zelfde nummer opnieuw: niets verandert', () {
      expect(metSi(vol, 4, 5), vol);
    });
  });

  testWidgets('alles ingevuld: tik op een gebruikt nummer wisselt om',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    Object? bewaard;
    await startApp(
        tester, widgetRepo(), (_) => HolesScherm(holes: testHoles()),
        resultaat: (r) => bewaard = r);
    await tester.tap(find.text('START'));
    await frames(tester);

    final opslaan = find.widgetWithText(FilledButton, 'Opslaan');
    expect(tester.widget<FilledButton>(opslaan).onPressed, isNotNull);

    await tester.tap(find.text('Hole 3'));
    await tester.pump();
    await tester.tap(find.descendant(
        of: find.byType(GridView), matching: find.text('7')));
    await tester.pump();

    expect(tester.widget<FilledButton>(opslaan).onPressed, isNotNull);
    await tester.tap(opslaan);
    await frames(tester);

    final holes = bewaard as List<BaanHole>;
    expect(holes[2].si, 7);
    expect(holes[6].si, 3);
    expect(siCompleet([for (final h in holes) h.si]), isTrue);
  });
}
