import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/app_versie.dart';

void main() {
  test('kAppVersie is gelijk aan version: in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(r'^version:\s*([0-9.]+)\+\d+\s*$', multiLine: true)
        .firstMatch(pubspec);
    expect(m, isNotNull, reason: 'geen "version: x.y.z+n" in pubspec.yaml');
    expect(kAppVersie, m!.group(1));
  });
}
