import 'package:flutter/material.dart';

import '../dane/zdarzenie.dart';
import 'components/form_page.dart';
import 'components/quantity_stepper.dart';
import 'components/search_single_choice.dart';
import 'lista_lekow.dart';
import 'zapis.dart';

/// „Posiadam”: zapisuje zdarzenie MAM_NADMIAR.
class PosiadamFormularz extends StatefulWidget {
  const PosiadamFormularz({super.key});

  @override
  State<PosiadamFormularz> createState() => _PosiadamFormularzState();
}

class _PosiadamFormularzState extends State<PosiadamFormularz> {
  String? _lek;
  int _ilosc = 1;

  bool get _gotowe => _lek != null;

  void _zapisz() {
    zapiszIWroc(
      context,
      potwierdzenie: 'Zapisano: masz $_lek × $_ilosc',
      tresc: TrescMamNadmiar(nazwa: _lek!, ilosc: _ilosc),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: 'Mam lek',
      onSave: _gotowe ? _zapisz : null,
      children: [
        FormSection(
          label: 'Jaki lek masz w nadmiarze?',
          hint: 'Tylko leki ratujące i podtrzymujące życie.',
          child: SearchSingleChoice<String>(
            hint: 'Szukaj leku…',
            options: [for (final lek in listaLekow) ChoiceOption(value: lek, label: lek)],
            selected: _lek,
            onChanged: (lek) => setState(() => _lek = lek),
          ),
        ),
        FormSection(
          label: 'Ile masz?',
          child: QuantityStepper(value: _ilosc, onChanged: (ilosc) => setState(() => _ilosc = ilosc)),
        ),
      ],
    );
  }
}
