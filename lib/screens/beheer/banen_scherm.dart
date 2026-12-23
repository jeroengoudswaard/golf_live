import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/banen_nl.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/card_container.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/golf_widgets.dart';
import 'holes_scherm.dart';

/// Banenbibliotheek (beheerder).
class BanenScherm extends StatelessWidget {
  const BanenScherm({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    return Scaffold(
      appBar: GolfAppBar(title: Text(s.banen), actions: [
        IconButton(
            tooltip: s.baanToevoegen,
            icon: const Icon(Icons.add),
            onPressed: () => _toevoegen(context)),
      ]),
      body: ListenableBuilder(
        listenable: sessie,
        builder: (context, _) => Begrensd(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final b in sessie.banen) ...[
                CardContainer(
                  donker: d,
                  padding: const EdgeInsets.all(12),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => BaanEditor(baan: b))),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.naam,
                              style: TextStyle(
                                  color: AppKleuren.tekst(d), fontWeight: FontWeight.w700)),
                          // Alleen melden wat niet klopt.
                          if (!b.compleet)
                            Text(s.parEnSiOntbreekt,
                                style: TextStyle(color: AppKleuren.waarschuwing(d))),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: AppKleuren.tekstMos(d)),
                  ]),
                ),
                const SizedBox(height: 8),
              ],
              if (sessie.banen.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Center(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(s.baanToevoegen),
                      onPressed: () => _toevoegen(context),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toevoegen(BuildContext context) async {
    final s = context.s;
    final keuze = await toonSheet<String>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetKop(titel: s.baanToevoegen),
          ListTile(
            leading: const Icon(Icons.list_alt),
            title: Text(s.uitNederlandseLijst),
            onTap: () => Navigator.pop(ctx, 'lijst'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(s.zelfInvoeren),
            onTap: () => Navigator.pop(ctx, 'zelf'),
          ),
        ],
      ),
    );
    if (!context.mounted || keuze == null) return;
    final repo = context.sessie.repo;
    Baan? baan;
    if (keuze == 'zelf') {
      baan = Baan(
        id: repo.nieuwId('golfBanen'),
        naam: '',
        holes: [for (var i = 1; i <= 18; i++) BaanHole(nr: i, par: 4, si: 0)],
        tees: const [Tee(kleur: 'geel', heren: true, r18: Rating(cr: 72, sr: 113, par: 72))],
      );
    } else {
      baan = await Navigator.push<Baan>(
          context, MaterialPageRoute(builder: (_) => const _NlLijst()));
    }
    if (baan == null || !context.mounted) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => BaanEditor(baan: baan!, nieuw: true)));
  }
}

/// Zoeken in de Nederlandse banen (CR/SR uit Strokes Gained, par-voorstel).
class _NlLijst extends StatefulWidget {
  const _NlLijst();
  @override
  State<_NlLijst> createState() => _NlLijstState();
}

