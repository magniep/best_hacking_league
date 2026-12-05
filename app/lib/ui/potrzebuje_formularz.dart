import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../dane/zdarzenie.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'components/search_single_choice.dart';
import 'components/text_input.dart';
import 'lista_lekow.dart';
import 'zapis.dart';

/// „Potrzebuję”: zapisuje zdarzenie ZLECENIE.
class PotrzebujeFormularz extends StatefulWidget {
  const PotrzebujeFormularz({super.key});

  @override
  State<PotrzebujeFormularz> createState() => _PotrzebujeFormularzState();
}

class _PotrzebujeFormularzState extends State<PotrzebujeFormularz> {
  String? _lek;
  final _adres = TextEditingController();
  bool _pilne = false;
  int _waznoscGodzin = 48;

  @override
  void initState() {
    super.initState();
    _adres.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _adres.dispose();
    super.dispose();
  }

  bool get _gotowe => _lek != null && _adres.text.trim().isNotEmpty;

  void _zapisz() {
    zapiszIWroc(
      context,
      potwierdzenie: 'Zgłoszenie zapisane: $_lek',
      waznosc: Duration(hours: _waznoscGodzin),
      tresc: TrescZlecenie(
        kategoria: Kategoria.leki,
        nazwa: _lek!,
        // Formularz nie pyta o położenie, a model go wymaga: do czasu wyboru
        // domu na mapie wpisujemy środek Warszawy. Właściwy cel to `adres`.
        dom: const LatLng(52.2297, 21.0122),
        adres: _adres.text.trim(),
        pilne: _pilne,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: 'Potrzebuję leku',
      saveLabel: 'Wyślij zgłoszenie',
      onSave: _gotowe ? _zapisz : null,
      children: [
        FormSection(
          label: 'Jakiego leku potrzebujesz?',
          hint: 'Tylko leki ratujące i podtrzymujące życie.',
          child: SearchSingleChoice<String>(
            hint: 'Szukaj leku…',
            options: [for (final lek in listaLekow) ChoiceOption(value: lek, label: lek)],
            selected: _lek,
            onChanged: (lek) => setState(() => _lek = lek),
          ),
        ),
        FormSection(
          label: 'Adres domu',
          hint: 'Dostawa zawsze do domu. Adres zobaczy tylko kurier ostatniego odcinka.',
          child: TextInput(controller: _adres, hint: 'ulica, numer, mieszkanie'),
        ),
        FormSection(
          label: 'Jak pilne?',
          child: Wrap(
            spacing: 10,
            children: [
              OptionButton(label: 'Zwykłe', selected: !_pilne, onPressed: () => setState(() => _pilne = false)),
              OptionButton(label: 'Pilne', selected: _pilne, onPressed: () => setState(() => _pilne = true)),
            ],
          ),
        ),
        FormSection(
          label: 'Jak długo zgłoszenie jest ważne?',
          child: Wrap(
            spacing: 10,
            children: [
              for (final godziny in const [24, 48, 72])
                OptionButton(
                  label: '$godziny h',
                  selected: godziny == _waznoscGodzin,
                  onPressed: () => setState(() => _waznoscGodzin = godziny),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
