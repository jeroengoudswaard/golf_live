# Golf Live — CLAUDE.md

Simpele live-scoring app voor onze golfgroep (vervanger van GameBook).
Werknaam "Golf Live", repo `golf_live`.

## Basis
- Flutter/Dart. Web (PWA) eerst, zodat ook iPhones meedoen; daarna Android.
- Ontwerp: gelijk aan `gym_tracker_app` (neem `theme/app_theme.dart`, `AppMaten`
  en `widgets/common/` over). Licht en donker (standaard volgens telefoon,
  kiesbaar), Roboto.
- Talen: NL en EN (`l10n/app_strings.dart`, zoals Gym Tracker). Standaard de
  taal van de telefoon: Nederlands → NL, al het andere → EN. Kiesbaar in Meer
  (Telefoon / Nederlands / English). Geen losse teksten in widgets.
- App-ikoon: `assets/app_icon.png` (1024×1024, scorekaart met tee op
  donkergroen, vierkant zonder eigen afgeronde hoeken). Maken uit een bron:
  `tool/icoon_hoeken.py` (vult afgeronde hoeken met groen) en
  `tool/icoon_maken.py` (Android-mipmaps, adaptive foreground met de tekening
  op 66%, `web/icons` incl. maskable op 74% en apple-180, favicon).
- Accent blauw: donker `#4DA3FF` → `#38BDF8`, licht `#1B66C9` (effen, witte tekst).
  Blauw is de hoofdkleur. Geen losse hexwaarden buiten het thema.
- Kopband: hoofdschermen (Start, Invoer, Leaderboard, Meer) hebben bovenaan
  een blauwe band met verloop (`KopBand`), witte tekst en afgeronde onderkant,
  zonder watermerk; subschermen dezelfde kleur in de balk (`GolfAppBar`).
  Inlogscherm: hetzelfde verloop, knoppen op een kaart onderaan. Onderbalk:
  verhoogde kaart, actieve tab als blauw pilletje.
- Kleuraccenten met functie: medailles (goud/zilver/brons) voor plaats 1–3,
  prijzen in een groen label, datumtegel bij eerdere rondes.
- Lettergroottes, één rol per grootte: 22 titel, 20 cijfers (toetsen,
  scorevak, +/−), 16 hoofdtekst (namen), 14 bijtekst, 12 alleen tabbalk en
  badges (32 alleen het inlogscherm). Geen andere groottes.
- State: `ChangeNotifier` + singletons, `ListenableBuilder`. Modellen met
  handgeschreven toJson/fromJson. Geen Riverpod, freezed of build_runner.

## Firebase
- Bestaand project `strokes-gained-91d78` (ook van Strokes Gained en Gym Tracker):
  Firestore + Auth met Google. Neem `auth_service.dart` als voorbeeld.
- Alle collecties krijgen de prefix `golf`.
- LET OP: een project heeft één set security rules. Haal eerst de huidige rules
  uit de Firebase-console, voeg de golf-regels toe en publiceer het geheel.
  Nooit een los rules-bestand uit deze repo deployen.
- Firestore offline persistence aan (ook web, daar met één tabblad): invoer werkt zonder bereik en
  synct later.

## Groepen
Meerdere golfgroepen in één database; een groep ziet niets van een andere.
- Lid van één groep: alleen die groep, nergens een keuze of groepsnaam.
- Lid van meer groepen: de app opent de laatst gebruikte groep van die
  telefoon (`golf_laatste_groep`), anders de eerste op naam. Wisselen alleen
  in Meer (tegel met de groepsnaam, sheet "Groep kiezen"); de kopband van
  Start toont dan "naam · groep".
- Elk lid maakt in Meer > "Nieuwe groep" een groep (bv. een eenmalig toernooi)
  en wordt daar hoofdbeheerder en eerste lid (eigen naam, HI, tee); daarna
  voegt hij zelf de spelers toe. Zonder enige groep kan dat niet.
- De beheerder wijzigt de naam in Meer > Beheer > "Naam van de groep".
- De banenbibliotheek is gedeeld door alle groepen.

## Datamodel
Per groep onder `golfGroepen/{groepId}` (`naam`, `maker`, `vanGroep`):
- `…/toegang/{email}`: `email`, `lidId`, `beheerder`, `hoofdbeheerder`. Bepaalt
  wie lid is. De app vindt je groepen met een collection group query op
  `toegang` met `email` = jouw adres.
  Die query heeft een single-field index met **collection group**-scope nodig
  op `toegang.email` (staat aan in Firestore; de emulator controleert indexen
  niet, dus ontbreekt hij, dan werkt het alleen lokaal en geeft de app live
  "toegang kon niet worden gecontroleerd").
- `…/leden/{lidId}`: naam, handicapIndex, geslacht, standaardTee.
- `…/instellingen/groep`: `allowance` (95 of 100), alleen de beheerder wijzigt.
- `…/rondes/{rondeId}` en `…/rondes/{rondeId}/scores/{lidId}`: zie hieronder.

