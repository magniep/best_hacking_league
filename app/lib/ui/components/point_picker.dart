import 'package:flutter/material.dart';

import '../../dane/model.dart';
import 'search_single_choice.dart';

/// Wybór jednego punktu przekazania: wyszukiwanie po nazwie albo dzielnicy.
class PointPicker extends StatelessWidget {
  const PointPicker({super.key, required this.points, required this.selectedId, required this.onChanged});

  final List<PunktPrzekazania> points;
  final String? selectedId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SearchSingleChoice<String>(
      hint: 'Szukaj punktu albo dzielnicy…',
      maxVisible: 4,
      selected: selectedId,
      onChanged: onChanged,
      options: [
        for (final punkt in points)
          ChoiceOption(value: punkt.id, label: '${punkt.name} · ${punkt.address}'),
      ],
    );
  }
}
