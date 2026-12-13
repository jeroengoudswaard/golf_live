import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/services/flights.dart';
import 'package:golf_live/services/ronde_bouwer.dart';
import 'package:golf_live/services/stand.dart';

import 'helpers.dart';

const _baan = Baan(id: 'b', naam: 'Baan', holes: [], tees: [
  Tee(kleur: 'geel', heren: true, r18: Rating(cr: 72.2, sr: 132, par: 72)),
  Tee(kleur: 'rood', heren: true, r18: Rating(cr: 67.3, sr: 109, par: 72)),
  Tee(kleur: 'rood', heren: false, r18: Rating(cr: 73.2, sr: 133, par: 72)),
]);

const _jan = Lid(id: 'jan', naam: 'Jan', handicapIndex: 18.4);
const _piet = Lid(id: 'piet', naam: 'Piet', handicapIndex: 10, standaardTee: 'rood');
const _anne = Lid(
    id: 'anne', naam: 'Anne', handicapIndex: 22.1, geslacht: 'v', standaardTee: 'rood');

void main() {
  group('tees', () {
    test('groepstee: meest gekozen kleur, heren zolang er een heer meedoet', () {
      expect(groepsTee([_jan, _piet, _anne], _baan), const TeeKeuze('rood', true));
      expect(groepsTee([_jan], _baan), const TeeKeuze('geel', true));
      expect(groepsTee([_anne], _baan), const TeeKeuze('rood', false));
    });

    test('ander geslacht bij één tee wordt gemeld', () {
      final namen = anderGeslacht([_jan, _anne], const TeeKeuze('geel', true));
      expect(namen.map((l) => l.id), ['anne']);
    });

    test('één tee: iedereen dezelfde rating', () {
      final o = RondeOpzet()..eenTee = const TeeKeuze('geel', true);
      final a = bouwSpeler(_anne, _baan, o, 100, flight: 1);
      expect(a.tee, 'geel');
      expect(a.cr, 72.2);
      expect(a.geslacht, 'm'); // heren-par en -SI
    });

    test('verschillende tees: eigen tee en geslacht, keuze per speler wint', () {
      final o = RondeOpzet()..verschillendeTees = true;
      final a = bouwSpeler(_anne, _baan, o, 100, flight: 1);
      expect((a.tee, a.cr, a.geslacht), ('rood', 73.2, 'v'));
      o.perSpeler['jan'] = const TeeKeuze('rood', true);
      expect(bouwSpeler(_jan, _baan, o, 100, flight: 1).cr, 67.3);
    });

    test('onbekende standaardtee valt terug op een tee van hetzelfde geslacht', () {
      const lid = Lid(id: 'x', naam: 'X', handicapIndex: 5, standaardTee: 'paars');
      expect(standaardTee(lid, _baan), const TeeKeuze('geel', true));
    });

    test('flightEmails per flight', () {
      final o = RondeOpzet()
        ..baanId = 'b'
        ..flights = [
          ['jan', 'anne'],
          ['piet'],
        ];
      final (r, scores) = bouwRonde(
        id: 'r',
        datum: 0,
        maker: 'jan@x.nl',
        opzet: o,
        leden: {for (final l in [_jan, _piet, _anne]) l.id: l},
        baan: _baan,
        allowance: 95,
        emailsVan: (id) => ['$id@x.nl'],
      );
      expect(r.spelers.length, 3);
      final anne = scores.firstWhere((s) => s.lidId == 'anne');
      expect(anne.flightEmails, unorderedEquals(['jan@x.nl', 'anne@x.nl']));
      expect(scores.firstWhere((s) => s.lidId == 'piet').flightEmails, ['piet@x.nl']);
    });
  });

  test('geen uitleg bij gelijke stand van spelers zonder gespeelde holes', () {
    final r = testRonde([testSpeler('a', ph: 10), testSpeler('b', ph: 20), testSpeler('c')]);
    final stand = berekenStand(r, {
      'a': vol('a', 4, holes: []),
      'b': vol('b', 4, holes: []),
      'c': vol('c', 4, holes: [1]),
    });
    expect(stand.uitleg, isEmpty);
  });

  group('ronde aanpassen', () {
    test('flights blijven staan; weg eruit, nieuw in de kleinste flight', () {
      final f = pasFlightsAan([
        ['a', 'b', 'c', 'd'],
        ['e', 'f', 'g'],
      ], ['a', 'b', 'd', 'e', 'f', 'g', 'x', 'y']);
      expect(f, [
        ['a', 'b', 'd', 'x'],
        ['e', 'f', 'g', 'y'],
      ]);
    });

    test('alles vol: nieuwe flight; lege flight valt weg', () {
      final f = pasFlightsAan([
        ['a', 'b', 'c', 'd'],
        ['e'],
      ], ['a', 'b', 'c', 'd', 'z']);
      expect(f, [
        ['a', 'b', 'c', 'd'],
        ['z'],
      ]);
    });

    test('opzet uit een ronde houdt flights, tees en instellingen', () {
      final r = testRonde([
        testSpeler('a', flight: 2),
        testSpeler('b', flight: 1),
        testSpeler('c', flight: 2, g: 'v'),
      ], inleg: 300);
      final o = RondeOpzet.uitRonde(r);
      expect(o.flights, [
        ['b'],
        ['a', 'c'],
      ]);
      expect(o.inleg, 300);
      expect(o.teesVastAan, isTrue); // geel heren en geel dames
      expect(o.perSpeler['c'], const TeeKeuze('geel', false));
    });
  });
}