Gedeeld:
- `golfBanen/{baanId}`: naam, `holes[18]{nr, par, si, parDames?, siDames?}`,
  `tees[]{kleur, heren, cr, sr, par, voor9{cr,sr,par}?, achter9{cr,sr,par}?}`,
  `groep` (namens welke groep het laatst bewaard; de rules eisen dat je daar
  beheerder bent).
  Strokes Gained leest deze collectie ook (Stableford gebruikt `naam` en
  `holes[].nr/si/siDames` als echte SI; Google-login, dus de leesregel "elk
  bevestigd account" moet blijven). Velden of die regel wijzigen: ook
  `strokes_gained/lib/services/golf_live_si.dart` nalopen.

Ronde en scores:
- `rondes/{rondeId}`: datum, `maker` (e-mail), baan-snapshot, holes (`voor9|achter9|18`),
  vorm (`stableford|strokeplay`), allowance, `maxScore` (`whs|geen`), `inleg` (in centen), status (`open|klaar`), `wieBetaalt` (standaard true),
  `uitslag{winnaars, gesloten}` (bij afsluiten; de startpagina leest geen scores),
  `beslissers[]` (volgorde gelijke stand),
  `spelers{lidId: naam, hi, tee, cr, sr, par, ph, flight}`, flights,
  `correcties{lidId: 1|2}?` (slagencorrectie; een aparte map en niet in
  `spelers`, omdat de rules geen map kunnen doorlopen en hem zo als geheel
  vergelijken. Een vermelding van iemand die eruit ging blijft staan en telt
  niet).
- `rondes/{rondeId}/scores/{lidId}`: flight, `flightEmails[]`,
  `gestopt{naHole, inPot}?`, `holes{"1": 5}` (in
  pure strokeplay ontbreekt een niet-uitgespeelde hole). Schrijf per hole met een veld-update, niet het hele document.

HI, CR/SR, par en SI worden bij het aanmaken gekopieerd: een latere wijziging
in de bibliotheek verandert oude rondes niet.

CR/SR/par: te importeren uit `strokes_gained/lib/services/nederland_banen.dart`.
Par en SI **per hole** staan daar niet in. Par wordt als voorstel ingevuld uit
de afstand tee → (knik) → green in de banen-CSV's (`courses/` op
jeroengoudswaard.github.io), met dezelfde grenzen als `HoleBouwer.derivePar`
in Strokes Gained: ≤ 200 m par 3, ≤ 430 m par 4, anders par 5. De beheerder
controleert het voorstel met de scorekaart; de som moet gelijk zijn aan de par
van de tee (anders waarschuwing). SI altijd handmatig, nooit schatten.

## Inloggen
- Google-adressen: "Inloggen met Google". Andere adressen: e-mail en
  wachtwoord (provider "E-mail/wachtwoord" staat aan in Firebase).
- Geen "account maken". "Eerste keer of wachtwoord kwijt?": de app maakt zo
  nodig het account aan met een willekeurig wachtwoord, logt meteen uit en
  laat Firebase een mail sturen met een link om een wachtwoord te kiezen.
  Die link bevestigt ook het adres. Altijd dezelfde melding ("mail gestuurd"),
  zodat niemand kan nagaan welke adressen bestaan.
- @gmail.com en @googlemail.com: geen wachtwoord, melding "gebruik Inloggen
  met Google".
- Alleen een bevestigd adres telt als ingelogd. Onbevestigd na inloggen met
  wachtwoord: bevestigingsmail en uitloggen.
- Adressen altijd `trim().toLowerCase()` (app) en `.lower()` (rules).
- Toegang = een `golfGroepen/{groep}/toegang/{email}`-document; de beheerder
  vult het adres in bij het lid. Geen aanvragen. Onbekend adres: melding "Vraag de
  beheerder" op het inlogscherm en uitloggen.
- Firebase-fouten worden vaste teksten (`services/auth_fouten.dart`, getest);
  onbekend account en verkeerd wachtwoord geven dezelfde melding.
- Rules: elke golf-regel eist `email_verified` én een toegang-document in
  díe groep (`golfLidVan(g)`). Uitzonderingen: je eigen toegang zoeken (alleen
  met filter op je eigen adres) en de banen lezen (elk bevestigd account;
  openbare baangegevens, de rules zien bij lezen niet uit welke groep je komt). De gedeelde regel
  `users/{uid}` (Strokes Gained, Gym Tracker; alleen Google) eist sinds dit ook
  `email_verified`; `tool/rules_samenvoegen.js` zet dat erin.

## Rechten (in de rules afdwingen, niet alleen in de UI)
- Inloggen: zie Inloggen. Het e-mailadres koppelt aan het lid; de app onthoudt dit.
- Lezen: alle leden.
- Scores en `gestopt` schrijven: jouw e-mail staat in `flightEmails`, of je
  bent maker of beheerder; en de ronde is `open`.
