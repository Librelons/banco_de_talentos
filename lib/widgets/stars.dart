import 'package:flutter/material.dart';

const _starColor = Color(0xFFF5A623);

/// Estrelas só para mostrar a nota (aceita meia estrela, ex.: 4.5).
class StarsView extends StatelessWidget {
  final double value;
  final double size;
  const StarsView({super.key, required this.value, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Nota ${value.toStringAsFixed(1)} de 5',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (i) {
          final icon = value >= i + 1
              ? Icons.star
              : (value >= i + 0.5 ? Icons.star_half : Icons.star_border);
          return Icon(icon, size: size, color: _starColor);
        }),
      ),
    );
  }
}

/// Resumo curto: estrelas + "4.5 (12 avaliações)" ou "Sem avaliações ainda".
class RatingSummary extends StatelessWidget {
  final double? avg;
  final int total;
  final double size;
  const RatingSummary({super.key, required this.avg, required this.total, this.size = 20});

  @override
  Widget build(BuildContext context) {
    if (avg == null || total == 0) {
      return const Text('Sem avaliações ainda');
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        StarsView(value: avg!, size: size),
        Text('${avg!.toStringAsFixed(1)} ($total ${total == 1 ? 'avaliação' : 'avaliações'})'),
      ],
    );
  }
}

/// Estrelas grandes para o usuário tocar e escolher de 1 a 5.
class StarsInput extends StatelessWidget {
  final int value; // 0 = ainda não escolheu
  final ValueChanged<int> onChanged;
  const StarsInput({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final n = i + 1;
        return IconButton(
          iconSize: 40,
          tooltip: '$n ${n == 1 ? 'estrela' : 'estrelas'}',
          onPressed: () => onChanged(n),
          icon: Icon(n <= value ? Icons.star : Icons.star_border, color: _starColor),
        );
      }),
    );
  }
}
