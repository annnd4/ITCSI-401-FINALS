import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'data/repositories.dart';
import 'data/firebase_repositories.dart';
import 'firebase_options.dart';
import 'state/auth_controller.dart';
import 'state/cargo_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AuthRepository authRepository;
  CargoRepository cargoRepository;
  if (defaultTargetPlatform == TargetPlatform.android) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    authRepository = FirebaseAuthRepository();
    cargoRepository = FirestoreCargoRepository();
  } else {
    authRepository = SqliteAuthRepository();
    cargoRepository = SqliteCargoRepository();
  }
  final auth = AuthController(authRepository);
  await auth.restoreSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => CargoController(cargoRepository)),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<CargoRepository>.value(value: cargoRepository),
      ],
      child: CargoApp(auth: auth),
    ),
  );
}

class CargoApp extends StatelessWidget {
  const CargoApp({super.key, required this.auth});
  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CARGO',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      routerConfig: buildRouter(auth),
    );
  }
}
