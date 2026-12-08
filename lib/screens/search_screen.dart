import 'dart:async';
import 'package:flutter/material.dart';
import '../config.dart';
import '../widgets/filter_bar.dart';
import '../widgets/whatsapp_button.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _page = 10;
  final List<Map<String, dynamic>> _items = [];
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
      final data = await q.order('created_at', ascending: false).range(from, from + _page - 1);
      final rows = List<Map<String, dynamic>>.from(data);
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
