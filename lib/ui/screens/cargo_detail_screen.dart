// ignore_for_file: use_build_context_synchronously
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models.dart';
import '../../core/rules.dart';
import '../../data/repositories.dart';
import '../../state/auth_controller.dart';
import '../../state/cargo_controller.dart';
import '../widgets.dart';

class CargoDetailScreen extends StatefulWidget {
  const CargoDetailScreen({super.key, required this.cargoId});
  final String cargoId;

  @override
  State<CargoDetailScreen> createState() => _CargoDetailScreenState();
}

class _CargoDetailScreenState extends State<CargoDetailScreen> {
  Cargo? _cargo;
  List<StatusHistory> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = context.read<CargoRepository>();
    final cargo = await repository.getById(widget.cargoId);
    final history = cargo == null
        ? <StatusHistory>[]
        : await repository.getHistory(widget.cargoId);
    if (!mounted) return;
    setState(() {
      _cargo = cargo;
      _history = history;
      _loading = false;
    });
  }

  String _format(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    return DateFormat('yyyy-MM-dd HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final cargo = _cargo;
    if (cargo == null) {
      return const Scaffold(body: Center(child: Text('Ачаа олдсонгүй')));
    }
    final auth = context.watch<AuthController>();
    final isAdmin = auth.user?.role == UserRole.admin;
    if (!isAdmin && cargo.ownerId != auth.user?.id) {
      return const Scaffold(
        body: Center(child: Text('Энэ ачааг харах эрхгүй')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        title: Text(
          cargo.trackCode,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!isAdmin && CargoRules.canEdit(cargo))
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/edit/${cargo.id}'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7E3DB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Төлөв', style: TextStyle(color: AppTheme.gray)),
                    StatusBadge(status: cargo.status),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  cargo.description,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _infoRow(
                  'Жин',
                  cargo.weight == null ? 'Тодорхойгүй' : '${cargo.weight} кг',
                ),
                _infoRow(
                  'Үнэ',
                  cargo.price == null ? 'Тодорхойгүй' : '${cargo.price}₮',
                ),
                if (isAdmin) ...[
                  _infoRow('Эзэмшигч', cargo.ownerName),
                  _infoRow('Утас', cargo.ownerPhone),
                  _infoRow('Хэрэглэгчийн ID', '${cargo.ownerPricingId}'),
                  _infoRow(
                    'Тариф',
                    '${CargoRules.tariffForPricingId(cargo.ownerPricingId)}₮/кг',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Төлөвийн түүх',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ..._history.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.check_circle,
                color: AppTheme.red,
                size: 20,
              ),
              title: Text(
                item.status.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(_format(item.changedAt)),
            ),
          ),
          const SizedBox(height: 20),
          if (!isAdmin && CargoRules.canEdit(cargo))
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.red,
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => _confirmDelete(context, cargo),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Устгах'),
            ),
          if (isAdmin) ...[
            if (cargo.status == CargoStatus.atWarehouse && cargo.weight == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'Дараагийн төлөвт шилжүүлэхийн өмнө жин бүртгэнэ үү.',
                  style: TextStyle(
                    color: AppTheme.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (CargoRules.canSetWeight(cargo))
              ElevatedButton(
                onPressed: () => _showWeightDialog(context, cargo),
                child: const Text('Жин бүртгэх'),
              ),
            if (CargoRules.canAdvance(cargo))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ElevatedButton(
                  onPressed: () => _advance(context, cargo),
                  child: Text(
                    CargoRules.nextStatus(cargo)?.label == null
                        ? 'Дараагийн шат руу'
                        : 'Дараагийн шат: ${CargoRules.nextStatus(cargo)!.label}',
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.gray)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Cargo cargo) async {
    final auth = context.read<AuthController>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ачаа устгах уу?'),
        content: Text('${cargo.trackCode} ачааг устгана.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Цуцлах'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final repository = context.read<CargoRepository>();
    final cargoController = context.read<CargoController>();
    final ownerId = auth.user!.id;
    final deleted = await repository.deleteCargo(cargo.id, ownerId);
    if (!mounted) return;
    if (!deleted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ачааг устгах боломжгүй')));
      return;
    }
    await cargoController.loadForUser(ownerId);
    if (mounted) context.pop();
  }

  Future<void> _showWeightDialog(BuildContext context, Cargo cargo) async {
    final weight = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Жин бүртгэх'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: weight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Жин (кг)',
              suffixText: 'кг',
            ),
            validator: Validators.weight,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Цуцлах'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Бүртгэх'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final parsed = double.parse(weight.text.trim().replaceAll(',', '.'));
    final repository = context.read<CargoRepository>();
    final success = await repository.setWeight(
      cargo.id,
      parsed,
      CargoRules.tariffForPricingId(cargo.ownerPricingId),
    );
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Жин бүртгэхэд алдаа гарлаа')),
      );
      return;
    }
    await _load();
  }

  Future<void> _advance(BuildContext context, Cargo cargo) async {
    final repository = context.read<CargoRepository>();
    final cargoController = context.read<CargoController>();
    final authController = context.read<AuthController>();
    final success = await repository.advanceStatus(cargo.id);
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Тээвэрлэж байна төлөвт шилжихийн тулд жин шаардлагатай',
          ),
        ),
      );
      return;
    }
    await _load();
    if (authController.user?.role == UserRole.admin) {
      await cargoController.loadAll();
    }
  }
}
