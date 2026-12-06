import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/inwentarz.dart';
import '../dane/model.dart';
import 'components/app_colors.dart';
import 'components/dose_input.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'components/point_picker.dart';
import 'components/quantity_stepper.dart';
import 'components/search_single_choice.dart';
import 'lista_lekow.dart';

/// „Apteka: inwentarz”: farmaceuta wpisuje, jakie leki apteka ma na stanie
/// (finalny_plan.md, rozdział 4). Inwentarz zostaje na tym urządzeniu i nie jest
/// wysyłany do innych. Leki wydaje tylko apteka, więc to jedyne miejsce,
/// w którym aplikacja dowiaduje się, skąd wziąć lek.
class InwentarzApteki extends StatefulWidget {
  const InwentarzApteki({super.key});

  @override
  State<InwentarzApteki> createState() => _InwentarzAptekiState();
}

class _InwentarzAptekiState extends State<InwentarzApteki> {
  String? _aptekaId;
  String? _lek;
  final _dawka = TextEditingController();
  String _jednostka = jednostkiDawki.first;
  int _ilosc = 1;

  @override
  void initState() {
    super.initState();
    _dawka.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _dawka.dispose();
    super.dispose();
  }

  String? get _dawkaTekst => dawkaTekst(_dawka.text, _jednostka);

  bool get _gotowe => _aptekaId != null && _lek != null && _dawkaTekst != null;

  void _dodaj() {
    context.read<Inwentarz>().dodaj(
          _aptekaId!,
          PozycjaInwentarza(idLeku: _lek!, dawka: _dawkaTekst!, ilosc: _ilosc),
        );
    setState(() {
      _lek = null;
      _dawka.clear();
      _ilosc = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final inwentarz = context.watch<Inwentarz>();
    final apteki = punktyDemo.where((p) => p.category == 'apteka').toList();
    final aptekaId = _aptekaId;

    return FormPage(
      title: 'Apteka: inwentarz',
      saveLabel: 'Dodaj do stanu',
      onSave: _gotowe ? _dodaj : null,
      children: [
        FormSection(
          label: 'Która apteka?',
          hint: 'Stan zostaje na tym urządzeniu. Nikt inny go nie widzi.',
          child: PointPicker(
            points: apteki,
            selectedId: _aptekaId,
            onChanged: (id) => setState(() => _aptekaId = id),
          ),
        ),
        if (aptekaId != null) ...[
          FormSection(
            label: 'Na stanie',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (inwentarz.pozycje(aptekaId).isEmpty)
                  const Text('Nic jeszcze nie wpisano.', style: TextStyle(fontSize: 20, color: AppColors.jasnoszary)),
                for (final p in inwentarz.pozycje(aptekaId))
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.ciemnoszary, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${p.idLeku} ${p.dawka} × ${p.ilosc}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.bialy),
                          ),
                        ),
                        OptionButton(
                          label: 'Skończył się',
                          outlined: true,
                          onPressed: () => inwentarz.skonczylSie(aptekaId, p.klucz),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          FormSection(
            label: 'Dodaj lek',
            child: SearchSingleChoice<String>(
              hint: 'Szukaj leku…',
              options: [for (final lek in listaLekow) ChoiceOption(value: lek, label: lek)],
              selected: _lek,
              onChanged: (lek) => setState(() => _lek = lek),
            ),
          ),
          FormSection(
            label: 'Dawka',
            child: DoseInput(
              controller: _dawka,
              unit: _jednostka,
              onUnitChanged: (j) => setState(() => _jednostka = j),
            ),
          ),
          FormSection(
            label: 'Ile opakowań?',
            child: QuantityStepper(value: _ilosc, onChanged: (ilosc) => setState(() => _ilosc = ilosc)),
          ),
        ],
      ],
    );
  }
}
