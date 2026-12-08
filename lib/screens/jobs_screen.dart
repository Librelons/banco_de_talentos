import 'dart:async';
import 'package:flutter/material.dart';
import '../config.dart';
import '../widgets/filter_bar.dart';
import '../widgets/whatsapp_button.dart';

class JobsScreen extends StatefulWidget {
  final bool logged;
  final VoidCallback goToLogin;
  const JobsScreen({super.key, required this.logged, required this.goToLogin});
  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  List<Map<String, dynamic>> _items = [];
  String? _category;
  String _neighborhood = '';
  bool _loading = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      var q = supa.from('jobs').select().eq('status', 'approved');
      if (_category != null) q = q.eq('category', _category!);
      if (_neighborhood.trim().isNotEmpty) q = q.ilike('neighborhood', '%${_neighborhood.trim()}%');
      final data = await q.order('created_at', ascending: false).limit(30);
      if (mounted) setState(() => _items = List<Map<String, dynamic>>.from(data));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sem conexão. Tente de novo em instantes.')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _newJob() async {
    final sent = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const _JobForm()));
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Vaga enviada! Ela aparece no mural depois da aprovação.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Mural de vagas', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: widget.logged ? _newJob : widget.goToLogin,
        child: Text(widget.logged ? 'Publicar uma vaga' : 'Entrar para publicar uma vaga'),
      ),
      const SizedBox(height: 16),
      FilterBar(
        category: _category,
        onCategory: (v) {
          _category = v;
          _load();
        },
        onNeighborhood: (v) {
          _neighborhood = v;
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 500), _load);
        },
      ),
      if (_loading && _items.isEmpty)
        const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())),
      if (!_loading && _items.isEmpty)
        const Padding(padding: EdgeInsets.only(top: 24), child: Text('Nenhuma vaga por aqui ainda.')),
      for (final j in _items)
        Card(
          margin: const EdgeInsets.only(top: 14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(j['title'], style: Theme.of(context).textTheme.titleLarge),
              Text('${j['category']} — ${j['neighborhood']}'
                  '${j['deadline'] != null ? ' — até ${_br(j['deadline'])}' : ''}'),
              if ((j['description'] ?? '').toString().isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 8), child: Text(j['description'])),
              const SizedBox(height: 12),
              WhatsAppButton(
                phone: j['contact_phone'],
                message: 'Olá! Vi a vaga "${j['title']}" no Banco de Talentos e tenho interesse.',
              ),
            ]),
          ),
        ),
    ]);
  }

  String _br(String iso) {
    final p = iso.split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : iso;
  }
}

class _JobForm extends StatefulWidget {
  const _JobForm();
  @override
  State<_JobForm> createState() => _JobFormState();
}

class _JobFormState extends State<_JobForm> {
  final _title = TextEditingController();
  final _neighborhood = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  String _category = categories.first;
  DateTime? _deadline;
  String? _error;
  bool _saving = false;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context,
        initialDate: now.add(const Duration(days: 3)),
        firstDate: now,
        lastDate: now.add(const Duration(days: 365)));
    if (d != null) setState(() => _deadline = d);
  }

  Future<void> _send() async {
    if (_title.text.trim().isEmpty ||
        _neighborhood.text.trim().isEmpty ||
        _phone.text.trim().isEmpty) {
      setState(() => _error = 'Preencha título, bairro e WhatsApp.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await supa.from('jobs').insert({
        'author_id': supa.auth.currentUser!.id,
        'title': _title.text.trim(),
        'category': _category,
        'neighborhood': _neighborhood.text.trim(),
        'description': _description.text.trim(),
        'deadline': _deadline?.toIso8601String().substring(0, 10),
        'contact_phone': _phone.text.trim(),
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      setState(() { _error = 'Não foi possível enviar a vaga.'; _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(title: const Text('Publicar vaga')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
            controller: _title,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Título')),
        gap,
        DropdownButtonFormField<String>(
          value: _category,
          decoration: const InputDecoration(labelText: 'Serviço'),
          items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) => setState(() => _category = v ?? _category),
        ),
        gap,
        TextField(
            controller: _neighborhood,
            decoration: const InputDecoration(
                labelText: 'Bairro', helperText: 'Não coloque o endereço completo')),
        gap,
        TextField(
            controller: _description,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(labelText: 'Detalhes')),
        gap,
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _pickDate,
          child: Text(_deadline == null
              ? 'Escolher prazo (opcional)'
              : 'Prazo: ${_deadline!.day}/${_deadline!.month}/${_deadline!.year}'),
        ),
        gap,
        TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Seu WhatsApp com DDD')),
        gap,
        FilledButton(
            onPressed: _saving ? null : _send, child: const Text('Enviar para aprovação')),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      ]),
    );
  }
}