class _NlLijstState extends State<_NlLijst> {
  static final List<Map<String, dynamic>> _alle = [
    for (final b in jsonDecode(kBanenNlJson) as List) Map<String, dynamic>.from(b as Map)
  ];
  String _zoek = '';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lijst = _alle
        .where((b) => (b['naam'] as String).toLowerCase().contains(_zoek.toLowerCase()))
        .toList();
    return Scaffold(
      appBar: GolfAppBar(title: Text(s.uitNederlandseLijst)),
      body: Begrensd(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                  labelText: s.zoekBaan, prefixIcon: const Icon(Icons.search)),
              onChanged: (v) => setState(() => _zoek = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: lijst.length,
              itemBuilder: (context, i) {
                final b = lijst[i];
                return ListTile(
                  title: Text(b['naam'] as String),
                  subtitle: Text([
                    for (final t in (b['tees'] as List))
                      if ((t as Map)['heren'] == true) s.kleurNaam('${t['kleur']}')
                  ].join(' · ')),
                  onTap: () => Navigator.pop(context, _naarBaan(b)),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Baan _naarBaan(Map<String, dynamic> b) {
    final par = (b['par'] as List?)?.cast<int>();
    return Baan(
      id: context.sessie.repo.nieuwId('golfBanen'),
      naam: b['naam'] as String,
      holes: [
        for (var i = 1; i <= 18; i++) BaanHole(nr: i, par: par?[i - 1] ?? 4, si: 0),
      ],
      tees: [
        for (final t in b['tees'] as List) Tee.fromJson(Map<String, dynamic>.from(t as Map))
      ],
    );
  }
}

/// Baan bewerken: naam, tees, holes.
class BaanEditor extends StatefulWidget {
  const BaanEditor({super.key, required this.baan, this.nieuw = false});
  final Baan baan;
  final bool nieuw;
  @override
  State<BaanEditor> createState() => _BaanEditorState();
}

class _BaanEditorState extends State<BaanEditor> {
  late Baan _baan = widget.baan;
  late final _naam = TextEditingController(text: widget.baan.naam);
  late bool _parVoorstel = widget.nieuw && widget.baan.holes.any((h) => h.par != 4);

  void _bewaar() {
    final s = context.s;
    if (_naam.text.trim().isEmpty) {
      toonMelding(context, '${s.naam}: ${s.verplicht}');
      return;
    }
    context.sessie.repo.bewaarBaan(_baan.copyWith(naam: _naam.text.trim()));
    Navigator.pop(context);
  }

  Future<void> _verwijder() async {
    final s = context.s;
    final ja = await bevestig(context,
        s: s,
        donker: context.donker,
        titel: s.baanVerwijderenVraag,
        jaTekst: s.verwijderen,
        gevaarlijk: true);
    if (!ja || !mounted) return;
    context.sessie.repo.verwijderBaan(_baan.id);
    Navigator.pop(context);
  }

  Future<void> _bewerkTee(int? index) async {
    final tee = await toonSheet<Tee>(
        context, (_) => _TeeEditor(tee: index == null ? null : _baan.tees[index]));
    if (tee == null) return;
    setState(() {
      final l = List<Tee>.of(_baan.tees);
      if (index == null) {
        l.add(tee);
      } else if (tee.kleur.isEmpty) {
        l.removeAt(index); // leeg = verwijderen
      } else {
        l[index] = tee;
      }
      _baan = _baan.copyWith(tees: l);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final teePar = _baan.tees.where((t) => t.heren).firstOrNull?.r18.par ??
        _baan.tees.firstOrNull?.r18.par;
    final som = _baan.holes.fold<int>(0, (t, h) => t + h.par);
    return Scaffold(
      appBar: GolfAppBar(
        // De naam staat in het veld eronder (niet afgekapt in de balk).
        title: Text(widget.nieuw ? s.baanToevoegen : s.baan),
        actions: [
          if (!widget.nieuw)
            IconButton(
                tooltip: s.verwijderen,
                icon: const Icon(Icons.delete_outline),
                onPressed: _verwijder),
        ],
      ),
      body: Begrensd(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
                controller: _naam,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(labelText: s.naam)),
            // Tees onder Heren en Dames. Is de par van die tees gelijk, dan
            // staat hij één keer in het kopje.
            for (final heren in [true, false])
              if (_baan.tees.any((t) => t.heren == heren)) ...[
                Builder(builder: (_) {
                  final pars = {
                    for (final t in _baan.tees)
                      if (t.heren == heren) t.r18.par
                  };
                  return Label([
                    heren ? s.heren : s.dames,
                    if (pars.length == 1) '${s.par} ${pars.first}',
                  ].join(' · '));
                }),
                for (var i = 0; i < _baan.tees.length; i++)
                  if (_baan.tees[i].heren == heren)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: CardContainer(
                        donker: d,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        onTap: () => _bewerkTee(i),
                        child: Row(children: [
                          Expanded(
                            child: Text(s.kleurNaam(_baan.tees[i].kleur),
                                style: TextStyle(
                                    color: AppKleuren.tekst(d),
                                    fontWeight: FontWeight.w600)),
                          ),
                          Text(
                              [
                                '${s.cr} ${_baan.tees[i].r18.cr}',
                                '${s.sr} ${_baan.tees[i].r18.sr}',
                                if ({
                                      for (final t in _baan.tees)
                                        if (t.heren == heren) t.r18.par
                                    }.length >
                                    1)
                                  '${s.par} ${_baan.tees[i].r18.par}',
                              ].join(' · '),
                              style: TextStyle(color: AppKleuren.tekstZacht(d))),
                        ]),
                      ),
                    ),
              ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.add),
                label: Text(s.teeToevoegen),
                onPressed: () => _bewerkTee(null),
              ),
            ),
            Label(s.holes),
            CardContainer(
              donker: d,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                title: Text(s.holesInvullen),
                subtitle: _baan.compleet
                    ? null
                    : Text(s.parEnSiOntbreekt,
                        style: TextStyle(color: AppKleuren.waarschuwing(d))),
                trailing: Icon(Icons.chevron_right, color: AppKleuren.tekstMos(d)),
                onTap: () async {
                  final holes = await Navigator.push<List<BaanHole>>(
                      context,
                      MaterialPageRoute(
                          builder: (_) => HolesScherm(holes: _baan.holes, teePar: teePar)));
                  if (holes != null) {
                    setState(() {
                      _baan = _baan.copyWith(holes: holes);
                      _parVoorstel = false;
                    });
                  }
                },
              ),
            ),
            if (_parVoorstel)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(s.parVoorstel,
                    style: TextStyle(color: AppKleuren.tekstZacht(d))),
              ),
            if (teePar != null && som != teePar)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(s.parSomWaarschuwing(som, teePar),
                    style: TextStyle(color: AppKleuren.waarschuwing(d))),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _bewaar, child: Text(s.opslaan)),
          ],
        ),
      ),
    );
  }
}

