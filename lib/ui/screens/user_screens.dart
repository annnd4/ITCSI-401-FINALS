// ignore_for_file: use_build_context_synchronously
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models.dart';
import '../../core/rules.dart';
import '../../data/repositories.dart';
import '../../state/auth_controller.dart';
import '../../state/cargo_controller.dart';
import '../widgets.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      if (auth.user != null) {
        context.read<CargoController>().loadForUser(auth.user!.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final cargo = context.watch<CargoController>();
    final unpaid = cargo.cargos
        .where((item) => item.status != CargoStatus.delivered)
        .fold<int>(0, (sum, item) => sum + (item.price ?? 0));

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CARGO',
              style: TextStyle(
                color: AppTheme.red,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
            Text(
              'Ачаа',
              style: TextStyle(fontSize: 12, color: Color(0xFF777777)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Тохиргоо',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => cargo.loadForUser(auth.user!.id),
        child: cargo.loading
            ? const Center(child: CircularProgressIndicator())
            : cargo.error != null
            ? Center(child: Text(cargo.error!))
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.red,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Төлөөгүй төлбөр',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$unpaid₮',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Миний ачаанууд',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  if (cargo.cargos.isEmpty)
                    const EmptyState(
                      title: 'Ачаа байхгүй',
                      message: 'Шинэ ачаа бүртгүүлж эхлээрэй',
                    )
                  else
                    ...cargo.cargos.map(
                      (item) => CargoCard(
                        cargo: item,
                        onTap: () => context.push('/cargo/${item.id}'),
                      ),
                    ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.red,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/add'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class CargoAddScreen extends StatefulWidget {
  const CargoAddScreen({super.key});

  @override
  State<CargoAddScreen> createState() => _CargoAddScreenState();
}

class _CargoAddScreenState extends State<CargoAddScreen> {
  final _formKey = GlobalKey<FormState>();
  final _track = TextEditingController();
  final _description = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _track.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthController>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Ачаа нэмэх',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _track,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Трак код',
                hintText: '8–20 латин үсэг, тоо',
              ),
              validator: Validators.trackCode,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Барааны тайлбар',
                hintText: 'Барааны нэр, тоо ширхэг',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Тайлбар оруулна уу'
                  : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      setState(() => _saving = true);
                      final repository = context.read<CargoRepository>();
                      final cargoController = context.read<CargoController>();
                      final ownerId = auth.user!.id;
                      late final bool success;
                      try {
                        success = await repository.createCargo(
                          owner: auth.user!,
                          trackCode: _track.text,
                          description: _description.text,
                        );
                      } on CargoRepositoryException catch (error) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error.message)),
                          );
                        }
                        return;
                      } finally {
                        if (mounted) setState(() => _saving = false);
                      }
                      if (!mounted) return;
                      if (!success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Трак код давхардаж байна'),
                          ),
                        );
                        return;
                      }
                      await cargoController.loadForUser(ownerId);
                      if (mounted) context.pop();
                    },
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('+ Ачаа нэмэх'),
            ),
          ],
        ),
      ),
    );
  }
}

class CargoEditScreen extends StatefulWidget {
  const CargoEditScreen({super.key, required this.cargoId});
  final String cargoId;

  @override
  State<CargoEditScreen> createState() => _CargoEditScreenState();
}

class _CargoEditScreenState extends State<CargoEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _track = TextEditingController();
  final _description = TextEditingController();
  Cargo? _cargo;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cargo = await context.read<CargoRepository>().getById(widget.cargoId);
    if (!mounted) return;
    setState(() {
      _cargo = cargo;
      _track.text = cargo?.trackCode ?? '';
      _description.text = cargo?.description ?? '';
      _loading = false;
    });
  }

  @override
  void dispose() {
    _track.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_cargo == null || !CargoRules.canEdit(_cargo!)) {
      return const Scaffold(body: Center(child: Text('Ачааг засах боломжгүй')));
    }
    final auth = context.read<AuthController>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        title: const Text('Ачаа засах'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _track,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Трак код'),
              validator: Validators.trackCode,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Барааны тайлбар'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Тайлбар оруулна уу'
                  : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final repository = context.read<CargoRepository>();
                final cargoController = context.read<CargoController>();
                final ownerId = auth.user!.id;
                final success = await repository.updateCargo(
                  id: widget.cargoId,
                  ownerId: ownerId,
                  trackCode: _track.text,
                  description: _description.text,
                );
                if (!mounted) return;
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Засах боломжгүй эсвэл код давхардаж байна',
                      ),
                    ),
                  );
                  return;
                }
                await cargoController.loadForUser(ownerId);
                if (mounted) context.pop();
              },
              child: const Text('Хадгалах'),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        title: const Text('Тохиргоо'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.red,
              child: Icon(Icons.person, color: Colors.white),
            ),
            title: Text('Хэрэглэгч'),
          ),
          ListTile(
            title: Text(auth.user?.name ?? ''),
            subtitle: Text(auth.user?.phone ?? ''),
          ),
          if (auth.user != null)
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text('Таны ID: ${auth.user!.pricingId}'),
              subtitle: Text(
                'Тариф: ${CargoRules.tariffForPricingId(auth.user!.pricingId)}₮/кг',
              ),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppTheme.red),
            title: const Text(
              'Гарах',
              style: TextStyle(
                color: AppTheme.red,
                fontWeight: FontWeight.w700,
              ),
            ),
            onTap: () async {
              await auth.logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}