- Ronde aanmaken: elk lid. Wijzigen/afsluiten: maker of beheerder.
- "Ronde aanpassen" (open ronde, maker of beheerder; via ⋮ op het leaderboard
  of Meer > Deze ronde): dezelfde drie opzetschermen, gevuld met de ronde.
  Spelers erbij/eraf, flights (slepen naar een andere flight of een nieuwe),
  baan, holes, vorm, maximum, tees en inleg. Bestaande spelers houden de HI en
  allowance van de start; scores blijven staan. Wie eruit gaat en al scores
  heeft: eerst bevestigen. Een beheerder mag daarvoor scoredocumenten aanmaken.
- Leden- en banenbibliotheek: alleen beheerder. Uitzondering: elk lid wijzigt
  zijn eigen `handicapIndex` (Meer > "Mijn handicap", niets anders). Telt vanaf
  de volgende ronde; lopende en oude rondes hebben de HI al gekopieerd.
- Slagencorrectie (`correcties` in de ronde): alleen een beheerder zet of
  wijzigt hem, bij aanmaken en daarna. Wie geen beheerder is, mag een ronde
  alleen opslaan met dezelfde `correcties` als ervoor.
- Elke groep heeft een hoofdbeheerder (`hoofdbeheerder: true`): wie hem
  maakte; bij de oorspronkelijke groep Jeroen. Alleen die maakt anderen
  (tijdelijk) beheerder of haalt dat weg; niemand wijzigt zijn eigen
  toegangsdocument, dus niemand geeft zichzelf rechten. Een beheerder kan geen
  beheerder of hoofdbeheerder verwijderen. Rechten gelden alleen in die groep.
- Groep maken: elk lid van een bestaande groep (`vanGroep`), in één batch met
  de eigen toegang (hoofdbeheerder) en het eigen lid. Verwijderen kan niet.
- De app opent de lopende ronde: meespeler → invoer van eigen flight;
  anders → leaderboard, alleen lezen.

## Rekenregels (pure Dart in `services/scoring.dart`, met tests)
- Course handicap 18: `HI × SR/113 + (CR − par)`.
- 9 holes: `HI/2` (op 1 decimaal) `× SR9/113 + (CR9 − par9)`. Geen 9-holes
  rating: helft van de 18-holes CR en par, zelfde SR (benadering, toon dat).
- Playing handicap: `round(course handicap niet afgerond × allowance)`,
  standaard 95%; de beheerder kan 100% kiezen (Meer). Wordt in de ronde
  gekopieerd.
- Slagencorrectie: de beheerder trekt per deelnemer met de hand 0, 1 of 2
  slagen af, na de allowance, alleen voor die ronde (nooit automatisch; de HI
  verandert niet). PH in de ronde = `ph − correctie` (`Ronde.phVan`); die telt
  voor slagen per hole, punten, maximum en de gelijke-standregel. Instellen:
  sheet "Tees en playing handicaps" (− / +), ook via "Ronde aanpassen" tot de
  ronde is afgesloten. Iedereen ziet "PH 6 (−2)" in die sheet en op de
  scorekaart.
- Slagen per hole: `PH ~/ n` plus 1 voor de `PH % n` holes met de laagste SI van
  de gespeelde holes. Plus-handicap: slagen terug vanaf de hoogste SI.
- Stableford per hole: `max(0, 2 + par + slagen − score)`.
- Leaderboard, lager is beter, alleen gespeelde holes:
  - Stableford: `2 × gespeeld − punten` (+2 = twee slechter dan 2 per hole).
  - Strokeplay: `bruto − (par + slagen)`.
  - 0 = `E`.

## Maximumscore en invoer
Keuze bij het opzetten van strokeplay: **WHS-maximum** (standaard) of **geen
maximum**. Stableford gebruikt altijd het WHS-maximum (daarboven toch 0 punten).

WHS-maximum (netto dubbel bogey) per speler per hole:
`par + 2 + slagen op die hole`, met slagen uit de playing handicap.
Voorbeeld: PH 18, par 4 → 4 + 2 + 1 = 7.
- Toetsen `1` t/m maximum, plus `–`. De maximumtoets heeft een rode rand.
- `1` (hole-in-one) kan altijd.
- `–` (opgepakt) wordt bij invoer opgeslagen als het maximum en staat als dat
  getal op de kaart (hier 7). Er is in deze modus geen `NR`.
- De toetsen volgen de geselecteerde speler.

Geen maximum (pure strokeplay):
- Toetsen `1` t/m `9` en een potlood (op de plek van `–`) om 10 of hoger zelf
  in te vullen. Geen rode rand.
- Ontbreekt er bij afsluiten een hole, dan krijgt de speler `NR` (geen prijs).

