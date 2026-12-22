import '../models/models.dart';
import '../services/auth_fouten.dart';
import '../services/stand.dart';

enum AppTaal { nederlands, engels }

/// Alle UI-teksten, NL en EN. `_t(nl, en)` houdt beide talen naast elkaar,
/// zodat een ontbrekende vertaling direct opvalt.
class AppStrings {
  final AppTaal taal;
  const AppStrings(this.taal);

  bool get nl => taal == AppTaal.nederlands;
  String _t(String nl, String en) => this.nl ? nl : en;

  // ── Algemeen ──────────────────────────────────────────────────────────────
  String get startMislukt => _t('Golf Live kon niet starten', 'Golf Live could not start');
  String get startMisluktUitleg => _t(
      'Maak een screenshot van dit scherm en stuur die naar de beheerder.',
      'Take a screenshot of this screen and send it to the admin.');
  String get appNaam => 'Golf Live';
  String get annuleren => _t('Annuleren', 'Cancel');
  String get opslaan => _t('Opslaan', 'Save');
  String get verwijderen => _t('Verwijderen', 'Delete');
  String get volgende => _t('Volgende', 'Next');
  String get sluiten => _t('Sluiten', 'Close');
  String get terug => _t('Terug', 'Back');
  String get klaar => _t('Klaar', 'Done');
  String get ok => 'OK';
  String get bewaren => _t('Bewaren', 'Save');
  String get zoeken => _t('Zoeken', 'Search');
  String get mislukt => _t('Dat lukte niet. Probeer het opnieuw.',
      'That did not work. Please try again.');
  String get geenRechten => _t('Geen rechten voor deze wijziging.',
      'You are not allowed to make this change.');
  String get geenVerbinding => _t('Geen verbinding. Wat je invoert wordt later verstuurd.',
      'No connection. What you enter will be sent later.');