class _TeeEditor extends StatefulWidget {
  const _TeeEditor({this.tee});
  final Tee? tee;
  @override
  State<_TeeEditor> createState() => _TeeEditorState();
}

class _TeeEditorState extends State<_TeeEditor> {
  late final _kleur = TextEditingController(text: widget.tee?.kleur ?? '');
  late bool _heren = widget.tee?.heren ?? true;
  late final _r = [
    _RatingVelden(widget.tee?.r18),
    _RatingVelden(widget.tee?.voor9),
    _RatingVelden(widget.tee?.achter9),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget rij(_RatingVelden v) => Row(children: [
          Expanded(child: TextField(controller: v.cr, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: s.cr))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: v.sr, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.sr))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: v.par, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.par))),
        ]);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetKop(titel: s.tees),
          TextField(controller: _kleur, decoration: InputDecoration(labelText: s.kleur)),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(s.heren)),
              ButtonSegment(value: false, label: Text(s.dames)),
            ],
            selected: {_heren},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _heren = v.first),
          ),
          const SizedBox(height: 12),
          rij(_r[0]),
          Label('${s.rating9}: ${s.voor9Kort}'),
          rij(_r[1]),
          Label('${s.rating9}: ${s.achter9Kort}'),
          rij(_r[2]),
          const SizedBox(height: 16),
          Row(children: [
            if (widget.tee != null)
              TextButton(
                onPressed: () => Navigator.pop(
                    context, const Tee(kleur: '', heren: true, r18: Rating(cr: 0, sr: 0, par: 0))),
                child: Text(s.verwijderen),
              ),
            const Spacer(),
            FilledButton(
              onPressed: () {
                final r18 = _r[0].lees();
                if (_kleur.text.trim().isEmpty || r18 == null) {
                  toonMelding(context, s.verplicht);
                  return;
                }
                Navigator.pop(
                    context,
                    Tee(
                      kleur: _kleur.text.trim().toLowerCase(),
                      heren: _heren,
                      r18: r18,
                      voor9: _r[1].lees(),
                      achter9: _r[2].lees(),
                    ));
              },
              child: Text(s.bewaren),
            ),
          ]),
        ],
      ),
    );
  }
}

class _RatingVelden {
  _RatingVelden(Rating? r)
      : cr = TextEditingController(text: r == null ? '' : '${r.cr}'),
        sr = TextEditingController(text: r == null ? '' : '${r.sr}'),
        par = TextEditingController(text: r == null ? '' : '${r.par}');
  final TextEditingController cr, sr, par;

  Rating? lees() {
    final c = double.tryParse(cr.text.replaceAll(',', '.'));
    final s = int.tryParse(sr.text);
    final p = int.tryParse(par.text);
    if (c == null || s == null || p == null) return null;
    if (s < 55 || s > 155 || c < 20 || c > 90) return null;
    return Rating(cr: c, sr: s, par: p);
  }
}
