// Modellen met handgeschreven toJson/fromJson (geen codegeneratie).
// Geen Firestore-types hier: de repository vertaalt.

int _int(Object? v, [int standaard = 0]) =>
    v is num ? v.toInt() : int.tryParse('$v') ?? standaard;
double _dbl(Object? v, [double standaard = 0]) =>
    v is num ? v.toDouble() : double.tryParse('$v') ?? standaard;
Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.map((k, w) => MapEntry('$k', w)) : <String, dynamic>{};
List<dynamic> _lijst(Object? v) => v is List ? v : const [];

/// golfGroepen/{groepId}: een golfgroep met eigen leden, rondes en
/// instellingen. De banenbibliotheek is gedeeld.
class Groep {
  final String id;
  final String naam;
  const Groep({required this.id, required this.naam});
}

/// golfGroepen/{groepId}/toegang/{email}: wie lid is van die groep.
class Toegang {
  final String email;
  final String lidId;
  final bool beheerder;

  /// Uit het pad: de groep waar deze toegang bij hoort.
  final String groepId;

  /// Alleen de hoofdbeheerder van de groep (wie hem maakte) maakt anderen
  /// beheerder of haalt dat weg.
  final bool hoofdbeheerder;
  const Toegang(
      {required this.email,
      required this.lidId,
      this.groepId = '',
      this.beheerder = false,
      this.hoofdbeheerder = false});

  /// `email` staat ook als veld in het document: daarop zoekt de app de
  /// groepen van een gebruiker (collection group query).
  Map<String, dynamic> toJson() => {
        'email': email,
        'lidId': lidId,
        'beheerder': beheerder,
        if (hoofdbeheerder) 'hoofdbeheerder': true,
      };
  factory Toegang.fromJson(String email, Map<String, dynamic> j,
          {String groepId = ''}) =>
      Toegang(
          email: email,
          groepId: groepId,
          lidId: '${j['lidId'] ?? ''}',
          beheerder: j['beheerder'] == true || j['hoofdbeheerder'] == true,
          hoofdbeheerder: j['hoofdbeheerder'] == true);
}

/// golfGroepen/{groepId}/leden/{lidId}.
class Lid {
  final String id;
  final String naam;
  final double handicapIndex;
  final String geslacht; // 'm' of 'v'
  final String standaardTee;
  const Lid({
    required this.id,
    required this.naam,
    required this.handicapIndex,
    this.geslacht = 'm',
    this.standaardTee = 'geel',
  });

  bool get dame => geslacht == 'v';

  Lid copyWith(
          {String? naam,
          double? handicapIndex,
          String? geslacht,
          String? standaardTee}) =>
      Lid(
        id: id,
        naam: naam ?? this.naam,
        handicapIndex: handicapIndex ?? this.handicapIndex,
        geslacht: geslacht ?? this.geslacht,
        standaardTee: standaardTee ?? this.standaardTee,
      );

  Map<String, dynamic> toJson() => {
        'naam': naam,
        'handicapIndex': handicapIndex,
        'geslacht': geslacht,
        'standaardTee': standaardTee,
      };
  factory Lid.fromJson(String id, Map<String, dynamic> j) => Lid(
        id: id,
        naam: '${j['naam'] ?? ''}',
        handicapIndex: _dbl(j['handicapIndex']),
        geslacht: j['geslacht'] == 'v' ? 'v' : 'm',
        standaardTee: '${j['standaardTee'] ?? 'geel'}',
      );
}

class Rating {
  final double cr;
  final int sr;
  final int par;
  const Rating({required this.cr, required this.sr, required this.par});
  Map<String, dynamic> toJson() => {'cr': cr, 'sr': sr, 'par': par};
  factory Rating.fromJson(Map<String, dynamic> j) =>
      Rating(cr: _dbl(j['cr']), sr: _int(j['sr'], 113), par: _int(j['par'], 72));
}

class Tee {
  final String kleur;
  final bool heren;
  final Rating r18;
  final Rating? voor9;
  final Rating? achter9;
  const Tee({
    required this.kleur,
    required this.heren,
    required this.r18,
    this.voor9,
    this.achter9,
  });

