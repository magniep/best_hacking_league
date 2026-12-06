import 'package:flutter/material.dart';

import '../../dane/dawka.dart';
import 'option_button.dart';
import 'text_input.dart';

// Formularze importują dawkaTekst i jednostkiDawki stąd.
export '../../dane/dawka.dart';

/// Dawka: liczba w polu tekstowym i jednostka z przycisków.
class DoseInput extends StatelessWidget {
  const DoseInput({
    super.key,
    required this.controller,
    required this.unit,
    required this.onUnitChanged,
  });

  final TextEditingController controller;
  final String unit;
  final ValueChanged<String> onUnitChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 220,
          child: TextInput(
            controller: controller,
            hint: 'np. 75',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final j in jednostkiDawki)
              OptionButton(label: j, selected: j == unit, onPressed: () => onUnitChanged(j)),
          ],
        ),
      ],
    );
  }
}
