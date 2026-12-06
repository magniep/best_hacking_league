import 'package:flutter/material.dart';

import '../logika/sztafeta.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// Zakładka dyżurnego „W punkcie” (K10): co powinno teraz leżeć w punkcie,
/// najdłużej leżące na górze. Przy zmianie dyżuru łatwo sprawdzić półkę.
class DyzurnyWPunkcie extends StatelessWidget {
  const DyzurnyWPunkcie({super.key, required this.punktId});

  final String punktId;

  @override
  Widget build(BuildContext context) {
    return ZdarzeniaBuilder(builder: (context, zdarzenia) {
      final paczki = paczkiWPunkcie(zdarzenia, punktId);
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          if (paczki.isEmpty) const PustaLista('W punkcie nie powinno być żadnej paczki.'),
          ...kartyWSekcjach(
            paczki,
            kategoria: (p) => p.zlecenie.kategoria,
            karta: (p) => KartaSztafety(
              kategoria: p.zlecenie.kategoria,
              naglowek: 'Paczka ${p.stan.kodPaczki} · ${p.doOdbioru ? 'czeka na odbiorcę' : 'jedzie dalej'}',
              tytul: '${p.zlecenie.nazwa} × ${p.zlecenie.ilosc}',
              opis: [
                'W punkcie od ${hhmm(p.stan.od)}.',
                if (p.doOdbioru) 'Wydanie tylko na hasło odbioru.',
                if (p.doOdbioru && p.zlecenie.nieMogeWyjsc) 'Odbiorca nie może wyjść: poszukaj kogoś z jego klatki.',
                if (p.zlecenie.wImieniu) 'Zgłoszone w czyimś imieniu.',
              ].join('\n'),
              wyroznij: p.doOdbioru && p.zlecenie.nieMogeWyjsc,
            ),
          ),
        ],
      );
    });
  }
}
