import 'package:flutter/material.dart';

import 'option_button.dart';

/// Wybór liczby sztuk: minus, liczba, plus.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 99});

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OptionButton(label: '−', onPressed: () => onChanged(value > min ? value - 1 : min)),
        SizedBox(
          width: 90,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ),
        OptionButton(label: '+', onPressed: () => onChanged(value < max ? value + 1 : max)),
      ],
    );
  }
}
