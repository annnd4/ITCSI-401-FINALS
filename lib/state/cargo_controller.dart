import 'package:flutter/foundation.dart';

import '../core/models.dart';
import '../data/repositories.dart';

class CargoController extends ChangeNotifier {
  CargoController(this.repository);

  final CargoRepository repository;
  List<Cargo> cargos = [];
  Map<CargoStatus, int> counts = {
    for (final status in CargoStatus.values) status: 0,
  };
  bool loading = false;
  String? error;

  Future<void> loadForUser(String ownerId) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      cargos = await repository.getForUser(ownerId);
    } catch (_) {
      error = 'Ачаа ачаалж чадсангүй';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadAll({String query = '', CargoStatus? status}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      cargos = await repository.getAll(query: query, status: status);
      counts = await repository.countByStatus();
    } catch (_) {
      error = 'Ачаа ачаалж чадсангүй';
    }
    loading = false;
    notifyListeners();
  }

  void clear() {
    cargos = [];
    error = null;
    notifyListeners();
  }
}
