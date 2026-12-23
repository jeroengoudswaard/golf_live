import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../services/scoring.dart';
import '../../services/sessie.dart';
import '../../services/stand.dart';
import '../../theme/app_theme.dart';
import '../../widgets/golf_widgets.dart';
import 'scorekaart_sheet.dart';

/// Score invoeren voor één flight: holebalk, spelers met stipjes, cijferpad.
class InvoerScherm extends StatefulWidget {
  const InvoerScherm({super.key, required this.live});
  final RondeLive live;
  @override
  State<InvoerScherm> createState() => _InvoerSchermState();
}

class _InvoerSchermState extends State<InvoerScherm> {
  int? _hole; // null = volg de flight
  String? _gekozen;
  int? _flightKeuze; // maker/beheerder die zelf niet meespeelt
  Timer? _doorTimer;
  Timer? _wachtTimer;
  bool _toonWachtend = false;
  final _holeScroll = ScrollController();

  RondeLive get live => widget.live;

  @override
  void initState() {
    super.initState();
    live.addListener(_volgSync);
  }

  @override
  void dispose() {
    live.removeListener(_volgSync);
    _doorTimer?.cancel();
    _wachtTimer?.cancel();
    _holeScroll.dispose();
    super.dispose();
  }

  /// "Versturen…" pas tonen als het langer dan 1,5 s duurt (online is een
  /// schrijfactie binnen een fractie van een seconde bevestigd).
  void _volgSync() {
    final wacht = live.scoresStand.wachtend;
    if (!wacht) {
      _wachtTimer?.cancel();
      _wachtTimer = null;
      if (_toonWachtend) setState(() => _toonWachtend = false);
    } else {
      _wachtTimer ??= Timer(const Duration(milliseconds: 1500), () {
        if (mounted && live.scoresStand.wachtend) {
          setState(() => _toonWachtend = true);
        }
      });
    }
  }

  int _flight(Ronde r) => live.mijnFlight ?? _flightKeuze ?? r.flights.first;

  List<RondeSpeler> _spelers(Ronde r) {
    final l = r.spelersVanFlight(_flight(r));
    final ik = l.indexWhere((x) => x.lidId == live.mijnLidId);
    if (ik > 0) l.insert(0, l.removeAt(ik));
    return l;
  }

  bool _actief(String lidId) => live.scores[lidId]?.gestopt == null;

  int? _score(String lidId, int hole) => live.scores[lidId]?.holes[hole];

  void _kiesHole(int nr, Ronde r) {
    _doorTimer?.cancel();
    setState(() {
      _hole = nr;
      _gekozen = _eersteOpen(r, nr, null);
    });
    _scrollNaar(r, nr);
  }

