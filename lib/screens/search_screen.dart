import 'dart:async';
import 'package:flutter/material.dart';
import '../config.dart';
import '../widgets/filter_bar.dart';
import '../widgets/stars.dart';
import '../widgets/whatsapp_button.dart';
import 'provider_screen.dart';

class SearchScreen extends StatefulWidget {
  final bool logged;
  final VoidCallback goToLogin;
  const SearchScreen({super.key, required this.logged, required this.goToLogin});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _page = 10;
  final List<Map<String, dynamic>> _items = [];
  final Map<String, Map<String, dynamic>> _stats = {}; // profile_id -> {avg_stars,total}
  String? _category;
  String _neighborhood = '';
  bool _loading = false, _more = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    setState(() => _loading = true);
    final from = reset ? 0 : _items.length;
    try {
      var q = supa
          .from('profiles')
          .select('id,name,phone,category,neighborhood,description,price_note')
          .eq('status', 'approved');
      if (_category != null) q = q.eq('category', _category!);
      if (_neighborhood.trim().isNotEmpty) q = q.ilike('neighborhood', '%${_neighborhood.trim()}%');
      if (reset) _stats.clear();
      final data = await q.order('created_at', ascending: false).range(from, from + _page - 1);
      final rows = List<Map<String, dynamic>>.from(data);
      if (!mounted) return;
      await _loadStats(rows);
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(rows);
        _more = rows.length == _page;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sem conexão. Tente de novo em instantes.')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Busca a média de estrelas dos profissionais desta página (uma consulta só).
  /// Se falhar, a lista aparece normalmente, só que sem as estrelas.
  Future<void> _loadStats(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    try {
      final data = await supa
          .from('provider_rating_stats')
          .select('profile_id,avg_stars,total')
          .inFilter('profile_id', rows.map((r) => r['id']).toList());
      for (final s in List<Map<String, dynamic>>.from(data)) {
        _stats[s['profile_id'] as String] = s;
      }
    } catch (_) {}
  }

  void _open(Map<String, dynamic> p) {
    Navigator.of(context)
        .push(MaterialPageRoute(
            builder: (_) => ProviderScreen(
                provider: p, logged: widget.logged, goToLogin: widget.goToLogin)))
        // ao voltar, atualiza as estrelas (a pessoa pode ter avaliado)
        .then((_) => _refreshStats());
  }

  Future<void> _refreshStats() async {
    await _loadStats(_items);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Quem faz no seu bairro', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      FilterBar(
        category: _category,
        onCategory: (v) {
          _category = v;
          _load(reset: true);
        },
        onNeighborhood: (v) {
          _neighborhood = v;
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 500), () => _load(reset: true));
        },
      ),
      if (_loading && _items.isEmpty)
        const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())),
      if (!_loading && _items.isEmpty)
        const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Text('Nenhum profissional encontrado. Tente outro bairro ou serviço.')),
      for (final p in _items)
        Card(
          margin: const EdgeInsets.only(top: 14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p['name'], style: Theme.of(context).textTheme.titleLarge),
              Text('${p['category']} — ${p['neighborhood']}'),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: RatingSummary(
                  avg: (_stats[p['id']]?['avg_stars'] as num?)?.toDouble(),
                  total: (_stats[p['id']]?['total'] as num?)?.toInt() ?? 0,
                ),
              ),
              if ((p['description'] ?? '').toString().isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 8), child: Text(p['description'])),
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('Preço: ${p['price_note']}')),
              WhatsAppButton(
                phone: p['phone'],
                message:
                    'Olá, ${p['name']}! Vi seu perfil no Banco de Talentos e queria um orçamento de ${p['category']}.',
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => _open(p),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Ver fotos e avaliações'),
              ),
            ]),
          ),
        ),
      if (_more)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _loading ? null : () => _load(reset: false),
            child: const Text('Ver mais'),
          ),
        ),
    ]);
  }
}