  Map<String, dynamic> toJson() => {
        'kleur': kleur,
        'heren': heren,
        ...r18.toJson(),
        if (voor9 != null) 'voor9': voor9!.toJson(),
        if (achter9 != null) 'achter9': achter9!.toJson(),
      };
  factory Tee.fromJson(Map<String, dynamic> j) => Tee(
        kleur: '${j['kleur'] ?? ''}',
        heren: j['heren'] != false,
        r18: Rating.fromJson(j),
        voor9: j['voor9'] is Map ? Rating.fromJson(_map(j['voor9'])) : null,
        achter9:
            j['achter9'] is Map ? Rating.fromJson(_map(j['achter9'])) : null,
      );
}

class BaanHole {
  final int nr;
  final int par;
  final int si; // 0 = nog niet ingevuld
  final int? parDames;
  final int? siDames;
  const BaanHole(
      {required this.nr,
      required this.par,
      required this.si,
      this.parDames,
      this.siDames});

  int parVoor(bool dame) => dame ? (parDames ?? par) : par;
  int siVoor(bool dame) => dame ? (siDames ?? si) : si;

  Map<String, dynamic> toJson() => {
        'nr': nr,
        'par': par,
        'si': si,
        if (parDames != null) 'parDames': parDames,
        if (siDames != null) 'siDames': siDames,
      };
  factory BaanHole.fromJson(Map<String, dynamic> j) => BaanHole(
        nr: _int(j['nr']),
        par: _int(j['par'], 4),
        si: _int(j['si']),
        parDames: j['parDames'] == null ? null : _int(j['parDames']),
        siDames: j['siDames'] == null ? null : _int(j['siDames']),
      );
}

/// Klopt de SI-reeks: 18 holes en elk nummer 1–18 precies één keer.
bool siCompleet(List<int> si) =>
    si.length == 18 && si.toSet().length == 18 && si.every((s) => s >= 1 && s <= 18);

/// Hole [i] krijgt SI [si]. Had een andere hole dat nummer al, dan krijgt
/// die de oude waarde van hole [i] (de twee wisselen om; was hole [i] nog
/// leeg, dan wordt de andere leeg).
List<T> metSi<T extends int?>(List<T> lijst, int i, T si) {
  final uit = [...lijst];
  final j = uit.indexOf(si);
  if (j >= 0 && j != i) uit[j] = uit[i];
  uit[i] = si;
  return uit;
}

/// golfBanen/{baanId}.
class Baan {
  final String id;
  final String naam;
  final List<BaanHole> holes;
  final List<Tee> tees;
  const Baan(
      {required this.id,
      required this.naam,
      required this.holes,
      required this.tees});

  /// Kan een ronde starten: 18 holes met par en een volledige SI (heren, en
  /// dames als die zijn ingevuld).
  bool get compleet {
    if (holes.length != 18) return false;
    if (!siCompleet([for (final h in holes) h.si])) return false;
    final dames = [for (final h in holes) h.siDames];
    if (dames.any((s) => s != null) &&
        !siCompleet([for (final h in holes) h.siVoor(true)])) {
      return false;
    }
    return true;
  }

  List<String> get teeKleuren {
    final r = <String>[];
    for (final t in tees) {
      if (!r.contains(t.kleur)) r.add(t.kleur);
    }
    return r;
  }

  /// Tee voor kleur en geslacht; valt terug op de andere sekse en daarna op
  /// de eerste tee.
  Tee? teeVoor(String kleur, bool dame) {
    Tee? zoek(bool heren) {
      for (final t in tees) {
        if (t.kleur == kleur && t.heren == heren) return t;
      }
      return null;
    }

    return zoek(!dame) ?? zoek(dame) ?? (tees.isEmpty ? null : tees.first);
  }

  Baan copyWith({String? naam, List<BaanHole>? holes, List<Tee>? tees}) => Baan(
      id: id,
      naam: naam ?? this.naam,
      holes: holes ?? this.holes,
      tees: tees ?? this.tees);

  Map<String, dynamic> toJson() => {
        'naam': naam,
        'holes': [for (final h in holes) h.toJson()],
        'tees': [for (final t in tees) t.toJson()],
      };
  factory Baan.fromJson(String id, Map<String, dynamic> j) => Baan(
        id: id,
        naam: '${j['naam'] ?? ''}',
        holes: [for (final h in _lijst(j['holes'])) BaanHole.fromJson(_map(h))]
          ..sort((a, b) => a.nr.compareTo(b.nr)),
        tees: [for (final t in _lijst(j['tees'])) Tee.fromJson(_map(t))],
      );
}

