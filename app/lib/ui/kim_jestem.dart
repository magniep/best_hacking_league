import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';

/// Kogo może zagrać laptop na demo: (ID autora z danych demo, nazwa).
List<(String, String)> _kurierzy(DateTime dzien) => [
      for (final z in zdarzeniaDemo(dzien))
        if (z.tresc case TrescRutyna(:final nazwa)) (z.autor, nazwa.split(',').first.trim()),
    ];

/// Dyżury demo są na kilka dni, więc ten sam dyżurny występuje kilka razy.
List<(String, String)> _punkty(DateTime dzien) => {
      for (final z in zdarzeniaDemo(dzien))
        if (z.tresc case TrescDyzur(:final punktId))
          for (final p in punktyDemo.where((p) => p.id == punktId))
            (z.autor, '${p.category == 'apteka' ? 'Farmaceuta' : 'Dyżurny'}: ${p.name}'),
    }.toList()
      ..sort((a, b) => a.$1.compareTo(b.$1));

/// „Kim jestem”: na demo jeden laptop gra jedną osobę z danych demo (kuriera,
/// dyżurnego, farmaceutę). Powiadomienia o kursach trafiają do autora rutyny,
/// więc laptop Anny musi mieć jej ID (`demo-anna`).
class KimJestem extends StatelessWidget {
  const KimJestem({super.key});

  @override
  Widget build(BuildContext context) {
    final urzadzenie = context.watch<Urzadzenie>();
    final dzien = Provider.of<Zegar>(context, listen: false).teraz();

    Widget opcja(String id, String nazwa) => OptionButton(
          label: nazwa,
          selected: urzadzenie.id == id,
          onPressed: () {
            urzadzenie.ustaw(id, nazwa);
            Navigator.of(context).pop();
          },
        );

    return FormPage(
      title: 'Kim jestem',
      saveLabel: 'Nikogo nie gram (to urządzenie)',
      onSave: () {
        urzadzenie.przywrocWlasne();
        Navigator.of(context).pop();
      },
      children: [
        const FormSection(
          label: 'Na demo laptop gra jedną osobę',
          hint: 'Zgłaszający nie musi nikogo grać: zgłoszenie złoży każde urządzenie.',
          child: SizedBox.shrink(),
        ),
        FormSection(
          label: 'Kurier (ma rutynę)',
          child: Wrap(spacing: 10, runSpacing: 10, children: [
            for (final (id, nazwa) in _kurierzy(dzien)) opcja(id, nazwa),
          ]),
        ),
        FormSection(
          label: 'Punkt przekazania',
          child: Wrap(spacing: 10, runSpacing: 10, children: [
            for (final (id, nazwa) in _punkty(dzien)) opcja(id, nazwa),
          ]),
        ),
      ],
    );
  }
}
