import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/models.dart';
import '../data/repositories.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository);

  final AuthRepository _repository;
  AppUser? user;
  bool loading = true;
  String? error;

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('session_user_id');
    if (id == null) {
      try {
        id = FirebaseAuth.instance.currentUser?.uid;
      } catch (_) {
        id = null;
      }
    }
    if (id != null) user = await _repository.findById(id);
    loading = false;
    notifyListeners();
  }

  Future<bool> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    error = null;
    final registered = await _repository.register(
      name: name,
      phone: phone,
      password: password,
    );
    if (registered == null) {
      error = 'Энэ утас бүртгэлтэй байна';
      notifyListeners();
      return false;
    }
    await _saveSession(registered);
    return true;
  }

  Future<bool> login({
    required String phone,
    required String password,
  }) async {
    error = null;
    final loggedIn = await _repository.login(phone: phone, password: password);
    if (loggedIn == null) {
      error = 'Утас эсвэл нууц үг буруу байна';
      notifyListeners();
      return false;
    }
    await _saveSession(loggedIn);
    return true;
  }

  Future<void> _saveSession(AppUser value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_user_id', value.id);
    user = value;
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_user_id');
    user = null;
    error = null;
    notifyListeners();
  }
}
