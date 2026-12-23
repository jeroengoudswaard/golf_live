import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../services/flights.dart';
import '../../services/ronde_bouwer.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/buttons.dart';
import '../../widgets/golf_widgets.dart';
import 'flights_scherm.dart';

/// Stap 1: spelers kiezen uit de ledenlijst (jij staat al aan).
/// Met [opzet] uit een bestaande ronde: "Ronde aanpassen".
class SpelersKiezenScherm extends StatefulWidget {
  const SpelersKiezenScherm({super.key, this.opzet});
  final RondeOpzet? opzet;
  @override
  State<SpelersKiezenScherm> createState() => _SpelersKiezenSchermState();
}

class _SpelersKiezenSchermState extends State<SpelersKiezenScherm> {
  late final RondeOpzet _opzet = widget.opzet ?? RondeOpzet();
  String _zoek = '';
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    if (_opzet.bestaand != null) return;
    final id = context.sessie.lidId;
    if (id != null && context.sessie.lidVan(id) != null) _opzet.spelers.add(id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    return Scaffold(
      appBar: GolfAppBar(
          title: Text(_opzet.bestaand == null ? s.spelers : s.rondeAanpassen)),
      body: ListenableBuilder(
        listenable: sessie,
        builder: (context, _) {
          final leden = sessie.leden
              .where((l) => l.naam.toLowerCase().contains(_zoek.toLowerCase()))
              .toList();
          // Spelers van de vorige ronde in de groep die nog lid zijn.
          final vorige = _opzet.bestaand != null || sessie.rondes.isEmpty
              ? const <String>[]
              : [
                  for (final id in sessie.rondes.first.spelers.keys)
                    if (sessie.lidVan(id) != null) id
                ];
          final alsVorige = vorige.isNotEmpty &&
              (vorige.length != _opzet.spelers.length ||
                  !vorige.every(_opzet.spelers.contains));
          return Begrensd(
            child: Column(children: [
              const SizedBox(height: 12),
              if (sessie.leden.length > 8)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    decoration: InputDecoration(
                        labelText: s.zoeken, prefixIcon: const Icon(Icons.search)),
                    onChanged: (v) => setState(() => _zoek = v),
                  ),
                ),
              if (alsVorige)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: TextButton.icon(
                      icon: const Icon(Icons.history),
                      label: Text(s.zelfdeAlsVorige),
                      onPressed: () => setState(() => _opzet.spelers
                        ..clear()
                        ..addAll(vorige)),
                    ),
                  ),
                ),
              Expanded(
                child: sessie.leden.isEmpty
                    ? Center(
                        child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(s.geenLeden,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppKleuren.tekstZacht(d))),
                      ))
                    : ListView.builder(
                        itemCount: leden.length,
                        itemBuilder: (context, i) {
                          final l = leden[i];
                          final aan = _opzet.spelers.contains(l.id);
                          final hi = l.handicapIndex < 0
                              ? '+${(-l.handicapIndex).toStringAsFixed(1)}'
                              : l.handicapIndex.toStringAsFixed(1);
                          // Eén regel per speler: naam met de HI erachter.
                          return CheckboxListTile(
                            value: aan,
                            dense: true,
                            visualDensity: const VisualDensity(vertical: -3),
                            title: Text.rich(TextSpan(children: [
                              TextSpan(
                                  text: l.naam,
                                  style: TextStyle(
                                      color: AppKleuren.tekst(d),
                                      fontSize: AppMaten.fsGroot,
                                      fontWeight: FontWeight.w600)),
                              TextSpan(
                                  text: '   HI $hi',
                                  style: TextStyle(
                                      color: AppKleuren.tekstMos(d),
                                      fontSize: AppMaten.fsBasis,
                                      fontWeight: FontWeight.w400)),
                            ])),
                            onChanged: (v) => setState(() {
                              if (v == true) {
                                _opzet.spelers.add(l.id);
                              } else {
                                _opzet.spelers.remove(l.id);
                              }
                            }),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  donker: d,
                  breed: true,
                  tekst: '${s.volgende} · ${s.nGekozen(_opzet.spelers.length)}',
                  onPressed: _opzet.spelers.isEmpty
                      ? null
                      : () {
                          // Aanpassen: indeling houden, alleen bijwerken.
                          _opzet.flights = _opzet.bestaand == null
                              ? husselFlights(_opzet.spelers)
                              : pasFlightsAan(_opzet.flights, _opzet.spelers);
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => FlightsScherm(opzet: _opzet)));
                        },
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

/// "Ronde aanpassen" (maker of beheerder, open ronde): dezelfde drie stappen,
/// gevuld met de ronde zoals hij nu is.
void openAanpassen(BuildContext context, Ronde r) {
  Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => SpelersKiezenScherm(opzet: RondeOpzet.uitRonde(r))));
}
