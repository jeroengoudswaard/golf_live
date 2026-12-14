// Wie betaalt wie: zo min mogelijk betalingen (pure Dart).
//
// Verdeel de spelers met saldo ≠ 0 in zoveel mogelijk groepjes die op nul
// uitkomen; een groepje van k spelers kost k − 1 betalingen. Dynamisch
// programmeren over deelverzamelingen. Bij een groep van 30 hebben bijna
// alle verliezers hetzelfde saldo (− inleg); daarom rekent de DP niet over
// bitmasks van spelers (2^30) maar over aantallen per verschillend saldo
// (bv. 27 × −5 en 3 winnaars: 28 × 2 × 2 × 2 toestanden). Spelers met
// hetzelfde saldo zijn uitwisselbaar, dus het minimum blijft exact.

class Betaling {
  final String van;
  final String naar;
  final int bedrag; // centen
  const Betaling(this.van, this.naar, this.bedrag);
  @override
  String toString() => '$van → $naar: $bedrag';
}

const int _maxToestanden = 4000000;

/// Minimale lijst betalingen voor [saldo] (id → centen; som moet 0 zijn).
List<Betaling> verreken(Map<String, int> saldo) {
  final som = saldo.values.fold<int>(0, (a, b) => a + b);
  if (som != 0) {
    throw ArgumentError('Som van de saldi is $som, niet 0');
  }
  final ids = saldo.keys.where((k) => saldo[k] != 0).toList()..sort();
  if (ids.isEmpty) return const [];

  // Waarden en aantallen.
  final waarden = <int>[];
  final perWaarde = <int, List<String>>{};
  for (final id in ids) {
    final v = saldo[id]!;
    perWaarde.putIfAbsent(v, () {
      waarden.add(v);
      return [];
    }).add(id);
  }
  final m = waarden.length;
  final aantal = [for (final v in waarden) perWaarde[v]!.length];
  final radix = List<int>.filled(m, 1);
  var toestanden = 1;
  for (var i = 0; i < m; i++) {
    radix[i] = toestanden;
    toestanden *= aantal[i] + 1;
    if (toestanden > _maxToestanden) return _gretig(saldo, ids);
  }

  // dp[s] = max aantal nul-groepjes; somS[s] = som van de waarden in s.
  final dp = List<int>.filled(toestanden, 0);
  final somS = List<int>.filled(toestanden, 0);
  final cnt = List<int>.filled(m, 0);
  for (var s = 1; s < toestanden; s++) {
    // cnt = cijfers van s (oplopend tellen).
    for (var i = 0; i < m; i++) {
      if (cnt[i] < aantal[i]) {
        cnt[i]++;
        break;
      }
      cnt[i] = 0;
    }
    var beste = -1;
    var som0 = 0;
    for (var i = 0; i < m; i++) {
      if (cnt[i] == 0) continue;
      final vorige = s - radix[i];
      if (beste < 0) som0 = somS[vorige] + waarden[i];
      if (dp[vorige] > beste) beste = dp[vorige];
    }
    somS[s] = som0;
    dp[s] = beste + (som0 == 0 ? 1 : 0);
  }

  // Terugzoeken: volgorde van toevoegen; groepjes eindigen bij som 0.
  final volgorde = <int>[]; // waarde-indexen, achterstevoren
  var s = toestanden - 1;
  final c = List<int>.of(aantal);
  while (s != 0) {
    final doel = dp[s] - (somS[s] == 0 ? 1 : 0);
    for (var i = 0; i < m; i++) {
      if (c[i] == 0) continue;
      final vorige = s - radix[i];
      if (dp[vorige] == doel) {
        volgorde.add(i);
        c[i]--;
        s = vorige;
        break;
      }
    }
  }
  final vrij = {for (final v in waarden) v: List<String>.of(perWaarde[v]!)};
  final betalingen = <Betaling>[];
  var groep = <String>[];
  var lopend = 0;
  for (final i in volgorde.reversed) {
    final id = vrij[waarden[i]]!.removeAt(0);
    groep.add(id);
    lopend += waarden[i];
    if (lopend == 0) {
      betalingen.addAll(_vereffen({for (final g in groep) g: saldo[g]!}));
      groep = [];
    }
  }
  return betalingen;
}

/// Binnen één groepje (som 0): de grootste schuldenaar betaalt de grootste
/// ontvanger; hoogstens k − 1 betalingen.
List<Betaling> _vereffen(Map<String, int> groep) {
  final schuld = [
    for (final e in groep.entries)
      if (e.value < 0) [e.key, -e.value]
  ];
  final tegoed = [
    for (final e in groep.entries)
      if (e.value > 0) [e.key, e.value]
  ];
  int vergelijk(List a, List b) {
    final c = (b[1] as int).compareTo(a[1] as int);
    return c != 0 ? c : (a[0] as String).compareTo(b[0] as String);
  }

  schuld.sort(vergelijk);
  tegoed.sort(vergelijk);
  final r = <Betaling>[];
  var i = 0, j = 0;
  while (i < schuld.length && j < tegoed.length) {
    final b = (schuld[i][1] as int) < (tegoed[j][1] as int)
        ? schuld[i][1] as int
        : tegoed[j][1] as int;
    r.add(Betaling(schuld[i][0] as String, tegoed[j][0] as String, b));
    schuld[i][1] = (schuld[i][1] as int) - b;
    tegoed[j][1] = (tegoed[j][1] as int) - b;
    if (schuld[i][1] == 0) i++;
    if (tegoed[j][1] == 0) j++;
  }
  return r;
}

/// Noodroute bij heel veel verschillende saldi: één groep, gretig.
List<Betaling> _gretig(Map<String, int> saldo, List<String> ids) =>
    _vereffen({for (final id in ids) id: saldo[id]!});

/// Voor de sheet "Wie betaalt wie": eerst jouw betalingen (die jij doet of
/// krijgt), daarna die van anderen per ontvanger, grootste ontvanger eerst.
/// Elke betaling staat precies één keer.
({List<Betaling> mijn, List<(String, List<Betaling>)> anderen}) splitsBetalingen(
    List<Betaling> betalingen, String? ik) {
  final mijn = [
    for (final b in betalingen)
      if (b.van == ik || b.naar == ik) b
  ]..sort((a, b) {
      // Eerst wat jij betaalt, dan wat jij krijgt.
      final c = (a.van == ik ? 0 : 1).compareTo(b.van == ik ? 0 : 1);
      return c != 0 ? c : b.bedrag.compareTo(a.bedrag);
    });
  final perOntvanger = <String, List<Betaling>>{};
  for (final b in betalingen) {
    if (b.van == ik || b.naar == ik) continue;
    perOntvanger.putIfAbsent(b.naar, () => []).add(b);
  }
  int som(String x) => perOntvanger[x]!.fold(0, (t, b) => t + b.bedrag);
  final ontvangers = perOntvanger.keys.toList()
    ..sort((a, b) {
      final c = som(b).compareTo(som(a));
      return c != 0 ? c : a.compareTo(b);
    });
  return (
    mijn: mijn,
    anderen: [for (final o in ontvangers) (o, perOntvanger[o]!)],
  );
}