## Gelijke stand (ook bij strokeplay op stablefordpunten)
Standaardvolgorde hieronder. De organisator (maker of beheerder) kan per ronde
bij het opzetten of aanpassen de volgorde slepen en regels uitvinken (tegel
"Gelijke stand", sheet met vinkjes en sleepgrepen). Opgeslagen als
`beslissers` in de ronde: de actieve regels in volgorde (`laatste3`,
`laatste6`, `laatste9`, `laatsteHole`, `handicap`). Een nieuwe ronde slaat
het veld altijd op. Ontbreekt het (ronde van vóór v1.2.2), dan geldt de oude
volgorde 3 › 6 › 9 › laatste hole › PH, zodat die uitslag niet verandert.
Alles uit: plaats delen.
1. Meeste punten op de laatste 9 holes (bij 18: hole 10–18).
2. Laatste 6. 3. Laatste 3. 4. Laatste hole.
5. Laagste playing handicap.
6. Ook dan gelijk: plaats delen en de prijzen van die plaatsen samen verdelen.

De volgorde 9-6-3-1 is die van de R&A (Committee Procedures 5A(6)).

Bij 9 holes tellen de laatste holes van die 9. Tijdens de ronde is de stand
voorlopig; definitief als alle scores binnen zijn en de ronde is afgesloten.

## Speler stopt onderweg
- Scorekaart → "Speler stopt" (eigen flight, maker en beheerder; niet voor
  toeschouwers). Ook voor iemand die niet begint.
- Verplichte keuze, niets voorgeselecteerd:
  - **Doet mee om de prijzen**: betaalt inleg en kan winnen. Niet gespeelde
    holes tellen 0 punten (stableford) of het WHS-maximum (strokeplay), dus
    +2 per hole. Ook de gelijke-standregel rekent zo.
  - **Doet niet mee**: betaalt niets; pot en verdeling worden herberekend op
    het aantal deelnemers. Blijft wel op het leaderboard, zonder prijs, onder
    de deelnemers.
- Pure strokeplay (geen maximum): een gestopte speler krijgt `NR` en kan niet
  winnen; de keuze bepaalt alleen of hij inleg betaalt.
- Invoer: de regel toont "Gestopt", de selectie slaat hem over.
- Leaderboard: "gestopt na hole n".
- Terug te draaien ("Speelt toch door") en de keuze te wijzigen tot de ronde is
  afgesloten.

## Spelen om geld
- Bij het opzetten: inleg per speler, standaard € 5, aanpasbaar; 0 = niet om
  geld. Pot = inleg × aantal deelnemers (gestopte
  spelers die niet meedoen tellen niet). De app rekent alleen, geen betalingen.
- Verdeling bij € 5 (`prijzen.dart`, met test dat elke rij gelijk is aan de pot).
  Andere inleg: bedragen × inleg / 5, in centen.

| Spelers | 1e | 2e | 3e |
|---|---|---|---|
| 3 | 10 | 5 | – |
| 4 | 10 | 10 | – |
| 5 | 15 | 10 | – |
| 6 | 15 | 10 | 5 |
| 7 | 20 | 10 | 5 |
| 8 | 25 | 10 | 5 |
| 9 | 25 | 15 | 5 |
| 10 | 30 | 15 | 5 |
| 11 | 35 | 15 | 5 |
| 12 | 35 | 20 | 5 |
| 13 | 40 | 20 | 5 |
| 14 | 40 | 25 | 5 |
| 15 | 45 | 25 | 5 |
| 16 | 50 | 25 | 5 |
| 17 | 50 | 30 | 5 |
| 18 | 55 | 30 | 5 |
| 19 | 55 | 35 | 5 |
| 20 | 60 | 35 | 5 |

- 21–40 spelers: de tabel doorgetrokken: 1e = 60% van de pot, 3e = 5%
  (minimaal € 5), 2e = de rest, steeds in veelvouden van € 5.
- Minder dan 3 of meer dan 40 spelers: geen automatische verdeling (melding).
- Kunnen minder spelers winnen dan er prijzen zijn (NR, stoppers), dan gaat de
  rest van de pot naar rato terug naar de deelnemers.
- Eén klassement voor de hele groep, niet per flight.

## Wie betaalt wie
- Niemand int vooraf: na afloop wordt onderling verrekend.
  Saldo per speler = prijs − inleg (alleen deelnemers), in centen; som = 0.
- Zo min mogelijk betalingen (`services/verrekenen.dart`, pure Dart): verdeel de
  spelers met saldo ≠ 0 in zoveel mogelijk groepjes die op nul uitkomen
  (dynamisch programmeren over de aantallen per saldo, zodat ook 30–40
  spelers direct gaan); elk groepje van k
  spelers kost k − 1 betalingen. Tests: som klopt, ieders saldo wordt 0, aantal
  is minimaal, ook bij gedeelde prijzen en stoppers.