/// golfGroepen/{groepId}/instellingen/groep.
class Instellingen {
  final int allowance; // 95 of 100
  const Instellingen({this.allowance = 95});
  Map<String, dynamic> toJson() => {'allowance': allowance};
  factory Instellingen.fromJson(Map<String, dynamic> j) =>
      Instellingen(allowance: _int(j['allowance'], 95) == 100 ? 100 : 95);
}

enum HolesKeuze {
  voor9('voor9'),
  achter9('achter9'),
  h18('18');

  final String code;
  const HolesKeuze(this.code);
  static HolesKeuze van(Object? c) =>
      values.firstWhere((v) => v.code == '$c', orElse: () => h18);

  List<int> get nummers => switch (this) {
        voor9 => [for (var i = 1; i <= 9; i++) i],
        achter9 => [for (var i = 10; i <= 18; i++) i],
        h18 => [for (var i = 1; i <= 18; i++) i],
      };
  int get aantal => this == h18 ? 18 : 9;
}

enum Vorm { stableford, strokeplay }

enum MaxScore { whs, geen }

T _enum<T extends Enum>(List<T> waarden, Object? naam, T standaard) =>
    waarden.firstWhere((v) => v.name == '$naam', orElse: () => standaard);

/// Speler in een ronde: alles gekopieerd bij het aanmaken.
class RondeSpeler {
  final String lidId;
  final String naam;
  final double hi;
  final String tee;
  final double cr;
  final int sr;
  final int par;
  final int ph;
  final int flight;
  final String geslacht;

  /// 9 holes zonder eigen rating: CR en par gehalveerd (benadering).
  final bool benadering;

  const RondeSpeler({
    required this.lidId,
    required this.naam,
    required this.hi,
    required this.tee,
    required this.cr,
    required this.sr,
    required this.par,
    required this.ph,
    required this.flight,
    this.geslacht = 'm',
    this.benadering = false,
  });

  bool get dame => geslacht == 'v';

  RondeSpeler copyWith({int? flight}) => RondeSpeler(
        lidId: lidId,
        naam: naam,
        hi: hi,
        tee: tee,
        cr: cr,
        sr: sr,
        par: par,
        ph: ph,
        flight: flight ?? this.flight,
        geslacht: geslacht,
        benadering: benadering,
      );

  Map<String, dynamic> toJson() => {
        'naam': naam,
        'hi': hi,
        'tee': tee,
        'cr': cr,
        'sr': sr,
        'par': par,
        'ph': ph,
        'flight': flight,
        'geslacht': geslacht,
        if (benadering) 'benadering': true,
      };
  factory RondeSpeler.fromJson(String lidId, Map<String, dynamic> j) =>
      RondeSpeler(
        lidId: lidId,
        naam: '${j['naam'] ?? ''}',
        hi: _dbl(j['hi']),
        tee: '${j['tee'] ?? ''}',
        cr: _dbl(j['cr']),
        sr: _int(j['sr'], 113),
        par: _int(j['par'], 72),
        ph: _int(j['ph']),
        flight: _int(j['flight'], 1),
        geslacht: j['geslacht'] == 'v' ? 'v' : 'm',
        benadering: j['benadering'] == true,
      );
}

/// Samenvatting bij het afsluiten, zodat de startpagina de winnaar toont
/// zonder alle scores van oude rondes te laden.
class Uitslag {
  final List<String> winnaars;
  final int gesloten;
  const Uitslag({required this.winnaars, required this.gesloten});
  Map<String, dynamic> toJson() => {'winnaars': winnaars, 'gesloten': gesloten};
  factory Uitslag.fromJson(Map<String, dynamic> j) => Uitslag(
      winnaars: [for (final w in _lijst(j['winnaars'])) '$w'],
      gesloten: _int(j['gesloten']));
}

/// Beslisregels bij gelijke stand. De organisator kan per ronde de volgorde
/// wijzigen en regels uitzetten.
enum Beslissing { laatste3, laatste6, laatste9, laatsteHole, handicap }

