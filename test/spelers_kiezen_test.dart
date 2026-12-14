import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/screens/opzet/spelers_kiezen.dart';

import 'helpers.dart';
import 'widget_helpers.dart';

void main() {
  testWidgets('"Zelfde als vorige keer" kiest de spelers van de vorige ronde',
      (tester) async {
    final repo = widgetRepo();
    // Vorige ronde: a en c (b speelde niet mee).
    repo.rondesMap['r0'] = testRonde([testSpeler('a'), testSpeler('c')],
        status: 'klaar');
    await startApp(tester, repo, (_) => const SpelersKiezenScherm());
    await tester.tap(find.text('START'));
    await frames(tester);

    // Jij staat al aan.
    expect(find.textContaining('1 gekozen'), findsOneWidget);
    await tester.tap(find.text('Zelfde als vorige keer'));
    await tester.pump();
    expect(find.textContaining('2 gekozen'), findsOneWidget);
    // Al gelijk aan de vorige keer: knop weg.
    expect(find.text('Zelfde als vorige keer'), findsNothing);
  });

  testWidgets('geen vorige ronde: geen knop', (tester) async {
    await startApp(tester, widgetRepo(), (_) => const SpelersKiezenScherm());
    await tester.tap(find.text('START'));
    await frames(tester);
    expect(find.text('Zelfde als vorige keer'), findsNothing);
  });
}
