import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/golf_widgets.dart';

/// Holes invullen: 1–9 / 10–18, per hole par (3/4/5) en SI.
/// SI kies je uit de nog vrije nummers; een gebruikt (grijs) nummer wisselt
/// de twee holes om. Daarna springt de selectie naar de volgende hole. Opslaan kan pas als elk nummer precies één keer is gebruikt.
/// Par en SI gelden voor heren én dames, tenzij "Dames anders" aan staat;
/// dan krijgen de dames een eigen set (lege hole = gelijk aan heren).
/// Er is geen SI per teekleur.
class HolesScherm extends StatefulWidget {
  const HolesScherm({super.key, required this.holes, this.teePar});
  final List<BaanHole> holes;
  final int? teePar;
  @override
  State<HolesScherm> createState() => _HolesSchermState();
}

class _HolesSchermState extends State<HolesScherm> {
  late final List<int> _par = [for (final h in _volledig) h.par];
  late List<int> _si = [for (final h in _volledig) h.si];
  late final List<int?> _parD = [for (final h in _volledig) h.parDames];
  late List<int?> _siD = [for (final h in _volledig) h.siDames];
  late bool _damesAnders = !_damesLeeg;
  bool _dames = false; // nu de damesset bewerken (alleen als _damesAnders)
  bool _achter = false;
  int _gekozen = 0; // index 0–17

  List<BaanHole> get _volledig => [
        for (var i = 1; i <= 18; i++)
          widget.holes.firstWhere((h) => h.nr == i,
              orElse: () => BaanHole(nr: i, par: 4, si: 0)),
      ];

  bool get _damesLeeg => _parD.every((p) => p == null) && _siD.every((s) => s == null);

  bool get _klaar {
    if (!siCompleet(_si)) return false;
    if (!_damesAnders || _siD.every((s) => s == null)) return true;
    return siCompleet([for (var i = 0; i < 18; i++) _siD[i] ?? _si[i]]);
  }

  /// Een vrij nummer, of een gebruikt nummer: dan wisselen de twee holes om.
  void _kiesSi(int si) {
    setState(() {
      if (_dames) {
        _siD = metSi(_siD, _gekozen, si);
      } else {
        _si = metSi(_si, _gekozen, si);
      }
      if (_gekozen < 17) {
        _gekozen++;
        _achter = _gekozen >= 9;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final siLijst = _dames ? [for (var i = 0; i < 18; i++) _siD[i]] : [for (final x in _si) x];
    final gebruikt = <int>{
      for (var i = 0; i < 18; i++)
        if (i != _gekozen && (siLijst[i] ?? 0) > 0) siLijst[i]!
    };
    final som = _par.fold<int>(0, (a, b) => a + b);
    final start = _achter ? 9 : 0;

    Widget parKeuze(int i) {
      // Dames: zonder eigen par geldt die van de heren.
      final waarde = _dames ? (_parD[i] ?? _par[i]) : _par[i];
      return Row(mainAxisSize: MainAxisSize.min, children: [
        for (final p in [3, 4, 5])
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ChoiceChip(
              label: Text('$p'),
              selected: waarde == p,
              showCheckmark: false,
              selectedColor: AppKleuren.accent(d),
              labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: waarde == p ? AppKleuren.opAccent(d) : null),
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(() {
                if (_dames) {
                  _parD[i] = p == _par[i] ? null : p;
                } else {
                  _par[i] = p;
                }
              }),
            ),
          ),
      ]);
    }

    return Scaffold(
      appBar: GolfAppBar(title: Text(s.holesInvullen)),
      body: Begrensd(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
              child: Row(children: [
                Expanded(
                    child: Text(s.damesAnders,
                        style: TextStyle(
                            color: AppKleuren.tekst(d), fontWeight: FontWeight.w600))),
                Switch(
                  value: _damesAnders,
                  // Uit: de damesset blijft bewaard tot Opslaan, dus weer
                  // aanzetten zet hem terug. Opslaan met uit = gelijk aan heren.
                  onChanged: (v) => setState(() {
                    _damesAnders = v;
                    _dames = v;
                  }),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(children: [
                if (_damesAnders) ...[
                  Expanded(
                    child: SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(value: false, label: Text(s.heren)),
                        ButtonSegment(value: true, label: Text(s.dames)),
                      ],
                      selected: {_dames},
                      showSelectedIcon: false,
                      onSelectionChanged: (v) => setState(() => _dames = v.first),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: false, label: Text(s.voor9Kort)),
                      ButtonSegment(value: true, label: Text(s.achter9Kort)),
                    ],
                    selected: {_achter},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => setState(() {
                      _achter = v.first;
                      _gekozen = _achter ? 9 : 0;
                    }),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (var i = start; i < start + 9; i++)
                    Material(
                      color: i == _gekozen ? AppKleuren.accentVlak(d) : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppMaten.radiusKlein),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppMaten.radiusKlein),
                        onTap: () => setState(() => _gekozen = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          child: Row(children: [
                            SizedBox(
                              width: 64,
                              child: Text(s.hole(i + 1),
                                  style: TextStyle(
                                      color: AppKleuren.tekst(d), fontWeight: FontWeight.w600)),
                            ),
                            parKeuze(i),
                            const Spacer(),
                            Text(s.si, style: TextStyle(color: AppKleuren.tekstMos(d))),
                            SizedBox(
                              width: 36,
                              child: Text(
                                (siLijst[i] ?? 0) > 0
                                    ? '${siLijst[i]}'
                                    : (_dames ? '(${_si[i] > 0 ? _si[i] : '–'})' : '–'),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                    color: (siLijst[i] ?? 0) > 0
                                        ? AppKleuren.tekst(d)
                                        : AppKleuren.tekstMos(d),
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppMaten.fsGroot),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  if (widget.teePar != null && som != widget.teePar)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(s.parSomWaarschuwing(som, widget.teePar!),
                          style: TextStyle(color: AppKleuren.waarschuwing(d))),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: GridView.count(
                crossAxisCount: 6,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.6,
                children: [
                  for (var n = 1; n <= 18; n++)
                    Material(
                      color: gebruikt.contains(n)
                          ? AppKleuren.achtergrond2(d)
                          : AppKleuren.kaart2(d),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppMaten.radiusKlein),
                        side: BorderSide(color: AppKleuren.kaartRand(d)),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppMaten.radiusKlein),
                        // Gebruikt (grijs) blijft tikbaar: wisselen.
                        onTap: () => _kiesSi(n),
                        child: Center(
                          child: Text('$n',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: gebruikt.contains(n)
                                      ? AppKleuren.tekstMos(d).withValues(alpha: 0.5)
                                      : AppKleuren.tekst(d))),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: FilledButton(
                onPressed: !_klaar
                    ? null
                    : () => Navigator.pop(context, [
                          for (var i = 0; i < 18; i++)
                            BaanHole(
                              nr: i + 1,
                              par: _par[i],
                              si: _si[i],
                              parDames: !_damesAnders || _parD[i] == _par[i]
                                  ? null
                                  : _parD[i],
                              siDames: !_damesAnders || _siD[i] == null
                                  ? null
                                  : _siD[i],
                            ),
                        ]),
                child: Text(s.opslaan),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
