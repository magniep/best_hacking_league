import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'components/point_picker.dart';
import 'components/time_button.dart';
import 'zapis.dart';

/// „Chcę pomóc w punkcie paczkowym”: zapisuje zdarzenie DYŻUR.
class PomocWPunkcieFormularz extends StatefulWidget {
  const PomocWPunkcieFormularz({super.key});

  @override
  State<PomocWPunkcieFormularz> createState() => _PomocWPunkcieFormularzState();
}

class _PomocWPunkcieFormularzState extends State<PomocWPunkcieFormularz> {
  String? _punktId;
  int _zaIleDni = 0;
  TimeOfDay _od = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _do = const TimeOfDay(hour: 14, minute: 0);

  static int _minuty(TimeOfDay t) => t.hour * 60 + t.minute;

  bool get _godzinyOk => _minuty(_do) > _minuty(_od);
  bool get _gotowe => _punktId != null && _godzinyOk;

  DateTime _dzien(int zaIleDni) {
    // Wołane i z build, i z przycisku zapisu, więc Provider.of bez nasłuchu
    // (context.read w build zgłasza błąd w trybie debug).
    final teraz = Provider.of<Zegar>(context, listen: false).teraz();
    return DateTime(teraz.year, teraz.month, teraz.day + zaIleDni);
  }

  String _podpisDnia(int zaIleDni) {
    final dzien = nazwyDniKrotkie[_dzien(zaIleDni).weekday - 1];
    return switch (zaIleDni) {
      0 => 'dziś ($dzien)',
      1 => 'jutro ($dzien)',
      _ => dzien,
    };
  }

  void _zapisz() {
    final dzien = _dzien(_zaIleDni);
    final poczatek = dzien.add(Duration(minutes: _minuty(_od)));
    final koniec = dzien.add(Duration(minutes: _minuty(_do)));
    final punkt = punktyDemo.firstWhere((p) => p.id == _punktId);
    zapiszIWroc(
      context,
      potwierdzenie: 'Dyżur zapisany: ${punkt.name}, ${_podpisDnia(_zaIleDni)} '
          '${TimeButton.format(_od)}–${TimeButton.format(_do)}',
      tresc: TrescDyzur(punktId: _punktId!, poczatek: poczatek, koniec: koniec),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: 'Dyżur w punkcie',
      saveLabel: 'Zapisz dyżur',
      onSave: _gotowe ? _zapisz : null,
      children: [
        FormSection(
          label: 'W którym punkcie?',
          hint: 'Punkt jest otwarty tylko wtedy, gdy ktoś ma w nim dyżur.',
          child: PointPicker(
            points: punktyDemo,
            selectedId: _punktId,
            onChanged: (id) => setState(() => _punktId = id),
          ),
        ),
        FormSection(
          label: 'Którego dnia?',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var zaIle = 0; zaIle < 7; zaIle++)
                OptionButton(
                  label: _podpisDnia(zaIle),
                  selected: zaIle == _zaIleDni,
                  onPressed: () => setState(() => _zaIleDni = zaIle),
                ),
            ],
          ),
        ),
        FormSection(
          label: 'W jakich godzinach?',
          hint: _godzinyOk ? null : 'Koniec dyżuru musi być po początku.',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              TimeButton(label: 'Od', time: _od, onChanged: (t) => setState(() => _od = t)),
              TimeButton(label: 'Do', time: _do, onChanged: (t) => setState(() => _do = t)),
            ],
          ),
        ),
      ],
    );
  }
}