- Sheet "Wie betaalt wie": bovenaan wat jij zelf moet betalen of krijgt,
  daaronder alleen de betalingen van anderen, per ontvanger. Elke betaling
  staat één keer (`splitsBetalingen`, getest).
- Verschijnt als popup na "Ronde afsluiten" (bij andere leden de eerste keer dat
  ze de afgesloten ronde openen). Later opnieuw via de €-knop op het
  eindoverzicht (leaderboard) van die ronde, ook bij eerdere rondes.
- Aan/uit per ronde (veld `wieBetaalt`, standaard aan): schakelaar in Meer
  onder "Deze ronde". Alleen de maker van de ronde of een beheerder zet hem om;
  alle spelers zien het resultaat. Uit: geen popup en geen €-knop.
- Alleen bij een afgesloten ronde met inleg > 0 en een prijsverdeling.
- De app doet geen betalingen en maakt geen Tikkies.

## Schermen
Ontwerpregel: niets tonen zonder functie op dat moment, elk gegeven één keer,
één hoofdactie per scherm, geen uitlegzinnen waar het beeld genoeg is.

1. Start: in de kopband de naam van het lid (geen "Hoi"). "Nu bezig" (baan, vorm, spelers, hole van jouw flight) met de hoofdknop
   "Score invoeren" (toeschouwer: "Bekijk leaderboard"; geen lopende ronde:
   kaart weg en "Nieuwe ronde" is de hoofdknop), eerdere rondes met winnaar,
   "Nieuwe ronde" en een tandwiel naar Meer.
2. Spelers kiezen uit de ledenlijst (compacte rijen: naam met HI erachter).
   Knop "Zelfde als vorige keer" (spelers van de laatste ronde in de groep
   die nog lid zijn; weg als de keuze al gelijk is).
3. Flights: begint random, slepen om te wisselen, één knop "Husselen".
   Max 4, verdeling zo gelijk mogelijk. Geen starttijden. Spelers onder
   elkaar in één kolom; namen nooit afkappen.
4. Ronde: baan, holes, vorm (bij strokeplay ook maximum: WHS of geen), de
   tegel "Tees en playing handicaps", inleg (− / +) met pot en prijzen, en
   daaronder "Gelijke stand". De knop "Start ronde" staat vast onder een
   lijn; de rest scrolt. De tegel toont kort "Geel · Heren · PH 8–24" (één
   tee) of "n spelers · PH min–max"; de sheet toont bij één tee bovenaan die
   tee (tik = andere kiezen) en alle spelers met tee en PH. Zie Tees.
5. Invoer: kop "Hole n" met par · SI · flight (geen spelvorm), holebalk,
   spelers van de flight met naast de naam de stipjes voor de handicapslagen
   op deze hole en hun +/− tot nu toe (zoals het leaderboard, pas
   na de eerste hole), eigen cijferpad (zie Maximumscore en invoer).
   Cijferpad in drie gecentreerde rijen rond de par van de hole (voor die
   speler): 1 t/m eagle · birdie, par, bogey, dubbel · de rest plus `–` (of
   potlood). De par-toets is lichtblauw met een zwart cijfer. Tik op de naam (›) =
   scorekaart, tik op het scorevak = die speler selecteren. Na een score springt
   de selectie naar de volgende speler; als iedereen is ingevuld, na 1 s naar de
   volgende hole. Geen uitlegtekst en geen "max 7": de rode rand is genoeg.
6. Scorekaart (bottom sheet). Openen: tik op de naam (invoer) of op de
   spelerregel (leaderboard), ook voor toeschouwers. Sluiten: ✕, omlaag vegen of
   ernaast tikken. Inhoud (kolom "Hole"): hole, par met stipjes voor de
   handicapslagen, SI, score, punten (bij stableford). "Speler stopt" is een
   tekstlink onderaan, geen grote knop. Totalen verschijnen pas als ze iets zeggen:
   alleen "Uit" tot en met hole 9, daarna ook "In" en "Totaal".
   Scoretekens volgens bruto score t.o.v. par (niet netto): birdie 1 cirkel,
   eagle of beter 2 cirkels, par niets, bogey 1 vierkant, dubbel bogey of
   slechter 2 vierkanten. Hole-in-one volgt de par. Neutrale tekstkleur.
7. Leaderboard: plaats, naam, daaronder punten (of bruto), +/−, prijs.
   Tijdens de ronde "voorlopig" en per speler "na n holes". Geen flightnummer.
   Uitleg onderaan als een gelijke stand beslist is.
   Wie nog niets heeft dat meetelt (geen score; een gestopte deelnemer telt
   wel), staat onderaan met alleen de naam: geen plaats, +/− of prijs. De
   rest van de pot gaat tijdens de ronde pas terug als iedereen begonnen is.
   Heeft nog niemand een score: alleen namen en "Nog geen scores".
   Leaderboard, Invoeren en Meer binnen een ronde hebben een terugpijl
   linksboven naar het startscherm.
