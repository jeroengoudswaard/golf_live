import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/demo_data.dart';
import 'services/firestore_repo.dart';
import 'services/repo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDemo) {
    runApp(GolfLiveApp(repo: demoRepo(), demoEmail: kDemoEmail));
    return;
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final db = FirebaseFirestore.instance;
  // Offline persistence (ook op web): invoer werkt zonder bereik en synct
  // later. Meerdere tabbladen tegelijk mogen.
  db.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    webPersistentTabManager: WebPersistentMultipleTabManager(),
  );
  if (kEmulator) {
    final host = kIsWeb ? 'localhost' : '10.0.2.2';
    db.useFirestoreEmulator(host, 8080);
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  }
  final GolfRepo repo = FirestoreRepo(db);
  runApp(GolfLiveApp(repo: repo));
}
