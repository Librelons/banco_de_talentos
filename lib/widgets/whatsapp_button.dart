import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';

class WhatsAppButton extends StatelessWidget {
  final String phone;
  final String message;
  const WhatsAppButton({super.key, required this.phone, required this.message});

  Future<void> _open(BuildContext context) async {
    final uri = Uri.parse(
        'https://wa.me/${waNumber(phone)}?text=${Uri.encodeComponent(message)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F7A3D)),
      onPressed: () => _open(context),
      icon: const Icon(Icons.chat),
      label: const Text('Chamar no WhatsApp'),
    );
  }
}