8. Afsluiten: zijn van alle spelers die niet gestopt zijn alle scores binnen,
   dan krijgt het leaderboard voor de maker en beheerder de hoofdknop
   "Ronde afsluiten" met "Daarna kan niemand meer scores wijzigen." Daarna
   "Eindstand", met onderaan de hoofdknop "Klaar" naar het startscherm. De
   kop zegt welke ronde het was: "Eindstand · Leeuwenbergh · 14 dec".
9. Meer, in deze volgorde: "Mijn handicap", "Deze ronde" (Wie betaalt wie,
   vanuit een ronde), Groep (wisselen bij meer groepen, "Nieuwe groep"),
   "Verschillende tees", voor de beheerder: playing handicap (95/100%),
   naam van de groep, leden en banen; account (e-mailadres op één regel,
   14, zo nodig kleiner, nooit midden in een woord afgebroken); taal en
   thema onderaan. Beheerder aan/uit bij een lid alleen voor de
   hoofdbeheerder.
   Banen (beheerder): de lijst meldt alleen wat niet compleet is. Baanscherm:
   titel "Baan", de naam in het veld eronder; tees onder de kopjes Heren en
   Dames (met de par één keer in het kopje als die gelijk is), kleurnaam met
   hoofdletter.
10. Holes invullen (beheerder): 1–9 / 10–18, per hole par (3/4/5) en SI.
    Par en SI gelden voor heren én dames. Alleen als de schakelaar "Dames
    anders" aan staat, verschijnt Heren/Dames en krijgen de dames een eigen
    set. Er is geen SI per teekleur. SI kies je uit de nog vrije nummers 1–18; een
    gebruikt (grijs) nummer blijft tikbaar en wisselt de twee holes om. Daarna
    springt de selectie naar de volgende hole. Opslaan kan pas als elk nummer precies één keer is
    gebruikt. Een lege dameshole = gelijk aan heren. Een ronde kan niet starten op een
    baan zonder complete par/SI.

Voorbeelden: canvas "Golf Live Scoring schermvoorbeelden"
https://claude.ai/artifact/3gKvRMCHHadaSku86MS3sS
(hole-par en SI daarin zijn verzonnen voorbeelddata; in de voorbeelden is
100% allowance gekozen).

## Tees
Meer > "Verschillende tees", per telefoon, standaard uit.
- Uit: één tee (kleur + heren/dames) voor iedereen; standaard de meest gekozen
  standaardtee van de spelers (heren, tenzij alleen dames).
- Aan: per speler heren/dames en tee (standaard die van het lid).
- Uit, maar een speler van het andere geslacht dan de tee: melding met
  "Zo laten" / "Aanzetten".
- De gekozen rating bepaalt par en SI (dames-tee → dames-par/SI als die er is).

## Grote groep (30+)
- Elke speler een eigen scoredocument met veld-updates per hole: geen
  schrijfconflicten, ook offline.
- Shotgun-start: de huidige hole van een flight wordt cyclisch bepaald.
- Status in de invoer alleen als er iets aan de hand is: Offline / "Versturen…"
  (pas na 1,5 s wachten). Live is normaal en wordt niet getoond.
- Maker of beheerder die niet meespeelt kiest in de invoer een flight.
- Lang drukken op een scorevak wist de score.

## Ontwikkelen en testen
- `--dart-define=DEMO=true`: demo met data in het geheugen, zonder Firebase.
- `--dart-define=EMULATOR=true`: Firestore/Auth-emulator (localhost, op
  Android 10.0.2.2) met test-login.
- `node tool/rules_samenvoegen.js`: haalt de live rules op, zet het golf-blok
  uit `firestore_golf.rules` erin (tussen de markers) en schrijft
  `build/firestore.rules`; met `--publiceer` wordt het geheel gepubliceerd.
- `node tool/rules_test.js`: regeltests tegen de emulator.
- `node tool/groepen_overzetten.js --naam "…" [--schrijf] [--emulator]`:
  zette op 13-12-2026 de gegevens van vóór de groepen (top-level golfToegang,
  golfLeden, golfInstellingen, golfRondes) over naar "Saturday Morning
  Internationals". Die oude collecties en hun rules zijn daarna verwijderd.
- `node tool/genereer_banen.js ../strokes_gained`: maakt `lib/data/banen_nl.dart`.
  Banen die daar ontbreken: `node tool/importeer_golfevent.js <golfevent_nl_banen.json> <naam>`
  (export van golfevent.app, staat in Google Drive onder Golf/StrokesGained) zet
  ze in `tool/extra_banen.json`; daarna opnieuw genereren.
- Android: package `nl.goudswaard.golf_live`, `google-services.json` aanwezig.
  Release-ondertekening met de sleutel van Gym Tracker via `android/key.properties`
  (nooit committen); de SHA-1 staat in de Firebase Android-app.
