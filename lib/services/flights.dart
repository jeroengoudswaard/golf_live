import 'dart:math';

/// Groottes van de flights: max 4, zo gelijk mogelijk (10 → 4, 3, 3).
List<int> flightGroottes(int spelers, {int max = 4}) {
  if (spelers <= 0) return const [];
  final n = (spelers + max - 1) ~/ max;
  final basis = spelers ~/ n;
  final rest = spelers % n;
  return [for (var i = 0; i < n; i++) basis + (i < rest ? 1 : 0)];
}

/// Willekeurige indeling in flights.
List<List<T>> husselFlights<T>(List<T> spelers, {Random? random}) {
  final lijst = List<T>.of(spelers)..shuffle(random ?? Random());
  final r = <List<T>>[];
  var i = 0;
  for (final g in flightGroottes(lijst.length)) {
    r.add(lijst.sublist(i, i + g));
    i += g;
  }
  return r;
}

/// Bestaande flights bijwerken na het aanpassen van de spelers: wie weg is
/// verdwijnt, nieuwe spelers komen in de kleinste flight (max 4, anders een
/// nieuwe flight). Lege flights vallen weg. De rest blijft waar hij stond.
List<List<T>> pasFlightsAan<T>(List<List<T>> flights, List<T> spelers, {int max = 4}) {
  final r = [
    for (final f in flights) [for (final x in f) if (spelers.contains(x)) x]
  ]..removeWhere((f) => f.isEmpty);
  final al = {for (final f in r) ...f};
  for (final x in spelers) {
    if (al.contains(x)) continue;
    r.sort((a, b) => a.length.compareTo(b.length));
    if (r.isNotEmpty && r.first.length < max) {
      r.first.add(x);
    } else {
      r.add([x]);
    }
    al.add(x);
  }
  // Volgorde: zoals ze stonden (eerste speler bepaalt de plek).
  final volgorde = [for (final f in flights) ...f];
  int plek(List<T> f) {
    final i = volgorde.indexOf(f.first);
    return i < 0 ? 1 << 30 : i;
  }
  r.sort((a, b) => plek(a).compareTo(plek(b)));
  return r;
}
