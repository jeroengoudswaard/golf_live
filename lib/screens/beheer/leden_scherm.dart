import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/card_container.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/golf_widgets.dart';
import '../meer_scherm.dart';

/// Leden (beheerder): aanvragen bovenaan, dan alle leden.
class LedenScherm extends StatelessWidget {
  const LedenScherm({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    return Scaffold(
      appBar: GolfAppBar(title: Text(s.leden), actions: [
        IconButton(
          tooltip: s.lidToevoegen,
          icon: const Icon(Icons.person_add_alt),
          onPressed: () => openLidEditor(context, null),
        ),
      ]),
      body: ListenableBuilder(
        listenable: sessie,
        builder: (context, _) => Begrensd(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              if (sessie.aanvragen.isNotEmpty) ...[
                Label(s.aanvragen),
                for (final a in sessie.aanvragen) ...[
                  CardContainer(
                    donker: d,
                    padding: const EdgeInsets.all(12),
                    randKleur: AppKleuren.accent(d),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.naam,
                            style: TextStyle(
                                color: AppKleuren.tekst(d),
                                fontWeight: FontWeight.w700,
                                fontSize: AppMaten.fsGroot)),
                        Text(a.email, style: TextStyle(color: AppKleuren.tekstZacht(d))),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          FilledButton(
                            onPressed: () => openLidEditor(context, null, aanvraag: a),
                            child: Text(s.nieuwLid),
                          ),
                          OutlinedButton(
                            onPressed: () => _koppel(context, a),
                            child: Text(s.koppelAanLid),
                          ),
                          TextButton(
                            onPressed: () => sessie.repo.verwijderAanvraag(a.email),
                            child: Text(s.weigeren),
                          ),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Label(s.leden),
              ] else
                const SizedBox(height: 8),
              for (final l in sessie.leden) ...[
                CardContainer(
                  donker: d,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () => openLidEditor(context, l),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.naam,
                              style: TextStyle(
                                  color: AppKleuren.tekst(d), fontWeight: FontWeight.w700)),
                          Text(
                            [
                              ...sessie.emailsVan(l.id),
                              if (sessie.emailsVan(l.id).isEmpty) s.geenEmail,
                            ].join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: AppKleuren.tekstMos(d), fontSize: AppMaten.fsBasis),
                          ),
                        ],
                      ),
                    ),
                    if (sessie.toegangLijst.any((t) => t.lidId == l.id && t.beheerder))
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(Icons.shield_outlined,
                            size: 18, color: AppKleuren.tekstZacht(d)),
                      ),
                    Text(hiTekst(l.handicapIndex),
                        style: TextStyle(
                            color: AppKleuren.tekst(d),
                            fontWeight: FontWeight.w700,
                            fontSize: AppMaten.fsGroot)),
                  ]),
                ),
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _koppel(BuildContext context, Aanvraag a) async {
    final sessie = context.sessie;
    final lid = await showDialog<Lid>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.s.koppelAanLid),
        children: [
          for (final l in sessie.leden)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, l),
              child: Text(l.naam),
            ),
        ],
      ),
    );
    if (lid == null) return;
    sessie.repo.bewaarToegang(Toegang(email: a.email, lidId: lid.id));
    sessie.repo.verwijderAanvraag(a.email);
  }
}

void openLidEditor(BuildContext context, Lid? lid, {Aanvraag? aanvraag}) {
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => LidEditor(lid: lid, aanvraag: aanvraag)));
}

class LidEditor extends StatefulWidget {
  const LidEditor({super.key, this.lid, this.aanvraag});
  final Lid? lid;
  final Aanvraag? aanvraag;
  @override
  State<LidEditor> createState() => _LidEditorState();
}