- GitHub (openbaar, alleen de eigenaar schrijft): `ci.yml` (analyze, test,
  web- en APK-build) en `release.yml` (bij een tag `v*`: release `golf-live`
  in de site-repo met `golf-live-web.zip` en `golf-live.apk`). Nodig: secrets
  `SITE_REPO_TOKEN`, `ANDROID_KEYSTORE_BASE64/PASSWORD/KEY_ALIAS/KEY_PASSWORD`,
  variabele `BUILD_APK=true`.
- Website: jeroengoudswaard.github.io/golf-live/ (onder het kopje Golf), de
  web-app op `/golf-live/app/` (`--base-href /golf-live/app/`; in Git Bash met
  `MSYS_NO_PATHCONV=1`).

## Bouwvolgorde
1. Project, thema, scoring.dart + tests.
2. Login, toegang, rules.
3. Leden en banen (met import CR/SR).
4. Ronde opzetten.
5. Invoer en scorekaart.
6. Live leaderboard.
7. PWA publiceren op jeroengoudswaard.github.io (zoals Gym Tracker).

Klaar per stap: `flutter analyze` en `flutter test` schoon.

## Reviewpunten (14-12-2026, schermen van v1.2.1)
Nog te doen, in deze volgorde. Waar dit afwijkt van de tekst hierboven, gaat
dit voor: werk die tekst dan bij. Vink af wat klaar is.
`flutter analyze` en `flutter test` blijven schoon.

### Fouten
- [x] Geen weg terug uit een ronde (alleen de terugknop van Android): terugpijl
  linksboven in de koppen van Leaderboard, Invoeren en Meer binnen een ronde.
  Bij een afgesloten ronde onder het leaderboard de hoofdknop "Klaar" naar het
  startscherm. Widgettest voor beide.
- [x] Spelers met 0 gespeelde holes tellen als E en komen boven spelers die op
  + staan, ook voor de voorlopige prijzen. Zet ze onderaan, zonder plaats, +/−
  of prijs. Heeft nog niemand een score: alleen namen en "Nog geen scores".
  Een gestopte speler die meedoet om de prijzen blijft gewoon meetellen. Met test.
- [x] Holes invullen: als alles is ingevuld zijn alle andere SI-nummers grijs,
  dus corrigeren kan niet. Tikken op een gebruikt nummer wisselt de twee holes
  om. Met test.

### Gelijke stand
- [x] Standaardvolgorde wordt 9 › 6 › 3 › laatste hole › PH (was 3 › 6 › 9).
  Bestaande rondes houden hun oude uitslag: heeft zo'n ronde geen
  `beslissers`, dan geldt daarvoor nog de oude volgorde, of sla die eerst op.
  Pas tekst, samenvatting en tests aan.

### Slagencorrectie per deelnemer
- [x] De beheerder (niet de maker als die geen beheerder is) kan per deelnemer
  0, 1 of 2 slagen van de playing handicap aftrekken. Met de hand, nooit
  automatisch (gebruik: winnaar en nummer 2 van de vorige keer).
  - Plek: sheet "Tees en playing handicaps", − / + per speler. Ook te openen
    als "Verschillende tees" uit staat, en later via "Ronde aanpassen" tot de
    ronde is afgesloten.
  - Geldt alleen voor die ronde. De HI van het lid verandert niet.
  - Apart opslaan per speler in de ronde (`correctie`), aftrekken na de
    allowance. De gecorrigeerde PH telt voor slagen per hole, punten, maximum
    en de gelijke-standregel.
  - Zichtbaar voor iedereen: "PH 6 (−2)" in de sheet en op de scorekaart.
  - In de rules: alleen een beheerder mag `correctie` wijzigen.
  - Tests voor de berekening en de rechten.
  - Gedaan als map `correcties` (zie Datamodel). `test/correctie_test.dart`;
    rules-tests staan in `tool/rules_test.js`, maar zijn nog niet tegen de
    emulator gedraaid. De nieuwe rules zijn ook nog niet gepubliceerd.

### Ronde opzetten en flights
- [x] De inlegkaart valt half achter "Start ronde": zorg dat hij helemaal
  zichtbaar is of duidelijk te scrollen. Zet "Gelijke stand" onder Inleg
  (blijft per ronde instelbaar).
- [x] "Verschillende tees" uit: voeg "Tee" en "Tees en playing handicaps" samen,
  bv. "Geel · Heren · PH 8–24".
- [x] Flights: namen nooit afkappen ("Jeroen Goudsw…"); spelers onder elkaar in
  één kolom.
- [x] Spelers kiezen: ruimte tussen de kopband en het zoekveld; knop "Zelfde
  als vorige keer".

### Invoeren en scorekaart
- [x] Het stipje voor een extra slag naast de naam, niet eronder.
- [x] "Stableford" uit de kop. "Live" alleen tonen als er iets aan de hand is
  (offline, versturen).
