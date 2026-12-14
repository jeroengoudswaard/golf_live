import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/screens/ronde/ronde_scherm.dart';

import 'widget_helpers.dart';

void main() {
  testWidgets('terugpijl in Invoeren, Leaderboard en Meer gaat naar start',
      (tester) async {
    final repo = widgetRepo();
    repo.rondesMap['r1'] = widgetRonde();
    repo.scoresMap['r1'] = {};
    await startApp(tester, repo, (_) => const RondeScherm(rondeId: 'r1'));

    for (final tab in ['Invoeren', 'Leaderboard', 'Meer']) {
      await tester.tap(find.text('START'));
      await frames(tester);
      expect(find.text('START').hitTestable(), findsNothing);
      if (tab != 'Invoeren') {
        await tester.tap(find.descendant(
            of: find.byType(NavigationBar), matching: find.text(tab)));
        await frames(tester);
      }
      // Alleen de zichtbare tab telt (IndexedStack bouwt ze allemaal).
      final terug = find.byTooltip('Terug').hitTestable();
      expect(terug, findsOneWidget, reason: tab);
      await tester.tap(terug);
      await frames(tester);
      expect(find.text('START').hitTestable(), findsOneWidget, reason: tab);
    }
  });

  testWidgets('afgesloten ronde: hoofdknop "Klaar" naar start', (tester) async {
    final repo = widgetRepo();
    // Zonder inleg: geen popup "Wie betaalt wie".
    repo.rondesMap['r1'] = widgetRonde(status: 'klaar', inleg: 0);
    repo.scoresMap['r1'] = {};
    await startApp(tester, repo, (_) => const RondeScherm(rondeId: 'r1'));
    await tester.tap(find.text('START'));
    await frames(tester);

    expect(find.byTooltip('Terug').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Klaar'));
    await frames(tester);
    expect(find.text('START').hitTestable(), findsOneWidget);
  });

  testWidgets('open ronde: geen "Klaar"', (tester) async {
    final repo = widgetRepo();
    repo.rondesMap['r1'] = widgetRonde();
    repo.scoresMap['r1'] = {};
    await startApp(tester, repo,
        (_) => const RondeScherm(rondeId: 'r1', startOpLeaderboard: true));
    await tester.tap(find.text('START'));
    await frames(tester);
    expect(find.text('Klaar'), findsNothing);
    // Nog niemand een score: namen en "Nog geen scores", geen E.
    expect(find.text('Nog geen scores'), findsOneWidget);
    expect(find.text('E'), findsNothing);
    expect(find.text('b'), findsOneWidget);
  });
}
