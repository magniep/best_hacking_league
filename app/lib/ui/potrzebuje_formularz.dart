import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/haslo_odbioru.dart';
import '../dane/magazyn_zdarzen.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import '../logika/kategorie.dart';
import 'components/dose_input.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'components/point_picker.dart';
import 'components/quantity_stepper.dart';
import 'components/search_single_choice.dart';
import 'lista_artykulow.dart';
import 'lista_lekow.dart';

/// „Potrzebuję pomocy”: zapisuje zdarzenie ZLECENIE (finalny_plan.md, rozdział 6).
///
/// Pierwszy krok to kategoria: leki, żywność albo higiena. Jedno zgłoszenie to
/// jedna kategoria, więc lek nigdy nie jedzie w jednej paczce z makaronem.
/// Lek ma wyszukiwarkę i dawkę; żywność i higiena krótką listę i liczbę sztuk.
///
/// Paczka jedzie do punktu przekazania przy domu, a nie pod drzwi: tam odbiera
/// ją zgłaszający (albo sąsiad) na hasło odbioru. Adresu domu nie zapisujemy.
class PotrzebujeFormularz extends StatefulWidget {
  const PotrzebujeFormularz({super.key});

  @override
  State<PotrzebujeFormularz> createState() => _PotrzebujeFormularzState();
}

class _PotrzebujeFormularzState extends State<PotrzebujeFormularz> {
  Kategoria? _kategoria;

  /// Lek ze słownika albo artykuł z listy żywności lub higieny.
  String? _lek;
  final _dawka = TextEditingController();
  String _jednostka = jednostkiDawki.first;
  int _ilosc = 1;
  String? _punktId;
  bool _wImieniu = false;
  bool _nieMogeWyjsc = false;
  bool _pilne = false;
  int _waznoscGodzin = 48;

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

  bool get _toLek => _kategoria == Kategoria.leki;

  bool get _gotowe => _kategoria != null && _lek != null && (!_toLek || _dawkaTekst != null) && _punktId != null;

  void _wybierzKategorie(Kategoria k) => setState(() {
        if (k == _kategoria) return;
        _kategoria = k;
        // Pozycja z innej kategorii nie ma tu sensu.
        _lek = null;
        _ilosc = 1;
        _pilne = false;
      });

  Future<void> _zapisz() async {
    final magazyn = context.read<MagazynZdarzen>();
    final autor = context.read<Urzadzenie>().id;
    final nawigator = Navigator.of(context);
    final punkt = punktyDemo.firstWhere((p) => p.id == _punktId);
    final haslo = noweHasloOdbioru();

    await magazyn.dodaj(Zdarzenie.nowe(
      autor: autor,
      teraz: context.read<Zegar>().teraz(),
      waznosc: Duration(hours: _waznoscGodzin),
      tresc: TrescZlecenie(
        kategoria: _kategoria!,
        nazwa: _toLek ? '$_lek $_dawkaTekst' : _lek!,
        // Do czasu wyboru domu na mapie: położenie punktu docelowego.
        dom: punkt.polozenie,
        punktDocelowy: punkt.id,
        idLeku: _lek,
        dawka: _toLek ? _dawkaTekst : null,
        ilosc: _ilosc,
        wImieniu: _wImieniu,
        nieMogeWyjsc: _nieMogeWyjsc,
        pilne: _toLek && _pilne,
        skrotHasla: skrotHaslaOdbioru(haslo),
      ),
    ));

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Zgłoszenie wysłane', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Paczka przyjedzie do punktu: ${punkt.name}.', style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 16),
            const Text('Hasło odbioru (zapisz je na kartce):', style: TextStyle(fontSize: 20)),
            const SizedBox(height: 8),
            Text(haslo, style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900, letterSpacing: 8)),
            const SizedBox(height: 8),
            const Text('Podaj je dyżurnemu przy odbiorze. Bez hasła paczki nie wydamy.',
                style: TextStyle(fontSize: 18)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Zapisałem', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    nawigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final kategoria = _kategoria;
    return FormPage(
      title: 'Potrzebuję pomocy',
      saveLabel: 'Wyślij zgłoszenie',
      onSave: _gotowe ? _zapisz : null,
      children: [
        FormSection(
          label: 'Czego potrzebujesz?',
          hint: 'Jedno zgłoszenie to jedna kategoria. Potrzebujesz leku i jedzenia? Wyślij dwa zgłoszenia.',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final k in kategoriePomocy)
                OptionButton(
                  label: nazwaKategorii(k),
                  selected: k == kategoria,
                  onPressed: () => _wybierzKategorie(k),
                ),
            ],
          ),
        ),
        if (kategoria == Kategoria.leki) ...[
          FormSection(
            label: 'Jakiego leku potrzebujesz?',
            hint: 'Tylko leki ratujące i podtrzymujące życie. Wydaje je wyłącznie apteka.',
            child: SearchSingleChoice<String>(
              hint: 'Szukaj leku…',
              options: [for (final lek in listaLekow) ChoiceOption(value: lek, label: lek)],
              selected: _lek,
              onChanged: (lek) => setState(() => _lek = lek),
            ),
          ),
          FormSection(
            label: 'Dawka',
            hint: 'Jak na opakowaniu, np. 75 µg.',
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
        ] else if (kategoria != null) ...[
          FormSection(
            label: kategoria == Kategoria.jedzenie ? 'Jakiej żywności potrzebujesz?' : 'Jakiego artykułu potrzebujesz?',
            hint: 'Wydają je punkty pomocy, które mają to w magazynie.',
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final artykul in artykulyKategorii(kategoria))
                  OptionButton(
                    label: artykul,
                    selected: artykul == _lek,
                    onPressed: () => setState(() => _lek = artykul),
                  ),
              ],
            ),
          ),
          FormSection(
            label: 'Ile sztuk?',
            child: QuantityStepper(value: _ilosc, onChanged: (ilosc) => setState(() => _ilosc = ilosc)),
          ),
        ],
        FormSection(
          label: 'Punkt przekazania najbliżej domu',
          hint: 'Tu przyjedzie paczka. Odbierzesz ją Ty albo sąsiad, na hasło odbioru.',
          child: PointPicker(
            points: punktyDemo,
            selectedId: _punktId,
            onChanged: (id) => setState(() => _punktId = id),
          ),
        ),
        FormSection(
          label: 'Dla kogo?',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OptionButton(label: 'Dla siebie', selected: !_wImieniu, onPressed: () => setState(() => _wImieniu = false)),
              OptionButton(label: 'W czyimś imieniu', selected: _wImieniu, onPressed: () => setState(() => _wImieniu = true)),
            ],
          ),
        ),
        FormSection(
          label: 'Czy odbiorca może przyjść do punktu?',
          hint: 'Jeśli nie, dyżurny poszuka kogoś z jego klatki.',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OptionButton(label: 'Tak', selected: !_nieMogeWyjsc, onPressed: () => setState(() => _nieMogeWyjsc = false)),
              OptionButton(label: 'Nie może wyjść', selected: _nieMogeWyjsc, onPressed: () => setState(() => _nieMogeWyjsc = true)),
            ],
          ),
        ),
        // „Pilne” dotyczy tylko leków: one i tak jadą przed żywnością i higieną.
        if (_toLek)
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
