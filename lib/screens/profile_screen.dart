import 'package:flutter/material.dart';
import '../config.dart';
import '../widgets/photo_manager.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _neighborhood = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController(text: 'a combinar');
  String _category = categories.first;
  String? _status, _consentAt, _msg;

  static const _labels = {
    'pending': 'Em análise',
    'approved': 'Aprovado',
    'rejected': 'Recusado',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = supa.auth.currentUser!;
    final data = await supa.from('profiles').select().eq('id', user.id).maybeSingle();
    if (!mounted) return;
    setState(() {
      if (data == null) {
        _phone.text = user.phone ?? '';
      } else {
        _name.text = data['name'] ?? '';
        _phone.text = data['phone'] ?? '';
        _neighborhood.text = data['neighborhood'] ?? '';
        _description.text = data['description'] ?? '';
        _price.text = data['price_note'] ?? 'a combinar';
        _category = categories.contains(data['category']) ? data['category'] : categories.first;
        _status = data['status'];
        _consentAt = data['consent_at'];
      }
    });
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        _neighborhood.text.trim().isEmpty) {
      setState(() => _msg = 'Preencha nome, WhatsApp e bairro.');
      return;
    }
    try {
      await supa.from('profiles').upsert({
        'id': supa.auth.currentUser!.id,
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'category': _category,
        'neighborhood': _neighborhood.text.trim(),
        'description': _description.text.trim(),
        'price_note': _price.text.trim(),
        'status': 'pending',
        'consent_at': _consentAt ?? DateTime.now().toUtc().toIso8601String(),
      });
      setState(() {
        _status = 'pending';
        _msg = 'Salvo! Seu perfil será analisado antes de aparecer na busca.';
      });
    } catch (e) {
  setState(() => _msg = 'Erro: $e');
  }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Meu perfil profissional', style: Theme.of(context).textTheme.headlineSmall),
      if (_status != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text('Situação: ${_labels[_status]}'))),
        ),
      gap,
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nome')),
      gap,
      TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'WhatsApp com DDD')),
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
          decoration: const InputDecoration(labelText: 'Bairro onde atende')),
      gap,
      TextField(
          controller: _description,
          maxLines: 4,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Conte o que você faz')),
      gap,
      TextField(controller: _price, decoration: const InputDecoration(labelText: 'Preço')),
      gap,
      FilledButton(onPressed: _save, child: const Text('Salvar perfil')),
      if (_msg != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_msg!)),
      const SizedBox(height: 24),
      // A foto aponta para o perfil, então só aparece depois do perfil salvo.
      if (_status != null)
        const PhotoManager()
      else
        const Text('Salve seu perfil para poder adicionar fotos dos seus trabalhos.'),
      const SizedBox(height: 24),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: () => supa.auth.signOut(),
        child: const Text('Sair'),
      ),
    ]);
  }
}
