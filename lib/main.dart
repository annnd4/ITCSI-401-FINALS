import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'data/repositories.dart';
import 'state/auth_controller.dart';
import 'state/cargo_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authRepository = SqliteAuthRepository();
  final cargoRepository = SqliteCargoRepository();
  final auth = AuthController(authRepository);
  await auth.restoreSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(
          create: (_) => CargoController(cargoRepository),
        ),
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
