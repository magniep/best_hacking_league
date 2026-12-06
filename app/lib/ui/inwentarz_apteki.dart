import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/inwentarz.dart';
import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import '../logika/kategorie.dart';
import 'components/app_colors.dart';
import 'components/dose_input.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'components/point_picker.dart';
import 'components/quantity_stepper.dart';
import 'components/search_single_choice.dart';
import 'lista_artykulow.dart';
import 'lista_lekow.dart';

/// „Stan magazynu”: farmaceuta wpisuje, jakie leki apteka ma na stanie, a dyżurny
/// zwykłego punktu, jaką ma żywność i artykuły higieniczne (finalny_plan.md,
/// rozdział 4). Inwentarz zostaje na tym urządzeniu i nie jest wysyłany do innych.
/// Leki wydaje tylko apteka, a żywność i higienę tylko pozostałe punkty, więc
/// formularz pokazuje tylko to, co wybrany punkt może mieć.
class InwentarzApteki extends StatefulWidget {
  const InwentarzApteki({super.key});

  @override
  State<InwentarzApteki> createState() => _InwentarzAptekiState();
}

class _InwentarzAptekiState extends State<InwentarzApteki> {
  String? _aptekaId;

  /// Kategoria dodawanej pozycji w punkcie, który nie jest apteką.
  Kategoria _kategoria = Kategoria.jedzenie;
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

  bool get _toApteka => punktyDemo.any((p) => p.id == _aptekaId && p.category == 'apteka');

  bool get _gotowe => _aptekaId != null && _lek != null && (!_toApteka || _dawkaTekst != null);

  void _dodaj() {
    context.read<Inwentarz>().dodaj(
          _aptekaId!,
          _toApteka
              ? PozycjaInwentarza(idLeku: _lek!, dawka: _dawkaTekst!, ilosc: _ilosc)
              : PozycjaInwentarza(idLeku: _lek!, dawka: '', ilosc: _ilosc, kategoria: _kategoria),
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
    final aptekaId = _aptekaId;
    final pozycje = aptekaId == null ? const <PozycjaInwentarza>[] : inwentarz.pozycje(aptekaId);

    return FormPage(
      title: 'Stan magazynu',
      saveLabel: 'Dodaj do stanu',
      onSave: _gotowe ? _dodaj : null,
      children: [
        FormSection(
          label: 'Który punkt?',
          hint: 'Apteka wpisuje leki, pozostałe punkty żywność i higienę. '
              'Stan zostaje na tym urządzeniu. Nikt inny go nie widzi.',
          child: PointPicker(
            points: punktyDemo,
            selectedId: _aptekaId,
            onChanged: (id) => setState(() {
              _aptekaId = id;
              _lek = null;
            }),
          ),
        ),
        if (aptekaId != null) ...[
          FormSection(
            label: 'Na stanie',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pozycje.isEmpty)
                  const Text('Nic jeszcze nie wpisano.', style: TextStyle(fontSize: 20, color: AppColors.jasnoszary)),
                for (final (sekcja, lista) in wSekcjach(pozycje, (p) => p.kategoria)) ...[
                  // W aptece są same leki, więc nagłówek sekcji nic by nie mówił.
                  if (!_toApteka)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(nazwaKategorii(sekcja),
                          style:
                              const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.jasnoszary)),
                    ),
                  for (final p in lista)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppColors.ciemnoszary, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${p.nazwa} × ${p.ilosc}',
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
              ],
            ),
          ),
          if (_toApteka) ...[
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
          ] else ...[
            FormSection(
              label: 'Co dodajesz?',
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final k in kategoriePomocy.where((k) => k != Kategoria.leki))
                    OptionButton(
                      label: nazwaKategorii(k),
                      selected: k == _kategoria,
                      onPressed: () => setState(() {
                        _kategoria = k;
                        _lek = null;
                      }),
                    ),
                ],
              ),
            ),
            FormSection(
              label: _kategoria == Kategoria.jedzenie ? 'Która żywność?' : 'Który artykuł?',
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final artykul in artykulyKategorii(_kategoria))
                    OptionButton(
                      label: artykul,
                      selected: artykul == _lek,
                      onPressed: () => setState(() => _lek = artykul),
                    ),
                ],
              ),
            ),
          ],
          FormSection(
            label: _toApteka ? 'Ile opakowań?' : 'Ile sztuk?',
            child: QuantityStepper(value: _ilosc, onChanged: (ilosc) => setState(() => _ilosc = ilosc)),
          ),
        ],
      ],
    );
  }
}