/// Standaardvolgorde: 9 › 6 › 3 › laatste hole › PH (R&A, Committee
/// Procedures 5A(6)).
const kBeslissersStandaard = [
  Beslissing.laatste9,
  Beslissing.laatste6,
  Beslissing.laatste3,
  Beslissing.laatsteHole,
  Beslissing.handicap,
];

/// Volgorde tot v1.2.1 (3 › 6 › 9). Geldt voor een opgeslagen ronde zonder
/// `beslissers`, zodat een oude uitslag niet verandert.
const kBeslissersOud = [
  Beslissing.laatste3,
  Beslissing.laatste6,
  Beslissing.laatste9,
  Beslissing.laatsteHole,
  Beslissing.handicap,
];

/// golfGroepen/{groepId}/rondes/{rondeId}.
class Ronde {
  final String id;
  final int datum; // ms sinds epoch
  final String maker; // e-mail
  final String baanId;
  final String baanNaam;
  final List<BaanHole> baanHoles;
  final HolesKeuze holes;
  final Vorm vorm;
  final int allowance;
  final MaxScore maxScore;
  final int inleg; // centen
  final String status; // open | klaar
  final Map<String, RondeSpeler> spelers;
  final Uitslag? uitslag;

  /// "Wie betaalt wie" voor deze ronde; de maker of een beheerder zet het om.
  final bool wieBetaalt;

  /// Gelijke stand: de actieve beslisregels, in volgorde. Leeg = plaats delen.
  final List<Beslissing> beslissers;

  /// Slagencorrectie per deelnemer (lidId → 1 of 2 slagen minder dan de
  /// playing handicap), alleen voor deze ronde; alleen een beheerder zet
  /// hem. Een aparte map (niet in `spelers`), zodat de rules hem in zijn
  /// geheel kunnen vergelijken. Een vermelding van iemand die niet meer
  /// meespeelt, telt niet.
  final Map<String, int> correcties;

  const Ronde({
    required this.id,
    required this.datum,
    required this.maker,
    required this.baanId,
    required this.baanNaam,
    required this.baanHoles,
    required this.holes,
    required this.vorm,
    required this.allowance,
    required this.maxScore,
    required this.inleg,
    required this.status,
    required this.spelers,
    this.uitslag,
    this.wieBetaalt = true,
    this.beslissers = kBeslissersStandaard,
    this.correcties = const {},
  });

  /// Slagen minder voor deze speler in deze ronde (0, 1 of 2).
  int correctieVan(String lidId) => correcties[lidId] ?? 0;

  /// Playing handicap waarmee deze speler in deze ronde speelt: na de
  /// allowance de correctie eraf. Telt voor slagen, punten, maximum en
  /// gelijke stand.
  int phVan(RondeSpeler s) => s.ph - correctieVan(s.lidId);

  bool get open => status == 'open';

  /// Stableford gebruikt altijd het WHS-maximum.
  bool get metMaximum => vorm == Vorm.stableford || maxScore == MaxScore.whs;

  List<int> get holeNummers => holes.nummers;

  BaanHole hole(int nr) => baanHoles.firstWhere((h) => h.nr == nr,
      orElse: () => BaanHole(nr: nr, par: 4, si: nr));

  List<int> get flights {
    final f = {for (final s in spelers.values) s.flight}.toList()..sort();
    return f;
  }

  List<RondeSpeler> spelersVanFlight(int flight) =>
      spelers.values.where((s) => s.flight == flight).toList()
        ..sort((a, b) => a.naam.toLowerCase().compareTo(b.naam.toLowerCase()));

  Ronde copyWith(
          {String? status,
          Uitslag? uitslag,
          bool? wieBetaalt,
          List<Beslissing>? beslissers,
          Map<String, int>? correcties}) =>
      Ronde(
        id: id,
        datum: datum,
        maker: maker,
        baanId: baanId,
        baanNaam: baanNaam,
        baanHoles: baanHoles,
        holes: holes,
        vorm: vorm,
        allowance: allowance,
        maxScore: maxScore,
        inleg: inleg,
        status: status ?? this.status,
        spelers: spelers,
        uitslag: uitslag ?? this.uitslag,
        wieBetaalt: wieBetaalt ?? this.wieBetaalt,
        beslissers: beslissers ?? this.beslissers,
        correcties: correcties ?? this.correcties,
      );