- [x] "Speler stopt" als tekstlink in plaats van een grote knop.
- [x] Kolomkop "Holes" wordt "Hole".

### Eindstand en betalen
- [x] Kop van de eindstand met baan en datum: "Eindstand · Leeuwenbergh · 14 dec".
- [x] "Wie betaalt wie": jouw betaling bovenaan, daaronder alleen die van
  anderen; dezelfde betaling nooit twee keer.

### Banen en Meer
- [x] Banenlijst: alleen melden wat niet compleet is (niet "Par en SI compleet").
- [x] Baanscherm: titel "Baan" (de naam staat in het veld eronder, niet afkappen).
- [x] Tees onder twee kopjes, Heren en Dames; par één keer; kleurnaam met
  hoofdletter.
- [x] Meer: "Mijn handicap" bovenaan, Taal en Thema onderaan.
- [x] Meer: e-mailadres niet midden in het woord afbreken (kleiner).

Nog niet bekeken: startscherm, inloggen, leden, "Speler stopt", donker thema,
strokeplay. De Firestore-rules zijn ook nog niet nagekeken.

## Wit scherm op iOS Safari (gemeld 22-12-2026)
Een groepslid (Karl) ziet een wit scherm in Safari zelf (niet als app op het
beginscherm). Oorzaak niet bevestigd; ik kon het niet in Safari draaien.
Aanpak, in deze volgorde:

- [x] `main()` in `lib/main.dart` in een `try/catch` zetten. Nu wordt `runApp`
  pas aangeroepen na `await Firebase.initializeApp(...)`; gaat daar iets mis,
  dan blijft het scherm wit. In de `catch` een `MaterialApp` met
  `SelectableText` van de foutmelding tonen, zodat Karl er een screenshot van
  kan sturen.
  - Gedaan: `StartFoutApp` (`screens/start_fout_scherm.dart`, getest), met
    een timeout van 20 s op het starten (hangen = ook een melding). Vangt
    alleen fouten tijdens het starten; een fout die de offline-opslag pas
    later geeft (bij het eerste lezen) valt hier niet onder.
- [ ] Hoofdverdachte: Firestore-persistence op web. Nu
  `persistenceEnabled: true` met (tot v1.2.3) `WebPersistentMultipleTabManager()` en
  `CACHE_SIZE_UNLIMITED` (IndexedDB, meerdere tabbladen). Safari gaat hier
  vaker op de fout (privétabblad, Lockdown-modus, IndexedDB-verbinding
  verbroken). Voorstel: `persistenceEnabled: !kIsWeb`. Gevolg: op web geen
  offline-invoer; op Android blijft die werken. Kies daarna bewust of dat
  acceptabel is, of probeer eerst `WebPersistentSingleTabManager`.
  - Stap 1 (gekozen, 22-12-2026): `WebPersistentSingleTabManager()`. De
    offline-invoer blijft; alleen het eerste tabblad krijgt de opslag, een
    tweede tabblad tegelijk niet. Blijft het wit bij Karl, dan
    `persistenceEnabled: !kIsWeb`.
- [x] Optioneel: in `web/index.html` een `window.onerror` die de melding in de
  pagina schrijft, voor fouten vóór het starten van Flutter.
  - Gedaan: `error` en `unhandledrejection`, met de browserversie erbij;
    alleen zolang er nog geen `<flutter-view>` is.
- [ ] Controleren: de release-build (`release.yml`) bouwt met
  `flutter build web --release --base-href /golf-live/app/`, dus zonder
  `--wasm`. Zo laten; de wasm-build is op Safari minder betrouwbaar.
- [ ] Controleren: regex met lookbehind (`(?<=` / `(?<!`) in `lib/` geeft op
  iOS lager dan 16.4 een wit scherm. Op dit moment komt dat niet voor.

Inloggen is geen oorzaak: `AuthService.meldAan()` gebruikt op web al
`signInWithPopup`. Een Safari-melding "Unable to process request due to missing
initial state" komt van `signInWithRedirect` en dus niet uit deze code; waarschijnlijk
een oude, gecachte versie. Karl: websitegegevens voor de site wissen
(Instellingen, Safari, Geavanceerd, Websitegegevens) en opnieuw openen.

Als `signInWithPopup` op iOS toch problemen geeft, is de robuuste oplossing de
auth-handler op eigen domein: `authDomain` in `lib/firebase_options.dart`
(nu `strokes-gained-91d78.firebaseapp.com`) op het eigen domein zetten en
`/__/auth/*` doorsturen naar Firebase. Dat kan niet op GitHub Pages
(`jeroengoudswaard.github.io`), want daar zijn geen proxy-regels. Alleen nodig
als de popup niet werkt; Firebase Hosting is dan de uitweg.

Gevraagd van Karl: iOS-versie, en of het in een privétabblad wel werkt.

## Niet in versie 1
Matchplay/teams, GPS, gasten zonder account, handicap bijwerken, historie-statistiek.
