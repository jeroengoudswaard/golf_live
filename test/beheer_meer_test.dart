import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/screens/beheer/banen_scherm.dart';
import 'package:golf_live/screens/meer_scherm.dart';

import 'helpers.dart';
import 'widget_helpers.dart';

void main() {
  Future<void> groot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('Meer: "Mijn handicap" bovenaan, Taal en Thema onderaan',
      (tester) async {
    await groot(tester);
    await startApp(tester, widgetRepo(), (_) => const MeerScherm());
    await tester.tap(find.text('START'));
    await frames(tester);

    final hc = tester.getTopLeft(find.text('Mijn handicap')).dy;
    final groep = tester.getTopLeft(find.text('Groep')).dy;
    final taal = tester.getTopLeft(find.text('Taal')).dy;
    final thema = tester.getTopLeft(find.text('Thema')).dy;
    final adres = tester.getTopLeft(find.text(ikEmail)).dy;
    expect(hc, lessThan(groep));
    expect(adres, lessThan(taal));
    expect(taal, lessThan(thema));
  });

  testWidgets('Baan: titel "Baan", tees onder Heren en Dames, par één keer',
      (tester) async {
    await groot(tester);
    final baan = Baan(id: 'b', naam: 'Golfclub Met Een Heel Lange Naam', holes: testHoles(), tees: const [
      Tee(kleur: 'geel', heren: true, r18: Rating(cr: 71.2, sr: 130, par: 72)),
      Tee(kleur: 'wit', heren: true, r18: Rating(cr: 73.0, sr: 135, par: 72)),
      Tee(kleur: 'rood', heren: false, r18: Rating(cr: 72.8, sr: 128, par: 72)),
    ]);
    await startApp(tester, widgetRepo(), (_) => BaanEditor(baan: baan));
    await tester.tap(find.text('START'));
    await frames(tester);

    expect(find.text('Baan'), findsOneWidget);
    expect(find.text('Golfclub Met Een Heel Lange Naam'), findsOneWidget);
    expect(find.text('Heren · Par 72'), findsOneWidget);
    expect(find.text('Dames · Par 72'), findsOneWidget);
    expect(find.text('Geel'), findsOneWidget);
    expect(find.text('Rood'), findsOneWidget);
    expect(find.text('CR 71.2 · SR 130'), findsOneWidget);
    // Compleet: geen melding.
    expect(find.text('Par en SI compleet'), findsNothing);
  });
}
