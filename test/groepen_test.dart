import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/services/geheugen_repo.dart';
import 'package:golf_live/services/sessie.dart';

const ik = 'ik@test.nl';

GeheugenRepo repoMet(List<(String, String)> groepen) {
  final r = GeheugenRepo();
  for (final (id, naam) in groepen) {
    r.groepenMap[id] = Groep(id: id, naam: naam);
    r.ledenIn(id)['l$id'] = Lid(id: 'l$id', naam: 'Ik', handicapIndex: 12.3);
    r.toegangIn(id)[ik] = Toegang(email: ik, lidId: 'l$id', groepId: id);
  }
  return r;
}

Future<void> wacht() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('één groep: die groep, zonder keuze', () async {
    final r = repoMet([('a', 'Vrijdag')]);
    final s = Sessie(r, ik)..start();
    await wacht();
    expect(s.groepId, 'a');
    expect(r.groepId, 'a');
    expect(s.isLid, isTrue);
    expect(s.lid?.id, 'la');
    s.dispose();
  });

  test('meer groepen: de laatst gebruikte op deze telefoon', () async {
    final r = repoMet([('a', 'Vrijdag'), ('b', 'Ierland')]);
    String? bewaard;
    final s = Sessie(r, ik,
        laatsteGroep: () async => 'a', onthoudGroep: (g) => bewaard = g)
      ..start();
    await wacht();
    expect(s.groepId, 'a');
    expect(bewaard, 'a');
    s.kiesGroep('b');
    await wacht();
    expect(s.groepId, 'b');
    expect(bewaard, 'b');
    expect(s.lid?.id, 'lb');
    s.dispose();
  });

  test('onbekende of verdwenen laatste groep: eerste op naam', () async {
    final r = repoMet([('a', 'Vrijdag'), ('b', 'Ierland')]);
    final s = Sessie(r, ik, laatsteGroep: () async => 'weg')..start();
    await wacht();
    expect(s.groepId, 'b'); // Ierland < Vrijdag
    expect(s.mijnGroepen.map((t) => t.groepId), ['b', 'a']);
    s.dispose();
  });

  test('geen groep: geen toegang', () async {
    final r = repoMet([]);
    final s = Sessie(r, ik)..start();
    await wacht();
    expect(s.geenToegang, isTrue);
    expect(s.isLid, isFalse);
    s.dispose();
  });

  test('nieuwe groep: jij als hoofdbeheerder en eerste lid, meteen erheen', () async {
    final r = repoMet([('a', 'Vrijdag')]);
    final s = Sessie(r, ik)..start();
    await wacht();
    await s.maakGroep('Toernooi');
    await wacht();
    final nieuw = s.groepId!;
    expect(nieuw, isNot('a'));
    expect(s.groepNaam, 'Toernooi');
    expect(s.hoofdbeheerder, isTrue);
    expect(s.leden.single.naam, 'Ik');
    expect(s.leden.single.handicapIndex, 12.3);
    expect(s.mijnGroepen.length, 2);
    // De oude groep is onveranderd.
    expect(r.ledenIn('a').length, 1);
    s.dispose();
  });
}
