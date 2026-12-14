import 'package:flutter/material.dart';
import '../config.dart';
import '../widgets/reviews_section.dart';
import '../widgets/stars.dart';
import '../widgets/whatsapp_button.dart';
import '../widgets/work_gallery.dart';

/// Perfil público de um profissional: dados, fotos de trabalhos e avaliações.
class ProviderScreen extends StatefulWidget {
  final Map<String, dynamic> provider; // linha de `profiles` vinda da busca
  final bool logged;
  final VoidCallback goToLogin;
  const ProviderScreen({
    super.key,
    required this.provider,
    required this.logged,
    required this.goToLogin,
  });

  @override
  State<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends State<ProviderScreen> {
  double? _avg;
  int _total = 0;

  Map<String, dynamic> get _p => widget.provider;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final s = await supa
          .from('provider_rating_stats')
          .select('avg_stars,total')
          .eq('profile_id', _p['id'])
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _avg = (s?['avg_stars'] as num?)?.toDouble();
        _total = (s?['total'] as num?)?.toInt() ?? 0;
      });
    } catch (_) {
      // sem média: a tela continua funcionando
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(title: Text(_p['name'])),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(_p['name'], style: theme.textTheme.headlineSmall),
          Text('${_p['category']} — ${_p['neighborhood']}'),
          const SizedBox(height: 8),
          RatingSummary(avg: _avg, total: _total),
          if ((_p['description'] ?? '').toString().isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(_p['description'])),
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('Preço: ${_p['price_note']}')),
          WhatsAppButton(
            phone: _p['phone'],
            message:
                'Olá, ${_p['name']}! Vi seu perfil no Banco de Talentos e queria um orçamento de ${_p['category']}.',
          ),
          const SizedBox(height: 24),
          Text('Fotos de trabalhos', style: theme.textTheme.titleLarge),
          gap,
          WorkGallery(profileId: _p['id']),
          const SizedBox(height: 24),
          ReviewsSection(
            providerId: _p['id'],
            logged: widget.logged,
            onLogin: () {
              Navigator.of(context).pop();
              widget.goToLogin();
            },
            onChanged: _loadStats,
          ),
        ]),
      ),
    );
  }
}
