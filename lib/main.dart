import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:run_to_claim/app.dart';
import 'package:run_to_claim/data/api/api_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.init();
  // Persist the auth token in the platform keychain/keystore so runners stay
  // signed in across launches.
  ApiConfig.setTokenStore(SecureTokenStore());
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const RunToClaimApp());
}
