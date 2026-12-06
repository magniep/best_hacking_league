import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import '../logika/punkt.dart';
import 'components/option_button.dart';
import 'components/text_input.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// Zakładka dyżurnego „Odbiór” (zadanie A5; finalny_plan.md, rozdział 5,
/// „Ostatni odcinek”): paczki, dla których ten punkt jest docelowy. Odbiorca
/// (albo sąsiad) podaje 4-cyfrowe hasło, dyżurny je wpisuje: DOSTARCZONE.
/// Najpierw paczki odbiorców, którzy nie mogą wyjść.
///
/// Logika: `logika/punkt.dart` (`doOdbioru`, `odbior`). UWAGA: napisany bez
/// Fluttera, niesprawdzony.
class DyzurnyOdbior extends StatelessWidget {
  const DyzurnyOdbior({super.key, required this.punktId});

  final String punktId;

  @override
  Widget build(BuildContext context) {
    final teraz = context.watch<Zegar>().teraz();
    return ZdarzeniaBuilder(builder: (context, zdarzenia) {
      final lista = doOdbioru(zdarzenia, punktId);
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          if (lista.isEmpty) const PustaLista('Żadna paczka nie czeka tu na odbiorcę.'),
          ...kartyWSekcjach(
            lista,
            kategoria: (p) => p.tresc.kategoria,
            karta: (p) => KartaSztafety(
              kategoria: p.tresc.kategoria,
              naglowek: 'Paczka ${p.kodPaczki}, czeka od ${kiedy(p.od, teraz)}',
              tytul: '${p.tresc.nazwa} × ${p.tresc.ilosc}',
              opis: [
                if (p.nieMozeWyjsc) 'Odbiorca nie może wyjść: znajdź kogoś z jego klatki, kto zaniesie paczkę.',
                if (p.tresc.wImieniu) 'Zgłoszone w czyimś imieniu: hasło zna osoba, która zgłaszała.',
                'Wydaj tylko na hasło odbioru.',
              ].join('\n'),
              wyroznij: p.nieMozeWyjsc,
              akcje: [
                OptionButton(
                  label: 'Wydaj na hasło',
                  selected: true,
                  onPressed: () => _wydaj(context, p, zdarzenia),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }

  Future<void> _wydaj(BuildContext context, PaczkaDoOdbioru p, List<Zdarzenie> zdarzenia) async {
    final wynik = await showDialog<WydajOdbiorcy>(
      context: context,
      builder: (_) => _HasloDialog(paczka: p, punktId: punktId, zdarzenia: zdarzenia),
    );
    if (wynik == null || !context.mounted) return;
    await zapiszZdarzenie(
      context,
      idZgloszenia: wynik.idZgloszenia,
      tresc: wynik.tresc,
      potwierdzenie: 'Wydana: ${p.kodPaczki}. Zgłoszenie zamknięte.',
    );
  }
}

class _HasloDialog extends StatefulWidget {
  const _HasloDialog({required this.paczka, required this.punktId, required this.zdarzenia});

  final PaczkaDoOdbioru paczka;
  final String punktId;
  final List<Zdarzenie> zdarzenia;

  @override
  State<_HasloDialog> createState() => _HasloDialogState();
}

class _HasloDialogState extends State<_HasloDialog> {
  final _haslo = TextEditingController();
  String? _blad;

  @override
  void initState() {
    super.initState();
    _haslo.addListener(() => setState(() => _blad = null));
  }

  @override
  void dispose() {
    _haslo.dispose();
    super.dispose();
  }

  void _sprawdz() {
    final wynik = odbior(widget.zdarzenia, punktId: widget.punktId, kod: widget.paczka.kodPaczki, haslo: _haslo.text);
    switch (wynik) {
      case WydajOdbiorcy():
        Navigator.of(context).pop(wynik);
      case ZleHaslo():
        setState(() => _blad = 'Złe hasło. Nie wydawaj paczki.');
      case BrakPaczkiDoOdbioru():
        setState(() => _blad = 'Tej paczki nie ma już do odbioru (może ktoś ją właśnie wydał).');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.black,
      title: Text('Wydaj ${widget.paczka.kodPaczki}',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Hasło odbioru (4 cyfry) od odbiorcy', style: TextStyle(fontSize: 20, color: Colors.white)),
            const SizedBox(height: 8),
            TextInput(controller: _haslo, hint: 'np. 0427', autofocus: true, keyboardType: TextInputType.number),
            if (_blad != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_blad!, style: const TextStyle(fontSize: 18, color: Color(0xFFFF8A80))),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj', style: TextStyle(fontSize: 20, color: Colors.white)),
        ),
        TextButton(
          onPressed: _haslo.text.trim().length == 4 ? _sprawdz : null,
          child: const Text('Wydaj', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