  static const _maandenNl = [
    'januari', 'februari', 'maart', 'april', 'mei', 'juni', 'juli',
    'augustus', 'september', 'oktober', 'november', 'december'
  ];
  static const _maandenEn = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December'
  ];

  String datum(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final nu = DateTime.now();
    final jaar = d.year != nu.year ? ' ${d.year}' : '';
    return nl
        ? '${d.day} ${_maandenNl[d.month - 1]}$jaar'
        : '${_maandenEn[d.month - 1]} ${d.day}$jaar';
  }

  /// Korte datum: "14 dec" / "Dec 14" (met jaar als dat niet dit jaar is).
  String datumKort(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final jaar = d.year != DateTime.now().year ? ' ${d.year}' : '';
    final m = nl
        ? _maandenNl[d.month - 1].substring(0, 3).replaceFirst('maa', 'mrt')
        : _maandenEn[d.month - 1].substring(0, 3);
    return nl ? '${d.day} $m$jaar' : '$m ${d.day}$jaar';
  }

  /// Bedrag in centen: "€ 5", "€ 7,50" / "€5", "€7.50".
  String euro(int centen) {
    final neg = centen < 0;
    final c = centen.abs();
    final e = c ~/ 100;
    final r = c % 100;
    final bedrag = r == 0
        ? '$e'
        : '$e${nl ? ',' : '.'}${r.toString().padLeft(2, '0')}';
    return '${neg ? '−' : ''}€${nl ? ' ' : ''}$bedrag';
  }

  String lijstNamen(List<String> n) {
    if (n.isEmpty) return '';
    if (n.length == 1) return n.first;
    return '${n.sublist(0, n.length - 1).join(', ')} ${_t('en', 'and')} ${n.last}';
  }

  String plaats(int p) => nl ? '${p}e' : _rangEn(p);
  String _rangEn(int p) {
    if (p % 100 >= 11 && p % 100 <= 13) return '${p}th';
    return switch (p % 10) { 1 => '${p}st', 2 => '${p}nd', 3 => '${p}rd', _ => '${p}th' };
  }

  // ── Inloggen en toegang ───────────────────────────────────────────────────
  String get tagline => _t('Live scores voor de groep', 'Live scores for the group');
  String get inloggenMetGoogle => _t('Inloggen met Google', 'Sign in with Google');
  String get inloggenMislukt => _t('Inloggen lukte niet.', 'Sign-in failed.');
  String get testInloggen => _t('Test: inloggen als', 'Test: sign in as');
  String geenToegang(String email) => _t(
      '$email heeft geen toegang. Vraag de beheerder om je toe te voegen.',
      '$email has no access. Ask the admin to add you.');
  String get toegangOnbekend => _t('Je toegang kon niet worden gecontroleerd. Controleer je verbinding.',
      'Your access could not be checked. Check your connection.');
  String get of => _t('of', 'or');
  String get email => _t('E-mail', 'Email');
  String get wachtwoord => _t('Wachtwoord', 'Password');
  String get inloggen => _t('Inloggen', 'Sign in');
  String get eersteKeer =>
      _t('Eerste keer of wachtwoord kwijt?', 'First time or forgot password?');
  String get wachtwoordMailTitel => _t('Wachtwoord instellen', 'Set a password');
  String get stuurMail => _t('Stuur mail', 'Send email');
  String wachtwoordMailVerstuurd(String email) => _t(
      'We hebben een mail gestuurd naar $email. Kies via de link een wachtwoord en log daarna hier in.',
      'We sent an email to $email. Choose a password via the link, then sign in here.');
  String bevestigMailVerstuurd(String email) => _t(
      'Bevestig eerst je e-mailadres via de link die we naar $email hebben gestuurd.',
      'First confirm your email address via the link we sent to $email.');
  String get geenGeldigAdres => _t('Vul een geldig e-mailadres in', 'Enter a valid email address');
  String authFout(AuthFout f) => switch (f) {
        AuthFout.onjuist =>
          _t('E-mail of wachtwoord klopt niet.', 'Email or password is incorrect.'),
        AuthFout.ongeldigAdres => geenGeldigAdres,
        AuthFout.teVaak => _t('Te veel pogingen. Probeer het over een paar minuten opnieuw.',
            'Too many attempts. Try again in a few minutes.'),
        AuthFout.geenVerbinding =>
          _t('Geen verbinding. Probeer het opnieuw.', 'No connection. Try again.'),
        AuthFout.gebruikGoogle => _t('Dit is een Google-adres: gebruik "Inloggen met Google".',
            'This is a Google address: use "Sign in with Google".'),
        AuthFout.overig => inloggenMislukt,
      };
  String get afmelden => _t('Afmelden', 'Sign out');
  String get anderAccount => _t('Ander account', 'Other account');
  String get lidOntbreekt => _t(
      'Je account is gekoppeld aan een lid dat niet meer bestaat. Vraag de beheerder.',
      'Your account is linked to a member that no longer exists. Ask the admin.');

  // ── Start ─────────────────────────────────────────────────────────────────
  String get nuBezig => _t('Nu bezig', 'In progress');
  String get scoreInvoeren => _t('Score invoeren', 'Enter scores');
  String get bekijkLeaderboard => _t('Bekijk leaderboard', 'View leaderboard');
  String get nieuweRonde => _t('Nieuwe ronde', 'New round');
  String get eerder => _t('Eerder', 'Earlier');
  String gewonnen(List<String> namen) => namen.isEmpty
      ? ''
      : namen.length == 1
          ? _t('${namen.first} won', '${namen.first} won')
          : _t('${lijstNamen(namen)} wonnen', '${lijstNamen(namen)} won');
  String get instellingen => _t('Instellingen', 'Settings');
  String nSpelers(int n) => _t('$n spelers', '$n players');
  String jouwFlightHole(int h) => _t('jouw flight: hole $h', 'your flight: hole $h');
  String get geenRondesTitel => _t('Nog geen rondes', 'No rounds yet');

  String vorm(Vorm v) => switch (v) {
        Vorm.stableford => 'Stableford',
        Vorm.strokeplay => 'Strokeplay',
      };

  // ── Nieuwe ronde ─────────────────────────────────────────────────────────
  String get spelers => _t('Spelers', 'Players');
  String nGekozen(int n) => _t('$n gekozen', '$n selected');
  String get geenLeden => _t('Nog geen leden. De beheerder voegt ze toe in Meer.',
      'No members yet. The admin adds them in More.');
  String get flights => 'Flights';
  String flight(int n) => 'Flight $n';
  String get husselen => _t('Husselen', 'Shuffle');
  String get zelfdeAlsVorige => _t('Zelfde als vorige keer', 'Same as last time');
  String get ronde => _t('Ronde', 'Round');
  String get baan => _t('Baan', 'Course');
  String get kiesBaan => _t('Kies een baan', 'Choose a course');
  String holesKeuze(HolesKeuze h) => switch (h) {
        HolesKeuze.h18 => '18 holes',
        HolesKeuze.voor9 => _t('Voor 9', 'Front 9'),
        HolesKeuze.achter9 => _t('Achter 9', 'Back 9'),
      };
  String get holes => 'Holes';
  String get holeKop => 'Hole';
  String get spelvorm => _t('Spelvorm', 'Format');
  String get maximum => _t('Maximum', 'Maximum');
  String get whsMaximum => _t('WHS-maximum', 'WHS maximum');
  String get geenMaximum => _t('Geen maximum', 'No maximum');
  String get gelijkeStandRegels => _t('Gelijke stand', 'Tie-break');
  String beslisser(Beslissing b) => switch (b) {
        Beslissing.laatste3 => _t('Laatste 3 holes', 'Last 3 holes'),
        Beslissing.laatste6 => _t('Laatste 6 holes', 'Last 6 holes'),
        Beslissing.laatste9 => _t('Laatste 9 holes', 'Last 9 holes'),
        Beslissing.laatsteHole => _t('Laatste hole', 'Last hole'),
        Beslissing.handicap =>
          _t('Laagste playing handicap', 'Lowest playing handicap'),
      };

  /// Korte samenvatting, bv. "Laatste 9 › 6 › 3 › 1 › PH".
  String beslisSamenvatting(List<Beslissing> lijst) {
    if (lijst.isEmpty) return _t('Plaats delen', 'Share the place');
    var gezien = false;
    final delen = <String>[];
    for (final b in lijst) {
      if (b == Beslissing.handicap) {
        delen.add(ph);
        continue;
      }
      final n = switch (b) {
        Beslissing.laatste3 => 3,
        Beslissing.laatste6 => 6,
        Beslissing.laatste9 => 9,
        _ => 1,
      };
      delen.add(gezien ? '$n' : _t('laatste $n', 'last $n'));
      gezien = true;
    }
    final t = delen.join(' › ');
    return t[0].toUpperCase() + t.substring(1);
  }
  String get teesEnPh => _t('Tees en playing handicaps', 'Tees and playing handicaps');
  String get inleg => _t('Inleg', 'Entry fee');
  String get nietOmGeld => _t('Niet om geld', 'Not for money');
  String pot(int c) => _t('Pot ${euro(c)}', 'Pot ${euro(c)}');
  String prijzenRegel(List<int> p) =>
      [for (var i = 0; i < p.length; i++) '${plaats(i + 1)} ${euro(p[i])}']
          .join(' · ');
  String geenVerdeling(int n) => _t(
      'Geen automatische verdeling bij $n spelers',
      'No automatic split with $n players');
  String maandKort(int m) => (nl
      ? const ['jan', 'feb', 'mrt', 'apr', 'mei', 'jun', 'jul', 'aug', 'sep', 'okt', 'nov', 'dec']
      : const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'])[m - 1];
  String get startRonde => _t('Start ronde', 'Start round');
  String get opties => _t('Opties', 'Options');
  String get rondeAanpassen => _t('Ronde aanpassen', 'Edit round');
  String spelersEruit(List<String> namen) => _t(
      '${lijstNamen(namen)} uit de ronde halen?',
      'Remove ${lijstNamen(namen)} from the round?');
  String get scoresVervallen => _t('Hun ingevoerde scores vervallen.',
      'Their entered scores will be lost.');
  String get nieuweFlight => _t('Sleep hierheen voor een nieuwe flight',
      'Drag here for a new flight');
  String get baanOnvolledig => _t('Par en SI van deze baan zijn nog niet compleet.',
      'Par and SI of this course are not complete yet.');
  String get geenBanen => _t('Nog geen banen. De beheerder voegt ze toe in Meer.',
      'No courses yet. The admin adds them in More.');
  String get benadering9 => _t('≈ 9 holes: helft van de 18-holes CR en par',
      '≈ 9 holes: half of the 18-hole CR and par');
  String get tees => 'Tees';

  // ── Ronde: navigatie ──────────────────────────────────────────────────────
  String get invoeren => _t('Invoeren', 'Scores');
  String get leaderboard => 'Leaderboard';
  String get meer => _t('Meer', 'More');

  // ── Invoer ────────────────────────────────────────────────────────────────
  String hole(int n) => 'Hole $n';
  String parSi(int par, int si) => 'Par $par · SI $si';
  String get offline => 'Offline';
  String get versturen => _t('Versturen…', 'Sending…');
  String get gestopt => _t('Gestopt', 'Stopped');
  String get tienOfMeer => _t('10 of meer', '10 or more');
  String get score => 'Score';
  String scorekaartVan(String n) => _t('Scorekaart van $n', 'Scorecard of $n');
  String scoreVan(String n) => _t('Score van $n', 'Score of $n');
  String slagenSem(int n) => _t('$n handicapslagen', '$n handicap strokes');
  String maximumSem(int n) => _t('$n, maximum', '$n, maximum');
  String opgepakt(int n) => _t('Opgepakt, telt als $n', 'Picked up, counts as $n');
  String get wissen => _t('Wissen', 'Clear');
  String get zelfInvullen => _t('Zelf invullen', 'Type a score');
  String get geenFlight => _t('Je speelt niet mee in deze ronde.',
      'You are not playing in this round.');
  String get alleenLezen => _t('Alleen lezen', 'Read only');

  // ── Scorekaart ────────────────────────────────────────────────────────────
  String get par => 'Par';
  String get si => 'SI';
  String get punten => _t('Punten', 'Points');
  String get uit => _t('Uit', 'Out');
  String get inn => 'In';
  String get totaal => _t('Totaal', 'Total');
  String get ph => 'PH';

  /// Playing handicap met slagencorrectie: "PH 6 (−2)".
  String phMet(int ph, int correctie) =>
      correctie == 0 ? 'PH $ph' : 'PH $ph (−$correctie)';
  String get slagMinder => _t('1 slag minder', '1 stroke less');
  String get slagMeer => _t('1 slag meer', '1 stroke more');
  String naHoles(int n) => _t('na $n holes', 'after $n holes');
  String naHole1(int n) => n == 1 ? _t('na 1 hole', 'after 1 hole') : naHoles(n);
  String puntenNa(int p, int n, String tp) =>
      _t('$p punten ${naHole1(n)}: $tp', '$p points ${naHole1(n)}: $tp');
  String slagenNa(int b, int n, String tp) =>
      _t('$b slagen ${naHole1(n)}: $tp', '$b strokes ${naHole1(n)}: $tp');
  String get spelerStopt => _t('Speler stopt', 'Player stops');
  String get speeltTochDoor => _t('Speelt toch door', 'Continues playing');
  String get keuzeWijzigen => _t('Keuze wijzigen', 'Change choice');

  // ── Speler stopt ──────────────────────────────────────────────────────────
  String stoptNa(String naam, int n) => n == 0
      ? _t('$naam begint niet', '$naam does not start')
      : _t('$naam stopt na hole $n', '$naam stops after hole $n');
  String get doetMee => _t('Doet mee om de prijzen', 'Plays for the prizes');
  String doetMeeUitleg(bool pureStroke, Vorm v) => pureStroke
      ? _t('Betaalt inleg. Krijgt NR en kan niet winnen.',
          'Pays the entry fee. Gets NR and cannot win.')
      : v == Vorm.stableford
          ? _t('Betaalt inleg en kan winnen. Niet gespeelde holes: 0 punten.',
              'Pays the entry fee and can win. Holes not played: 0 points.')
          : _t('Betaalt inleg en kan winnen. Niet gespeelde holes: WHS-maximum.',
              'Pays the entry fee and can win. Holes not played: WHS maximum.');
  String get doetNietMee => _t('Doet niet mee', 'Does not play for prizes');
  String get doetNietMeeUitleg => _t(
      'Betaalt niets. Blijft zonder prijs op het leaderboard.',
      'Pays nothing. Stays on the leaderboard without a prize.');
  String get bevestigen => _t('Bevestigen', 'Confirm');

  // ── Leaderboard ───────────────────────────────────────────────────────────
  String get voorlopig => _t('Voorlopig', 'Provisional');
  String get eindstand => _t('Eindstand', 'Final');
  String get nogGeenScores => _t('Nog geen scores', 'No scores yet');
  String puntenN(int n) => _t('$n punten', '$n points');
  String slagenN(int n) => _t('$n slagen', '$n strokes');
  String gestoptNa(int n) => n == 0
      ? _t('niet gestart', 'did not start')
      : _t('gestopt na hole $n', 'stopped after hole $n');
  String get nr => 'NR';
  String get speler => _t('Speler', 'Player');
  String get plusMinPrijs => _t('+/− · Prijs', '+/− · Prize');
  String get plusMin => '+/−';
  String get geenPrijs => _t('geen prijs', 'no prize');
  String gelijkeStand(GelijkeStand g) {
    final p = plaats(g.plaats);
    final op = switch (g.op) {
      Beslissing.laatste3 => _t('op de laatste 3 holes', 'on the last 3 holes'),
      Beslissing.laatste6 => _t('op de laatste 6 holes', 'on the last 6 holes'),
      Beslissing.laatste9 => _t('op de laatste 9 holes', 'on the last 9 holes'),
      Beslissing.laatsteHole => _t('op de laatste hole', 'on the last hole'),
      Beslissing.handicap =>
        _t('op lagere playing handicap', 'on lower playing handicap'),
    };
    return _t(
        '$p plaats: ${g.winnaar} wint van ${g.tweede} $op (${g.waardeWinnaar} – ${g.waardeTweede}).',
        '$p place: ${g.winnaar} beats ${g.tweede} $op (${g.waardeWinnaar} – ${g.waardeTweede}).');
  }

  String get gedeeldePlaats => _t('Gelijke stand: plaats en prijzen gedeeld.',
      'Tie: place and prizes shared.');
  String get rondeAfsluiten => _t('Ronde afsluiten', 'Close round');
  String get afsluitenUitleg => _t('Daarna kan niemand meer scores wijzigen.',
      'After that nobody can change scores.');
  String nogBezig(int n) => n == 1
      ? _t('Nog 1 speler bezig', '1 player still playing')
      : _t('Nog $n spelers bezig', '$n players still playing');
  String get heropenen => _t('Ronde heropenen', 'Reopen round');
  String get rondeVerwijderen => _t('Ronde verwijderen', 'Delete round');
  String get rondeVerwijderenVraag => _t('Ronde verwijderen?', 'Delete round?');
  String get rondeVerwijderenUitleg => _t('Alle scores van deze ronde gaan weg.',
      'All scores of this round will be deleted.');
  String get rondeWeg => _t('Deze ronde bestaat niet meer.', 'This round no longer exists.');

  // ── Wie betaalt wie ───────────────────────────────────────────────────────
  String get wieBetaaltWie => _t('Wie betaalt wie', 'Who pays whom');
  String krijgt(String naam, int c) => _t('$naam krijgt ${euro(c)}', '$naam receives ${euro(c)}');
  String van(String naam, int c) => _t('${euro(c)} van $naam', '${euro(c)} from $naam');
  String jijBetaalt(String naam, int c) =>
      _t('Jij betaalt ${euro(c)} aan $naam', 'You pay ${euro(c)} to $naam');
  String jijKrijgt(String naam, int c) =>
      _t('Jij krijgt ${euro(c)} van $naam', 'You receive ${euro(c)} from $naam');
  String get jijQuitte => _t('Jij hoeft niets te betalen of te ontvangen.',
      'You do not pay or receive anything.');
  String get jij => _t('Jij', 'You');
  String get geenBetalingen => _t('Niemand hoeft iets te betalen.', 'Nobody needs to pay.');

  // ── Meer ──────────────────────────────────────────────────────────────────
  String get taalLabel => _t('Taal', 'Language');
  String get telefoon => _t('Telefoon', 'Phone');
  String get thema => _t('Thema', 'Theme');
  String get licht => _t('Licht', 'Light');
  String get donker => _t('Donker', 'Dark');
  String get account => 'Account';
  String get beheer => _t('Beheer', 'Admin');
  String get playingHandicap => 'Playing handicap';
  String get leden => _t('Leden', 'Members');
  String get banen => _t('Banen', 'Courses');
  String get mijnHandicap => _t('Mijn handicap', 'My handicap');
  String get vanafVolgendeRonde => _t('Telt vanaf de volgende ronde.',
      'Counts from the next round.');
  String get dezeRonde => _t('Deze ronde', 'This round');
  String get alleenMakerOfBeheerder => _t('Alleen de maker of een beheerder kan dit wijzigen.',
      'Only the creator or an admin can change this.');
  String get verschillendeTees => _t('Verschillende tees', 'Different tees');

  // Groepen
  String get groep => _t('Groep', 'Group');
  String get groepKiezen => _t('Groep kiezen', 'Choose group');
  String get nieuweGroep => _t('Nieuwe groep', 'New group');
  String get nieuweGroepSub => _t('Bijvoorbeeld een toernooi met andere spelers',
      'For example a tournament with other players');
  String get nieuweGroepUitleg => _t(
      'Jij wordt beheerder en voegt zelf de spelers toe. Je huidige groep blijft zoals hij is.',
      'You become the admin and add the players yourself. Your current group stays as it is.');
  String get groepsnaam => _t('Naam van de groep', 'Group name');
  String get maken => _t('Maken', 'Create');
  String groepGemaakt(String naam) => _t('$naam is gemaakt. Voeg spelers toe in Meer › Leden.',
      '$naam has been created. Add players in More › Members.');
  String get tee => 'Tee';
  String teeNaam(String kleur, bool isHeren) =>
      '${kleurNaam(kleur)} · ${isHeren ? heren : dames}';

  /// Teekleur met hoofdletter: "geel" → "Geel".
  String kleurNaam(String kleur) =>
      kleur.isEmpty ? kleur : kleur[0].toUpperCase() + kleur.substring(1);
  String anderGeslacht(List<String> namen) => _t(
      '${lijstNamen(namen)} ${namen.length == 1 ? 'speelt' : 'spelen'} normaal van een andere tee (heren/dames). Verschillende tees aanzetten?',
      '${lijstNamen(namen)} normally ${namen.length == 1 ? 'plays' : 'play'} from other tees (men/women). Turn on different tees?');
  String get aanzetten => _t('Aanzetten', 'Turn on');
  String get zoLaten => _t('Zo laten', 'Keep as is');
  String get alleenHoofdbeheerder => _t('Alleen de hoofdbeheerder wijzigt beheerders.',
      'Only the main admin changes admins.');
  String get hoofdbeheerder => _t('Hoofdbeheerder', 'Main admin');

  String versie(String v) => 'Golf Live v$v';

  // ── Leden ─────────────────────────────────────────────────────────────────
  String get lidToevoegen => _t('Lid toevoegen', 'Add member');
  String get naam => _t('Naam', 'Name');
  String get handicapIndex => 'Handicap index';
  String get geslacht => _t('Geslacht', 'Gender');
  String get heer => _t('Heer', 'Man');
  String get dame => _t('Dame', 'Woman');
  String get standaardTee => _t('Standaard tee', 'Default tee');
  String get emailGoogle => _t('E-mail (Google of eigen adres)', 'Email (Google or own address)');
  String get beheerder => _t('Beheerder', 'Admin');
  String get lidVerwijderenVraag => _t('Lid verwijderen?', 'Delete member?');
  String get lidVerwijderenUitleg => _t('Oude rondes blijven zoals ze zijn.',
      'Old rounds stay as they are.');
  String get ongeldigeHi => _t('Tussen −10 en 54', 'Between −10 and 54');
  String get verplicht => _t('Verplicht', 'Required');
  String get ongeldigEmail => _t('Geen geldig e-mailadres', 'Not a valid email');
  String get geenEmail => _t('nog geen e-mail', 'no email yet');
  String get jezelfBeheerder => _t('Je kunt jezelf geen beheerder afnemen.',
      'You cannot remove your own admin role.');

  // ── Banen ─────────────────────────────────────────────────────────────────
  String get baanToevoegen => _t('Baan toevoegen', 'Add course');
  String get uitNederlandseLijst => _t('Uit de Nederlandse lijst', 'From the Dutch list');
  String get zelfInvoeren => _t('Zelf invoeren', 'Enter manually');
  String get zoekBaan => _t('Zoek een baan', 'Search a course');
  String get holesInvullen => _t('Holes invullen', 'Enter holes');
  String get parEnSiOntbreekt => _t('Par en SI nog invullen', 'Par and SI still to enter');
  String get teeToevoegen => _t('Tee toevoegen', 'Add tee');
  String get kleur => _t('Kleur', 'Colour');
  String get heren => _t('Heren', 'Men');
  String get dames => _t('Dames', 'Women');
  String get cr => 'CR';
  String get sr => 'SR';
  String parSomWaarschuwing(int som, int par) => _t(
      'Par van de holes samen is $som, de tee heeft par $par.',
      'Par of the holes adds up to $som, the tee has par $par.');
  String get parVoorstel => _t(
      'Par is een voorstel op afstand. Controleer met de scorekaart.',
      'Par is suggested from distance. Check with the scorecard.');
  String get baanVerwijderenVraag => _t('Baan verwijderen?', 'Delete course?');
  String get damesAnders => _t('Dames anders', 'Different for women');
  String get siNogVrij => _t('Kies SI', 'Choose SI');
  String get siUitleg9 => _t('Voor 9 en achter 9: gebruik CR/SR van de tee',
      'Front and back 9: uses the tee CR/SR');
  String get rating9 => _t('9-holes rating (optioneel)', '9-hole rating (optional)');
  String get voor9Kort => '1–9';
  String get achter9Kort => '10–18';
}