  Map<String, dynamic> toJson() => {
        'datum': datum,
        'maker': maker,
        'baan': {
          'id': baanId,
          'naam': baanNaam,
          'holes': [for (final h in baanHoles) h.toJson()],
        },
        'holes': holes.code,
        'vorm': vorm.name,
        'allowance': allowance,
        'maxScore': maxScore.name,
        'inleg': inleg,
        'status': status,
        'spelers': {for (final e in spelers.entries) e.key: e.value.toJson()},
        if (uitslag != null) 'uitslag': uitslag!.toJson(),
        'wieBetaalt': wieBetaalt,
        'beslissers': [for (final b in beslissers) b.name],
        if (correcties.isNotEmpty) 'correcties': correcties,
      };

  factory Ronde.fromJson(String id, Map<String, dynamic> j) {
    final baan = _map(j['baan']);
    return Ronde(
      id: id,
      datum: _int(j['datum']),
      maker: '${j['maker'] ?? ''}',
      baanId: '${baan['id'] ?? ''}',
      baanNaam: '${baan['naam'] ?? ''}',
      baanHoles: [
        for (final h in _lijst(baan['holes'])) BaanHole.fromJson(_map(h))
      ],
      holes: HolesKeuze.van(j['holes']),
      vorm: _enum(Vorm.values, j['vorm'], Vorm.stableford),
      allowance: _int(j['allowance'], 95),
      maxScore: _enum(MaxScore.values, j['maxScore'], MaxScore.whs),
      inleg: _int(j['inleg']),
      status: j['status'] == 'klaar' ? 'klaar' : 'open',
      spelers: {
        for (final e in _map(j['spelers']).entries)
          e.key: RondeSpeler.fromJson(e.key, _map(e.value))
      },
      uitslag: j['uitslag'] is Map ? Uitslag.fromJson(_map(j['uitslag'])) : null,
      wieBetaalt: j['wieBetaalt'] != false,
      beslissers: j['beslissers'] is List
          ? [
              for (final n in _lijst(j['beslissers']))
                for (final b in Beslissing.values)
                  if (b.name == n) b
            ]
          : kBeslissersOud,
      correcties: {
        for (final e in _map(j['correcties']).entries)
          if (_int(e.value) > 0) e.key: _int(e.value)
      },
    );
  }
}

class Gestopt {
  final int naHole; // aantal gespeelde holes
  final bool inPot;
  const Gestopt({required this.naHole, required this.inPot});
  Map<String, dynamic> toJson() => {'naHole': naHole, 'inPot': inPot};
  factory Gestopt.fromJson(Map<String, dynamic> j) =>
      Gestopt(naHole: _int(j['naHole']), inPot: j['inPot'] == true);
}

/// golfGroepen/{groepId}/rondes/{rondeId}/scores/{lidId}.
class SpelerScores {
  final String lidId;
  final int flight;
  final List<String> flightEmails;
  final Gestopt? gestopt;
  final Map<int, int> holes;
  const SpelerScores({
    required this.lidId,
    required this.flight,
    required this.flightEmails,
    this.gestopt,
    this.holes = const {},
  });

  Map<String, dynamic> toJson() => {
        'flight': flight,
        'flightEmails': flightEmails,
        if (gestopt != null) 'gestopt': gestopt!.toJson(),
        'holes': {for (final e in holes.entries) '${e.key}': e.value},
      };
  factory SpelerScores.fromJson(String lidId, Map<String, dynamic> j) {
    final h = <int, int>{};
    for (final e in _map(j['holes']).entries) {
      final nr = int.tryParse(e.key);
      if (nr != null && e.value is num) h[nr] = (e.value as num).toInt();
    }
    return SpelerScores(
      lidId: lidId,
      flight: _int(j['flight'], 1),
      flightEmails: [for (final e in _lijst(j['flightEmails'])) '$e'],
      gestopt: j['gestopt'] is Map ? Gestopt.fromJson(_map(j['gestopt'])) : null,
      holes: h,
    );
  }
}
