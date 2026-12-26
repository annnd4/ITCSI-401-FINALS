import 'package:cargo/core/models.dart';
import 'package:cargo/data/repositories.dart';
import 'package:cargo/state/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoSessionAuthRepository implements AuthRepository {
  var profileLookups = 0;

  @override
  Future<String?> currentUserId() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<AppUser?> findById(String id) async {
    profileLookups++;
    return null;
  }

  @override
  Future<AppUser?> login({
    required String phone,
    required String password,
  }) async => null;

  @override
  Future<AppUser?> register({
    required String name,
    required String phone,
    required String password,
  }) async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'does not restore a stale SQLite ID through Firebase repository',
    () async {
      SharedPreferences.setMockInitialValues({'session_user_id': '3'});
      final repository = _NoSessionAuthRepository();
      final controller = AuthController(repository);

      await controller.restoreSession();

      final preferences = await SharedPreferences.getInstance();
      expect(repository.profileLookups, 0);
      expect(preferences.getString('session_user_id'), isNull);
      expect(controller.user, isNull);
      expect(controller.loading, isFalse);
      controller.dispose();
    },
  );
}