  void _scrollNaar(Ronde r, int nr) {
    if (!_holeScroll.hasClients) return;
    final i = r.holeNummers.indexOf(nr);
    final breedte = _holeScroll.position.viewportDimension;
    final doel = (i * 40.0 - breedte / 2 + 20)
        .clamp(0.0, _holeScroll.position.maxScrollExtent);
    _holeScroll.animateTo(doel,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  /// Eerste actieve speler zonder score na [na] (rondom), anders null.
  String? _eersteOpen(Ronde r, int hole, String? na) {
    final l = _spelers(r).where((s) => _actief(s.lidId)).toList();
    if (l.isEmpty) return null;
    final start = na == null ? 0 : l.indexWhere((s) => s.lidId == na) + 1;
    for (var k = 0; k < l.length; k++) {
      final s = l[(start + k) % l.length];
      if (_score(s.lidId, hole) == null) return s.lidId;
    }
    return null;
  }

  void _voerIn(Ronde r, int hole, String lidId, int score) {
    HapticFeedback.selectionClick();
    live.repo.zetScore(r.id, lidId, hole, score);
    // De listener toont de score meteen; de selectie gaat alvast door.
    final volgende = _eersteOpenNa(r, hole, lidId);
    setState(() => _gekozen = volgende ?? lidId);
    if (volgende == null) {
      _doorTimer?.cancel();
      _doorTimer = Timer(const Duration(seconds: 1), () {
        if (!mounted) return;
        final nu = live.ronde;
        if (nu == null || !nu.open) return;
        final volgendeHole = huidigeHole(nu, live.scores, _flight(nu));
        if (volgendeHole != hole) _kiesHole(volgendeHole, nu);
      });
    }
  }

  /// Zoals [_eersteOpen], maar telt de zojuist ingevoerde speler als klaar
  /// (de listener kan nog niet zijn bijgewerkt).
  String? _eersteOpenNa(Ronde r, int hole, String lidId) {
    final l = _spelers(r).where((s) => _actief(s.lidId)).toList();
    final start = l.indexWhere((s) => s.lidId == lidId) + 1;
    for (var k = 0; k < l.length; k++) {
      final s = l[(start + k) % l.length];
      if (s.lidId == lidId) continue;
      if (_score(s.lidId, hole) == null) return s.lidId;
    }
    return null;
  }

  Future<void> _zelfInvullen(Ronde r, int hole, String lidId) async {
    final ctrl = TextEditingController();
    final s = context.s;
    final waarde = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tienOfMeer),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: s.score),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.annuleren)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
              child: Text(s.ok)),
        ],
      ),
    );
    if (waarde != null && waarde > 0 && waarde < 30) {
      _voerIn(r, hole, lidId, waarde);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: live,
      builder: (context, _) {
        final r = live.ronde;
        if (r == null) return const SizedBox.shrink();
        final hole = _hole ?? huidigeHole(r, live.scores, _flight(r));
        final spelers = _spelers(r);
        final gekozen = (_gekozen != null &&
                spelers.any((x) => x.lidId == _gekozen) &&
                _actief(_gekozen!))
            ? _gekozen
            : _eersteOpen(r, hole, null) ??
                (spelers.where((x) => _actief(x.lidId)).firstOrNull?.lidId);
        final gekozenSpeler =
            spelers.where((x) => x.lidId == gekozen).firstOrNull;
        if (_hole == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _hole == null) {
              _hole = hole;
              _scrollNaar(r, hole);
            }
          });
        }
        return Begrensd(
          child: Column(
           crossAxisAlignment: CrossAxisAlignment.stretch,
           children: [
            KopBand(child: _kop(r, hole, gekozenSpeler ?? spelers.firstOrNull)),
            Expanded(
             child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _holebalk(r, hole),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    children: [
                      for (final sp in spelers) ...[
                        _spelerRegel(r, hole, sp, sp.lidId == gekozen),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
                if (gekozenSpeler != null) _cijferpad(r, hole, gekozenSpeler),
              ],
            ),
          ),
            ),
           ],
          ),
        );
      },
    );
  }

  Widget _kop(Ronde r, int hole, RondeSpeler? sp) {
    final s = context.s;
    final bh = r.hole(hole);
    final dame = sp?.dame ?? false;
    final sessie = context.sessie;
    final flight = _flight(r);
    final flightTekst = s.flight(flight);
    final kanWisselen = live.mijnFlight == null && r.flights.length > 1;

    // Status als pilletje op de kopband: gekleurde stip, witte tekst. Alleen
    // als er iets aan de hand is (offline, versturen); live is normaal.
    final (Color stip, String label) = _toonWachtend
        ? (AppKleuren.waarschuwing(true), s.versturen)
        : (AppKleuren.zilver, s.offline);
    final status = !_toonWachtend && !live.scoresStand.vanCache
        ? null
        : Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: AppKleuren.opKopVlak, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: stip, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                color: AppKleuren.opKop, fontWeight: FontWeight.w600)),
      ]),
    );
    return Kop(
      titel: s.hole(hole),
      terug: () => naarStart(context),
      sub: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('${s.parSi(bh.parVoor(dame), bh.siVoor(dame))} · '),
          if (kanWisselen && sessie.magBeheren(r))
            PopupMenuButton<int>(
              tooltip: flightTekst,
              onSelected: (f) => setState(() {
                _flightKeuze = f;
                _hole = null;
                _gekozen = null;
              }),
              itemBuilder: (_) => [
                for (final f in r.flights)
                  PopupMenuItem(value: f, child: Text(s.flight(f))),
              ],
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(flightTekst,
                    style: const TextStyle(
                        color: AppKleuren.opKop,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: AppKleuren.opKopZacht)),
                const Icon(Icons.arrow_drop_down, size: 18, color: AppKleuren.opKop),
              ]),
            )
          else
            Text(flightTekst),
        ],
      ),
      rechts: status,
    );
  }

  Widget _holebalk(Ronde r, int hole) {
    final d = context.donker;
    final spelers = _spelers(r).where((x) => _actief(x.lidId)).toList();
    return SizedBox(
      height: 36,
      child: ListView.builder(
        controller: _holeScroll,
        scrollDirection: Axis.horizontal,
        itemExtent: 40,
        itemCount: r.holeNummers.length,
        itemBuilder: (context, i) {
          final nr = r.holeNummers[i];
          final gekozen = nr == hole;
          final vol = spelers.isNotEmpty &&
              spelers.every((x) => _score(x.lidId, nr) != null);
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Material(
              color: gekozen ? AppKleuren.accent(d) : AppKleuren.kaart(d),
              borderRadius: BorderRadius.circular(AppMaten.radiusKlein),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppMaten.radiusKlein),
                onTap: () => _kiesHole(nr, r),
                child: Semantics(
                  selected: gekozen,
                  label: context.s.hole(nr),
                  child: Center(
                    child: Text('$nr',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: gekozen
                                ? AppKleuren.opAccent(d)
                                : vol
                                    ? AppKleuren.tekst(d)
                                    : AppKleuren.tekstMos(d))),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _spelerRegel(Ronde r, int hole, RondeSpeler sp, bool gekozen) {
    final s = context.s;
    final d = context.donker;
    final sh = SpelerHoles.voor(r, sp);
    final actief = _actief(sp.lidId);
    final score = _score(sp.lidId, hole);
    final accent = AppKleuren.accent(d);
    // Stand tot nu toe (zoals op het leaderboard), pas na de eerste hole.
    StandRegel? regel;
    for (final x in live.stand.regels) {
      if (x.speler.lidId == sp.lidId) regel = x;
    }
    final tp = regel == null || regel.gespeeld == 0
        ? null
        : (regel.nr ? s.nr : plusMin(regel.tegenPar));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppKleuren.kaart(d),
        borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
        border: Border.all(
            color: gekozen ? accent : AppKleuren.kaartRand(d), width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppMaten.radiusKlein),
              onTap: () => toonScorekaart(context, live, sp.lidId),
              child: Semantics(
                button: true,
                label: s.scorekaartVan(sp.naam),
                excludeSemantics: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.centerLeft,
                  child: Text.rich(TextSpan(children: [
                        TextSpan(
                            text: sp.naam,
                            style: TextStyle(
                                color: actief
                                    ? AppKleuren.tekst(d)
                                    : AppKleuren.tekstMos(d),
                                fontSize: AppMaten.fsGroot,
                                fontWeight: FontWeight.w700)),
                        // Stipjes voor de handicapslagen naast de naam.
                        if ((sh.slagen[hole] ?? 0) != 0)
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: SlagStipjes(sh.slagen[hole]!),
                            ),
                          ),
                        if (tp != null)
                          TextSpan(
                              text: '  $tp',
                              style: TextStyle(
                                  color: !regel!.nr && regel.tegenPar < 0
                                      ? accent
                                      : AppKleuren.tekstZacht(d),
                                  fontSize: AppMaten.fsGroot,
                                  fontWeight: FontWeight.w700)),
                        TextSpan(
                            text: '  ›',
                            style: TextStyle(color: AppKleuren.tekstMos(d))),
                      ])),
                ),
              ),
            ),
          ),
          if (!actief)
            Text(s.gestopt, style: TextStyle(color: AppKleuren.tekstMos(d)))
          else
            Semantics(
              button: true,
              selected: gekozen,
              label: s.scoreVan(sp.naam),
              value: score?.toString(),
              child: Material(
                color: AppKleuren.kaart2(d),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
                  side: gekozen
                      ? BorderSide(color: accent, width: 2)
                      : BorderSide.none,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
                  onTap: () {
                    _doorTimer?.cancel();
                    setState(() {
                      _gekozen = sp.lidId;
                      _hole = hole;
                    });
                  },
                  // Lang drukken = wissen (bv. verkeerde hole).
                  onLongPress: score == null
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          live.repo.zetScore(r.id, sp.lidId, hole, null);
                          setState(() => _gekozen = sp.lidId);
                        },
                  child: SizedBox(
                    width: 64,
                    height: 48,
                    child: Center(
                      child: Text(score?.toString() ?? '',
                          style: TextStyle(
                              color: AppKleuren.tekst(d),
                              fontSize: AppMaten.fsCijfer,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cijferpad(Ronde r, int hole, RondeSpeler sp) {
    final s = context.s;
    final d = context.donker;
    final sh = SpelerHoles.voor(r, sp);
    final huidig = _score(sp.lidId, hole);

    Widget toets(String tekst, String sem, VoidCallback onTap,
        {bool maximum = false,
        bool actief = false,
        bool par = false,
        IconData? icoon}) {
      return Semantics(
        button: true,
        label: sem,
        excludeSemantics: true,
        child: Material(
          // De par van de hole: lichtblauwe toets. Gekozen par: dikke rand.
          color: par
              ? AppKleuren.parToets(d)
              : (actief ? AppKleuren.accentVlak(d) : AppKleuren.kaart2(d)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
            side: BorderSide(
                color: maximum
                    ? AppKleuren.gevaar(d)
                    : (par && actief ? AppKleuren.tekst(d) : AppKleuren.kaartRand(d)),
                width: maximum || (par && actief) ? 3 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
            onTap: onTap,
            child: Center(
              child: icoon != null
                  ? Icon(icoon, color: AppKleuren.tekst(d))
                  : Text(tekst,
                      style: TextStyle(
                          color: par ? AppKleuren.opParToets(d) : AppKleuren.tekst(d),
                          fontSize: AppMaten.fsCijfer,
                          fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      );
    }

    // Drie rijen, rond de par van de hole:
    //   1 t/m eagle · birdie, par, bogey, dubbel · de rest (en – of potlood).
    final par = sh.par[hole]!;
    final max = r.metMaximum ? sh.maximum(hole) : 9;
    Widget cijfer(int i) => toets(
        '$i',
        r.metMaximum && i == max ? s.maximumSem(i) : '$i',
        () => _voerIn(r, hole, sp.lidId, i),
        maximum: r.metMaximum && i == max,
        actief: huidig == i,
        par: i == par);
    final rij1 = [for (var i = 1; i <= par - 2 && i <= max; i++) cijfer(i)];
    final rij2 = [
      for (var i = par - 1; i <= par + 2 && i <= max; i++)
        if (i >= 1) cijfer(i)
    ];
    final rij3 = [
      for (var i = par + 3; i <= max; i++) cijfer(i),
      if (r.metMaximum)
        toets('–', s.opgepakt(max), () => _voerIn(r, hole, sp.lidId, max))
      else
        toets('', s.zelfInvullen, () => _zelfInvullen(r, hole, sp.lidId),
            icoon: Icons.edit_outlined, actief: (huidig ?? 0) >= 10),
    ];
    const gat = 6.0;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: LayoutBuilder(builder: (context, c) {
        // Vaste breedte van 5 kolommen; een langere rij loopt door.
        final kolommen = [5, rij1.length, rij2.length, rij3.length]
            .reduce((a, b) => a > b ? a : b);
        final w = (c.maxWidth - gat * (kolommen - 1)) / kolommen;
        final h = w / 1.3 > 64 ? 64.0 : w / 1.3;
        Widget rij(List<Widget> ts) => Padding(
              padding: const EdgeInsets.only(bottom: gat),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var k = 0; k < ts.length; k++) ...[
                  if (k > 0) const SizedBox(width: gat),
                  SizedBox(width: w, height: h, child: ts[k]),
                ],
              ]),
            );
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (rij1.isNotEmpty) rij(rij1),
          rij(rij2),
          rij(rij3),
        ]);
      }),
    );
  }
}
