import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'screens/start_fout_scherm.dart';
import 'services/auth_service.dart';
import 'services/demo_data.dart';
import 'services/firestore_repo.dart';
import 'services/repo.dart';

/// Hoe lang het starten van Firebase mag duren. Hangt het (bv. de
/// offline-opslag in Safari), dan liever een melding dan een wit scherm.
const _startTijd = Duration(seconds: 20);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDemo) {
    runApp(GolfLiveApp(repo: demoRepo(), demoEmail: kDemoEmail));
    return;
  }
  // Gaat het starten mis, dan blijft het scherm anders wit: toon de fout.
  final GolfRepo repo;
  try {
    repo = await _startFirebase().timeout(_startTijd);
  } catch (e, st) {
    debugPrint('Start mislukt: $e\n$st');
    runApp(StartFoutApp(fout: e, stack: st));
    return;
  }
  runApp(GolfLiveApp(repo: repo));
}

Future<GolfRepo> _startFirebase() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final db = FirebaseFirestore.instance;
  // Offline persistence (ook op web): invoer werkt zonder bereik en synct
  // later. Op web met één tabblad tegelijk: de synchronisatie tussen
  // tabbladen (multi-tab) verdachten we van het witte scherm in Safari.
  db.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    webPersistentTabManager: WebPersistentSingleTabManager(),
  );
  if (kEmulator) {
    final host = kIsWeb ? 'localhost' : '10.0.2.2';
    db.useFirestoreEmulator(host, 8080);
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  }
  return FirestoreRepo(db);
}
