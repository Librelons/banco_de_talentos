import 'package:flutter/material.dart';
import '../config.dart';

class FilterBar extends StatelessWidget {
  final String? category;
  final ValueChanged<String?> onCategory;
  final ValueChanged<String> onNeighborhood;
  const FilterBar({
    super.key,
    required this.category,
    required this.onCategory,
    required this.onNeighborhood,
  });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      DropdownButtonFormField<String?>(
        value: category,
        decoration: const InputDecoration(labelText: 'Serviço'),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
          ...categories.map((c) => DropdownMenuItem<String?>(value: c, child: Text(c))),
        ],
        onChanged: onCategory,
      ),
      const SizedBox(height: 12),
      TextField(
        decoration: const InputDecoration(labelText: 'Bairro', hintText: 'Ex.: Centro'),
        onChanged: onNeighborhood,
      ),
    ]);
  }
}
