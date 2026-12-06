import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/magazyn_zdarzen.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'components/point_picker.dart';
import 'components/text_input.dart';
import 'components/time_button.dart';
import 'zapis.dart';

/// Formularz jednej rutyny: zapisuje zdarzenie RUTYNA.
/// Z [edytowana] działa jako edycja: pola są wypełnione, a zapis dodaje
/// REZYGNACJĘ ze starej rutyny i nową RUTYNĘ (zdarzeń się nie zmienia).
class DodajeRutyneFormularz extends StatefulWidget {
  const DodajeRutyneFormularz({super.key, this.edytowana});

  /// Zdarzenie RUTYNA do poprawienia; null = nowa rutyna.
  final Zdarzenie? edytowana;

  @override
  State<DodajeRutyneFormularz> createState() => _DodajeRutyneFormularzState();
}

class _DodajeRutyneFormularzState extends State<DodajeRutyneFormularz> {
  final _nazwa = TextEditingController();
  final Set<int> _dni = {1, 2, 3, 4, 5};
  String? _zPunktu;
  String? _doPunktu;
  TimeOfDay _odjazd = const TimeOfDay(hour: 12, minute: 15);
  TimeOfDay _przyjazd = const TimeOfDay(hour: 12, minute: 45);

  @override
  void initState() {
    super.initState();
    if (widget.edytowana?.tresc case final TrescRutyna stara) {
      _nazwa.text = stara.nazwa;
      _dni
        ..clear()
        ..addAll(stara.dni);
      _zPunktu = stara.zPunktu;
      _doPunktu = stara.doPunktu;
      _odjazd = TimeOfDay(hour: stara.odjazd ~/ 60, minute: stara.odjazd % 60);
      _przyjazd = TimeOfDay(hour: stara.przyjazd ~/ 60, minute: stara.przyjazd % 60);
    }
    _nazwa.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nazwa.dispose();
    super.dispose();
  }

  static int _minuty(TimeOfDay t) => t.hour * 60 + t.minute;

  bool get _godzinyOk => _minuty(_przyjazd) > _minuty(_odjazd);
  bool get _punktyOk => _zPunktu != null && _doPunktu != null && _zPunktu != _doPunktu;
  bool get _gotowe => _nazwa.text.trim().isNotEmpty && _dni.isNotEmpty && _punktyOk && _godzinyOk;

  Future<void> _zapisz() async {
    final stara = widget.edytowana;
    if (stara != null) {
      await context.read<MagazynZdarzen>().dodaj(Zdarzenie.nowe(
            autor: context.read<Urzadzenie>().id,
            teraz: context.read<Zegar>().teraz(),
            tresc: TrescRezygnacja(idZdarzenia: stara.id),
          ));
      if (!mounted) return;
    }
    zapiszIWroc(
      context,
      potwierdzenie: 'Rutyna zapisana: ${_nazwa.text.trim()}',
      tresc: TrescRutyna(
        nazwa: _nazwa.text.trim(),
        zPunktu: _zPunktu!,
        doPunktu: _doPunktu!,
        dni: _dni.toList()..sort(),
        odjazd: _minuty(_odjazd),
        przyjazd: _minuty(_przyjazd),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: widget.edytowana == null ? 'Nowa rutyna' : 'Edycja rutyny',
      saveLabel: 'Zapisz rutynę',
      onSave: _gotowe ? _zapisz : null,
      children: [
        FormSection(
          label: 'Nazwa rutyny',
          child: TextInput(controller: _nazwa, hint: 'np. Anna, do pracy'),
        ),
        FormSection(
          label: 'W które dni?',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var dzien = 1; dzien <= 7; dzien++)
                OptionButton(
                  label: nazwyDniKrotkie[dzien - 1],
                  selected: _dni.contains(dzien),
                  onPressed: () => setState(() => _dni.contains(dzien) ? _dni.remove(dzien) : _dni.add(dzien)),
                ),
            ],
          ),
        ),
        FormSection(
          label: 'Skąd?',
          child: PointPicker(
            points: punktyDemo,
            selectedId: _zPunktu,
            onChanged: (id) => setState(() => _zPunktu = id),
          ),
        ),
        FormSection(
          label: 'Dokąd?',
          hint: _zPunktu != null && _zPunktu == _doPunktu ? 'Wybierz inny punkt niż początkowy.' : null,
          child: PointPicker(
            points: punktyDemo,
            selectedId: _doPunktu,
            onChanged: (id) => setState(() => _doPunktu = id),
          ),
        ),
        FormSection(
          label: 'O której?',
          hint: _godzinyOk ? null : 'Przyjazd musi być po odjeździe.',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              TimeButton(label: 'Odjazd', time: _odjazd, onChanged: (t) => setState(() => _odjazd = t)),
              TimeButton(label: 'Przyjazd', time: _przyjazd, onChanged: (t) => setState(() => _przyjazd = t)),
            ],
          ),
        ),
      ],
    );
  }
}
