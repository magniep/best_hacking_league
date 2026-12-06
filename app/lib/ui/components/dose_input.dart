import 'package:flutter/material.dart';

import 'option_button.dart';
import 'text_input.dart';

/// Jednostki dawki do wyboru.
const jednostkiDawki = ['mg', 'µg', 'j.m.', 'ml'];

/// Dawka jako tekst, np. „75 µg”. Ten sam zapis w zgłoszeniu i w inwentarzu apteki,
/// żeby dało się je porównać. Null, gdy nie wpisano liczby.
String? dawkaTekst(String liczba, String jednostka) {
  final l = liczba.trim().replaceAll(',', '.');
  if (l.isEmpty || double.tryParse(l) == null) return null;
  return '$l $jednostka';
}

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
