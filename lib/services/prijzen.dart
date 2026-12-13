// Prijzenverdeling (CLAUDE.md "Spelen om geld"). Bedragen in euro bij een
// inleg van € 5; andere inleg: × inleg / 5. Alles in centen.

/// Tabel tot en met 20 deelnemers (bij € 5 inleg, in euro).
const Map<int, List<int>> kPrijzenTabel = {
  3: [10, 5],
  4: [10, 10],
  5: [15, 10],
  6: [15, 10, 5],
  7: [20, 10, 5],
  8: [25, 10, 5],
  9: [25, 15, 5],
  10: [30, 15, 5],
  11: [35, 15, 5],
  12: [35, 20, 5],
  13: [40, 20, 5],
  14: [40, 25, 5],
  15: [45, 25, 5],
  16: [50, 25, 5],
  17: [50, 30, 5],
  18: [55, 30, 5],
  19: [55, 35, 5],
  20: [60, 35, 5],
};

const int kMinDeelnemers = 3;
const int kMaxDeelnemers = 40;

int _naarVijf(double euro) => (euro / 5).round() * 5;

/// Verdeling in euro bij € 5 inleg. Boven de 20 (een groep van 30 moet ook
/// kunnen spelen) de verhouding van de rij voor 20: 1e 60 %, 3e 5 %
/// (minstens € 5), 2e de rest; alles in veelvouden van € 5.
List<int>? verdelingInEuro(int deelnemers) {
  if (deelnemers < kMinDeelnemers || deelnemers > kMaxDeelnemers) return null;
  final vast = kPrijzenTabel[deelnemers];
  if (vast != null) return vast;
  final pot = deelnemers * 5;
  final eerste = _naarVijf(pot * 0.60);
  final derde = _naarVijf(pot * 0.05).clamp(5, pot);
  return [eerste, pot - eerste - derde, derde];
}

/// Prijzen per plaats in centen, of null als er geen automatische verdeling
/// is (minder dan 3 of meer dan 40 deelnemers, of geen inleg).
List<int>? prijzenInCenten(int deelnemers, int inlegCenten) {
  if (inlegCenten <= 0) return null;
  final e = verdelingInEuro(deelnemers);
  if (e == null) return null;
  // Elk bedrag is een veelvoud van 5: euro × 100 × inleg / 500 is geheel.
  return [for (final b in e) b ~/ 5 * inlegCenten];
}

/// Verdeel [totaal] centen eerlijk over [n] personen; de eerste krijgen de
/// overgebleven centen.
List<int> verdeelCenten(int totaal, int n) {
  if (n <= 0) return const [];
  final basis = totaal ~/ n;
  final rest = totaal - basis * n;
  return [for (var i = 0; i < n; i++) basis + (i < rest ? 1 : 0)];
}
