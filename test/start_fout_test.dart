import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/screens/start_fout_scherm.dart';

void main() {
  testWidgets('startfout: melding staat selecteerbaar op het scherm',
      (tester) async {
    await tester.pumpWidget(StartFoutApp(
        fout: StateError('IndexedDB: connection is closing'),
        stack: StackTrace.fromString('#0 main (main.dart:1)')));
    expect(find.byType(SelectableText), findsOneWidget);
    expect(find.textContaining('IndexedDB: connection is closing'), findsOneWidget);
    expect(find.textContaining('main.dart:1'), findsOneWidget);
    // Testomgeving: Engels.
    expect(find.text('Golf Live could not start'), findsOneWidget);
  });
}