class _LidEditorState extends State<LidEditor> {
  final _form = GlobalKey<FormState>();
  late final _naam = TextEditingController(text: widget.lid?.naam ?? widget.aanvraag?.naam ?? '');
  late final _hi = TextEditingController(
      text: widget.lid == null ? '' : hiTekst(widget.lid!.handicapIndex));
  late String _tee = widget.lid?.standaardTee ?? 'geel';
  late String _geslacht = widget.lid?.geslacht ?? 'm';
  final _emails = <TextEditingController>[];
  bool _beheerder = false;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final sessie = context.sessie;
    final bestaand = widget.lid == null ? <String>[] : sessie.emailsVan(widget.lid!.id);
    for (final e in [...bestaand, ?widget.aanvraag?.email]) {
      _emails.add(TextEditingController(text: e));
    }
    if (_emails.isEmpty) _emails.add(TextEditingController());
    _beheerder = widget.lid != null &&
        sessie.toegangLijst.any((t) => t.lidId == widget.lid!.id && t.beheerder);
  }

  void _bewaar() {
    if (!_form.currentState!.validate()) return;
    final sessie = context.sessie;
    final repo = sessie.repo;
    final id = widget.lid?.id ?? repo.nieuwId('golfLeden');
    final lid = Lid(
      id: id,
      naam: _naam.text.trim(),
      handicapIndex: leesHi(_hi.text)!,
      geslacht: _geslacht,
      standaardTee: _tee,
    );
    repo.bewaarLid(lid);
    final nieuw = {
      for (final c in _emails)
        if (c.text.trim().isNotEmpty) c.text.trim().toLowerCase()
    };
    final oud = sessie.emailsVan(id).toSet();
    Toegang? huidig(String e) =>
        sessie.toegangLijst.where((t) => t.email == e).firstOrNull;
    // Alleen de hoofdbeheerder wijzigt de beheerdersrol; niemand zijn eigen
    // rechten (ook in de rules afgedwongen).
    final magRol = sessie.hoofdbeheerder;
    final rolNu = oud.any((e) => huidig(e)?.beheerder == true);
    for (final e in oud.difference(nieuw)) {
      final t = huidig(e);
      if (e == sessie.email || t?.hoofdbeheerder == true) continue;
      if (t?.beheerder == true && !magRol) continue;
      repo.verwijderToegang(e);
    }
    for (final e in nieuw) {
      final t = huidig(e);
      if (e == sessie.email) continue; // eigen toegang blijft zoals hij is
      repo.bewaarToegang(Toegang(
        email: e,
        lidId: id,
        beheerder: magRol ? _beheerder : (t?.beheerder ?? rolNu),
        hoofdbeheerder: t?.hoofdbeheerder ?? false,
      ));
    }
    if (widget.aanvraag != null) repo.verwijderAanvraag(widget.aanvraag!.email);
    Navigator.pop(context);
  }

  Future<void> _verwijder() async {
    final s = context.s;
    final ja = await bevestig(context,
        s: s,
        donker: context.donker,
        titel: s.lidVerwijderenVraag,
        tekst: s.lidVerwijderenUitleg,
        jaTekst: s.verwijderen,
        gevaarlijk: true);
    if (!ja || !mounted) return;
    final sessie = context.sessie;
    for (final t in sessie.toegangLijst.where((t) => t.lidId == widget.lid!.id)) {
      if (t.email == sessie.email || t.hoofdbeheerder) continue;
      if (t.beheerder && !sessie.hoofdbeheerder) continue;
      sessie.repo.verwijderToegang(t.email);
    }
    sessie.repo.verwijderLid(widget.lid!.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return Scaffold(
      appBar: GolfAppBar(
        title: Text(widget.lid?.naam ?? s.lidToevoegen),
        actions: [
          if (widget.lid != null)
            IconButton(
                tooltip: s.verwijderen,
                icon: const Icon(Icons.delete_outline),
                onPressed: _verwijder),
        ],
      ),
      body: Begrensd(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _naam,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: s.naam),
                validator: (v) => (v ?? '').trim().isEmpty ? s.verplicht : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hi,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: InputDecoration(labelText: s.handicapIndex),
                validator: (v) => leesHi(v ?? '') == null ? s.ongeldigeHi : null,
              ),
              Label(s.geslacht),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'm', label: Text(s.heer)),
                  ButtonSegment(value: 'v', label: Text(s.dame)),
                ],
                selected: {_geslacht},
                showSelectedIcon: false,
                onSelectionChanged: (v) => setState(() => _geslacht = v.first),
              ),
              Label(s.standaardTee),
              Wrap(spacing: 6, runSpacing: 6, children: [
                // Kleuren uit de banen, zodat de tee altijd herkend wordt.
                for (final k in {
                  for (final b in context.sessie.banen) ...b.teeKleuren,
                  'geel', 'rood', _tee,
                })
                  ChoiceChip(
                    label: Text(k),
                    selected: _tee == k,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _tee = k),
                  ),
              ]),
              Label(s.emailGoogle),
              for (var i = 0; i < _emails.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    controller: _emails[i],
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'E-mail',
                      suffixIcon: _emails.length > 1
                          ? IconButton(
                              tooltip: s.verwijderen,
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() => _emails.removeAt(i)),
                            )
                          : null,
                    ),
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) return null;
                      return emailRe.hasMatch(t) ? null : s.ongeldigEmail;
                    },
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('E-mail'),
                  onPressed: () => setState(() => _emails.add(TextEditingController())),
                ),
              ),
              Builder(builder: (context) {
                final sessie = context.sessie;
                final eigen = widget.lid != null && widget.lid!.id == sessie.lidId;
                final hoofd = widget.lid != null &&
                    sessie.toegangLijst
                        .any((t) => t.lidId == widget.lid!.id && t.hoofdbeheerder);
                final mag = sessie.hoofdbeheerder && !eigen;
                return SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(hoofd ? s.hoofdbeheerder : s.beheerder),
                  subtitle: mag ? null : Text(s.alleenHoofdbeheerder),
                  value: _beheerder,
                  onChanged: mag ? (v) => setState(() => _beheerder = v) : null,
                );
              }),
              const SizedBox(height: 16),
              FilledButton(onPressed: _bewaar, child: Text(s.opslaan)),
            ],
          ),
        ),
      ),
    );
  }
}
