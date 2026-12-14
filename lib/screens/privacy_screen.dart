import 'package:flutter/material.dart';
import '../config.dart';

class PrivacyScreen extends StatelessWidget {
  final bool logged;
  const PrivacyScreen({super.key, required this.logged});

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Apagar sua conta?'),
        content: const Text('Todos os seus dados serão apagados. Isso não pode ser desfeito.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Apagar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      // As fotos ficam no Storage (não somem sozinhas junto com a conta):
      // apaga a pasta do usuário antes de excluir a conta.
      final uid = supa.auth.currentUser!.id;
      final files = await supa.storage.from(workBucket).list(path: uid);
      if (files.isNotEmpty) {
        await supa.storage
            .from(workBucket)
            .remove(files.map((f) => '$uid/${f.name}').toList());
      }
      await supa.rpc('delete_my_account');
      await supa.auth.signOut();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foi possível apagar agora. Tente de novo.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Privacidade e seus dados', style: Theme.of(context).textTheme.headlineSmall),
      gap,
      const Text('O que guardamos: nome, celular, serviço, bairro, a descrição que você escrever, as fotos de trabalhos que você enviar e as avaliações que você fizer. Nada além disso.'),
      gap,
      const Text('O que aparece para os outros: nome, serviço, bairro, descrição, fotos de trabalhos, avaliações e o botão de WhatsApp. O endereço completo nunca é mostrado. Se você avaliar alguém, aparece só a nota, o comentário e o primeiro nome (se você quiser informar).'),
      gap,
      const Text('Como usamos: só para ligar quem oferece serviço a quem precisa. Não vendemos seus dados.'),
      gap,
      const Text('Aviso: este app apenas aproxima as pessoas. Ele não é empregador e não cria vínculo de trabalho com ninguém.'),
      gap,
      if (logged)
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          onPressed: () => _delete(context),
          child: const Text('Apagar minha conta e meus dados'),
        ),
    ]);
  }
}
