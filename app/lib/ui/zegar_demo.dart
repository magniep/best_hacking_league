import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/model.dart';
import '../dane/zegar.dart';
import 'components/option_button.dart';

/// Pasek zegara demo na dole ekranu startowego: czas aplikacji, „+15 min”
/// i powrót do prawdziwego czasu.
class ZegarDemo extends StatelessWidget {
  const ZegarDemo({super.key});

  @override
  Widget build(BuildContext context) {
    final zegar = context.watch<Zegar>();
    final t = zegar.teraz();
    final minuty = zegar.przesuniecie.inMinutes;
    return Row(
      // Przyciski na całą wysokość wiersza, równe z „Kim jestem” obok.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Czas demo: ${godzinaZMinut(t.hour * 60 + t.minute)}${minuty == 0 ? '' : ' (${minuty > 0 ? '+' : ''}$minuty min)'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 15, color: Color(0xFFBDBDBD)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Scenariusz demo zaczyna się rano (Zosia odjeżdża z Grochowa o 9:30),
        // więc na scenie ustawiamy dzisiejsze 8:30 niezależnie od prawdziwej godziny.
        OptionButton(
          label: 'Od 8:30',
          outlined: true,
          dense: true,
          fontSize: 15,
          onPressed: () {
            final teraz = zegar.teraz();
            zegar.przesun(DateTime(teraz.year, teraz.month, teraz.day, 8, 30).difference(teraz));
          },
        ),
        const SizedBox(width: 6),
        OptionButton(
            label: '+15 min',
            outlined: true,
            dense: true,
            fontSize: 15,
            onPressed: () => zegar.przesun(const Duration(minutes: 15))),
        if (minuty != 0) ...[
          const SizedBox(width: 6),
          OptionButton(label: 'Teraz', outlined: true, dense: true, fontSize: 15, onPressed: zegar.wyzeruj),
        ],
      ],
    );
  }
}
