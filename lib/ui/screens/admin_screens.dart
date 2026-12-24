import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models.dart';
import '../../state/auth_controller.dart';
import '../../state/cargo_controller.dart';
import '../widgets.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _search = TextEditingController();
  CargoStatus? _filter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CargoController>().loadAll();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() =>
      context.read<CargoController>().loadAll(
            query: _search.text,
            status: _filter,
          );

  @override
  Widget build(BuildContext context) {
    final cargo = context.watch<CargoController>();
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('CARGO',
                style: TextStyle(
                    color: AppTheme.red,
                    fontWeight: FontWeight.w900,
                    fontSize: 14)),
            Text('Админ',
                style: TextStyle(fontSize: 12, color: Color(0xFF777777))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Гарах',
            onPressed: () async {
              await context.read<AuthController>().logout();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: cargo.loading
            ? const Center(child: CircularProgressIndicator())
            : cargo.error != null
                ? Center(child: Text(cargo.error!))
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      TextField(
                        controller: _search,
                        decoration: InputDecoration(
                          hintText: 'Трак код эсвэл утсаар хайх',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _search.clear();
                                    _reload();
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                        onSubmitted: (_) => _reload(),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: Text('Бүгд ${cargo.cargos.length}'),
                              selected: _filter == null,
                              onSelected: (_) {
                                setState(() => _filter = null);
                                _reload();
                              },
                            ),
                            const SizedBox(width: 6),
                            ...CargoStatus.values.map(
                              (status) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    '${status.label} ${cargo.counts[status] ?? 0}',
                                  ),
                                  selected: _filter == status,
                                  onSelected: (_) {
                                    setState(
                                        () => _filter = _filter == status ? null : status);
                                    _reload();
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (cargo.cargos.isEmpty)
                        const EmptyState(
                          title: 'Ачаа олдсонгүй',
                          message: 'Хайлтаа эсвэл шүүлтээ өөрчилнө үү',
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
    );
  }
}
