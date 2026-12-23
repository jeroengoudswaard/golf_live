import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/app_config.dart';
import 'package:golf_live/app_scope.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/services/geheugen_repo.dart';
import 'package:golf_live/services/sessie.dart';
import 'package:golf_live/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

const ikEmail = 'a@test.nl';

/// Groep g1 met leden a, b, c; a (ik) is beheerder.
GeheugenRepo widgetRepo() {
  final r = GeheugenRepo()..groepId = 'g1';
  r.groepenMap['g1'] = const Groep(id: 'g1', naam: 'Test');
  for (final id in ['a', 'b', 'c']) {
    r.ledenMap[id] = Lid(id: id, naam: id.toUpperCase(), handicapIndex: 18);
  }
  r.toegangen[ikEmail] = const Toegang(
      email: ikEmail, lidId: 'a', groepId: 'g1', beheerder: true, hoofdbeheerder: true);
  return r;
}

/// Ronde met a, b, c in flight 1; [ronde] aanpasbaar.
Ronde widgetRonde({String status = 'open', int inleg = 500}) => testRonde(
    [testSpeler('a'), testSpeler('b'), testSpeler('c')],
    status: status,
    inleg: inleg);

/// App met een startscherm ("START") en een knop die [scherm] opent.
Future<Sessie> startApp(WidgetTester tester, GeheugenRepo repo,
    WidgetBuilder scherm, {void Function(Object?)? resultaat}) async {
  SharedPreferences.setMockInitialValues({});
  final config = AppConfig();
  await config.laad();
  config.setTaal(TaalKeuze.nederlands);
  final sessie = Sessie(repo, ikEmail)..start();
  addTearDown(sessie.dispose);
  await tester.pumpWidget(MaterialApp(
    theme: bouwThema(false),
    builder: (context, child) => AppScope(
        config: config,
        sessie: sessie,
        donker: false,
        taal: config.taal,
        child: child!),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              final r = await Navigator.push<Object?>(
                  context, MaterialPageRoute(builder: scherm));
              resultaat?.call(r);
            },
            child: const Text('START'),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
  return sessie;
}

/// Een paar frames: streams uit de GeheugenRepo komen asynchroon binnen.
Future<void> frames(WidgetTester tester, [int n = 24]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
