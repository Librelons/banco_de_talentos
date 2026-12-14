import 'package:flutter/material.dart';
import '../config.dart';
import 'stars.dart';

String _brDate(String? iso) {
  if (iso == null || iso.length < 10) return '';
  final p = iso.substring(0, 10).split('-');
  return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : '';
}

/// Lista de avaliações de um profissional + botão para avaliar/editar a sua.
class ReviewsSection extends StatefulWidget {
  final String providerId;
  final bool logged;
  final VoidCallback onLogin;

  /// Chamado depois de salvar/apagar, para a tela atualizar a média.
  final VoidCallback onChanged;
  const ReviewsSection({
    super.key,
    required this.providerId,
    required this.logged,
    required this.onLogin,
    required this.onChanged,
  });

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  static const _page = 10;
  final List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _mine;
  bool _loading = true, _more = false, _failed = false;

  String? get _uid => supa.auth.currentUser?.id;
  bool get _isOwner => _uid == widget.providerId;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    setState(() { _loading = true; _failed = false; });
    final from = reset ? 0 : _items.length;
    try {
      final data = await supa
          .from('reviews')
          .select('id,reviewer_id,reviewer_name,stars,comment,created_at')
          .eq('provider_id', widget.providerId)
          .order('created_at', ascending: false)
          .range(from, from + _page - 1);
      final rows = List<Map<String, dynamic>>.from(data);

      Map<String, dynamic>? mine = _mine;
      if (reset && _uid != null) {
        mine = await supa
            .from('reviews')
            .select('id,reviewer_name,stars,comment')
            .eq('provider_id', widget.providerId)
            .eq('reviewer_id', _uid!)
            .maybeSingle();
      }
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(rows);
        _more = rows.length == _page;
        _mine = mine;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm() async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReviewForm(providerId: widget.providerId, existing: _mine),
    );
    if (changed == true && mounted) {
      await _load(reset: true);
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Pronto! Sua avaliação foi atualizada.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Avaliações', style: theme.textTheme.titleLarge),
      const SizedBox(height: 12),
      if (_isOwner)
        const Text('Você não pode avaliar o seu próprio perfil.')
      else
        FilledButton.icon(
          onPressed: widget.logged ? _openForm : widget.onLogin,
          icon: Icon(_mine == null ? Icons.star_outline : Icons.edit_outlined),
          label: Text(!widget.logged
              ? 'Entrar para avaliar'
              : (_mine == null ? 'Avaliar este profissional' : 'Editar minha avaliação')),
        ),
      if (_loading && _items.isEmpty)
        const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
      if (_failed)
        const Padding(
            padding: EdgeInsets.only(top: 12), child: Text('Não foi possível carregar as avaliações.')),
      if (!_loading && !_failed && _items.isEmpty)
        const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Ninguém avaliou ainda. Seja o primeiro!')),
      for (final r in _items)
        Card(
          margin: const EdgeInsets.only(top: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                StarsView(value: (r['stars'] as num).toDouble(), size: 22),
                const Spacer(),
                Text(_brDate(r['created_at'] as String?), style: theme.textTheme.bodySmall),
              ]),
              const SizedBox(height: 6),
              Text(
                (r['reviewer_name'] ?? '').toString().trim().isEmpty
                    ? 'Vizinho(a)'
                    : r['reviewer_name'],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (r['reviewer_id'] == _uid)
                const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Chip(label: Text('Sua avaliação'), visualDensity: VisualDensity.compact)),
              if ((r['comment'] ?? '').toString().isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 6), child: Text(r['comment'])),
            ]),
          ),
        ),
      if (_more)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _loading ? null : () => _load(reset: false),
            child: const Text('Ver mais avaliações'),
          ),
        ),
    ]);
  }
}

class _ReviewForm extends StatefulWidget {
  final String providerId;
  final Map<String, dynamic>? existing;
  const _ReviewForm({required this.providerId, required this.existing});
  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  late int _stars = (widget.existing?['stars'] as num?)?.toInt() ?? 0;
  late final _comment = TextEditingController(text: widget.existing?['comment'] ?? '');
  late final _name = TextEditingController(text: widget.existing?['reviewer_name'] ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_stars == 0) {
      setState(() => _error = 'Toque nas estrelas para dar uma nota de 1 a 5.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    final values = {
      'stars': _stars,
      'comment': _comment.text.trim().isEmpty ? null : _comment.text.trim(),
      'reviewer_name': _name.text.trim().isEmpty ? null : _name.text.trim(),
    };
    try {
      if (widget.existing == null) {
        await supa.from('reviews').insert({
          ...values,
          'provider_id': widget.providerId,
          'reviewer_id': supa.auth.currentUser!.id,
        });
      } else {
        await supa.from('reviews').update(values).eq('id', widget.existing!['id']);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Não foi possível enviar. Verifique a conexão e tente de novo.';
          _saving = false;
        });
      }
    }
  }

  Future<void> _delete() async {
    setState(() { _saving = true; _error = null; });
    try {
      await supa.from('reviews').delete().eq('id', widget.existing!['id']);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() { _error = 'Não foi possível apagar agora.'; _saving = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Como foi o serviço?', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          StarsInput(value: _stars, onChanged: (v) => setState(() => _stars = v)),
          const SizedBox(height: 8),
          TextField(
            controller: _comment,
            maxLines: 3,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Conte como foi (opcional)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            maxLength: 30,
            decoration: const InputDecoration(
              labelText: 'Seu primeiro nome (opcional)',
              helperText: 'Se deixar em branco, aparece "Vizinho(a)".',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(widget.existing == null ? 'Enviar avaliação' : 'Salvar alterações'),
          ),
          if (widget.existing != null)
            TextButton(
              onPressed: _saving ? null : _delete,
              child: const Text('Apagar minha avaliação'),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
        ]),
      ),
    );
  }
}
