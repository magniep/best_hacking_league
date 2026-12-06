import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import '../logika/planer.dart';
import '../logika/sztafeta.dart';
import 'components/option_button.dart';
import 'components/text_input.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// Zakładka dyżurnego „Do wydania” (finalny_plan.md, rozdział 5, „W punkcie:
/// wydanie kurierowi”): paczki z punktu, które jadą dalej, z kursem głównym
/// i rezerwowym. „Wydaj kurierowi”: kod paczki i kurs kuriera → ODEBRANE.
/// Punkt wydaje paczkę raz: wydana znika z listy.
class DyzurnyDoWydania extends StatelessWidget {
  const DyzurnyDoWydania({super.key, required this.punktId});

  final String punktId;

  @override
  Widget build(BuildContext context) {
    final teraz = context.watch<Zegar>().teraz();
    final planer = Provider.of<Planer>(context, listen: false);
    return ZdarzeniaBuilder(builder: (context, zdarzenia) {
      final lista = doWydania(zdarzenia, punktId, teraz: teraz, planer: planer);
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          if (lista.isEmpty) const PustaLista('Nie ma paczek do wydania. Paczki czekające na odbiorcę są w „Odbiór”.'),
          ...kartyWSekcjach(
            lista,
            kategoria: (p) => p.zlecenie.kategoria,
            karta: (p) => KartaSztafety(
              kategoria: p.zlecenie.kategoria,
              naglowek: 'Paczka ${p.kodPaczki}',
              tytul: '${p.zlecenie.nazwa} × ${p.zlecenie.ilosc}${p.zlecenie.pilne ? ', PILNE' : ''}',
              opis: _opisKursow(p, teraz),
              wyroznij: p.glowny != null && !p.glowny!.odjazd.isAfter(teraz.add(const Duration(minutes: 30))),
              akcje: [
                OptionButton(
                  label: 'Wydaj kurierowi',
                  selected: true,
                  onPressed: () => _wydaj(context, p, zdarzenia, teraz),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }

  static String _opisKursow(Przydzial p, DateTime teraz) {
    final g = p.glowny;
    if (g == null) return 'Brak trasy do ${nazwaPunktu(p.zlecenie.punktDocelowy ?? '')}: paczka czeka w punkcie.';
    final r = p.rezerwowy;
    return 'Główny: ${g.rutyna.nazwa}, ${kiedy(g.odjazd, teraz)} → ${nazwaPunktu(g.doPunktu)}'
        '${r == null ? '' : '\nZapasowy: ${r.rutyna.nazwa}, ${kiedy(r.odjazd, teraz)} → ${nazwaPunktu(r.doPunktu)}'}'
        '\nDo celu (${nazwaPunktu(p.zlecenie.punktDocelowy!)}) ok. ${kiedy(p.plan!.szacowanyPrzyjazd, teraz)}';
  }

  Future<void> _wydaj(BuildContext context, Przydzial p, List<Zdarzenie> zdarzenia, DateTime teraz) async {
    final kursy = kursyZPunktu(zdarzenia, punktId, teraz: teraz);
    final wybor = await showDialog<OdcinekPlanu>(
      context: context,
      builder: (_) => _WydajDialog(przydzial: p, kursy: kursy),
    );
    if (wybor == null || !context.mounted) return;
    await zapiszZdarzenie(
      context,
      idZgloszenia: p.idZgloszenia,
      potwierdzenie: 'Wydana: ${p.kodPaczki} dla ${wybor.rutyna.nazwa}.',
      tresc: TrescOdebrane(punktId: punktId, kodPaczki: p.kodPaczki, idKursu: wybor.idKursu),
    );
  }
}

/// Dyżurny przepisuje kod z paczki (sprawdza, że wydaje właściwą) i wybiera kurs
/// kuriera, który stoi przed nim, z kursów odjeżdżających teraz z punktu.
class _WydajDialog extends StatefulWidget {
  const _WydajDialog({required this.przydzial, required this.kursy});

  final Przydzial przydzial;
  final List<OdcinekPlanu> kursy;

  @override
  State<_WydajDialog> createState() => _WydajDialogState();
}

class _WydajDialogState extends State<_WydajDialog> {
  final _kod = TextEditingController();
  OdcinekPlanu? _kurs;

  @override
  void initState() {
    super.initState();
    _kod.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _kod.dispose();
    super.dispose();
  }

  static String _norm(String s) => s.trim().toUpperCase().replaceAll(' ', '');

  bool get _kodPasuje => _norm(_kod.text) == _norm(widget.przydzial.kodPaczki);

  String _etykieta(OdcinekPlanu k) {
    final p = widget.przydzial;
    final rola = p.glowny?.tenSamKurs(k.idKursu, k.dzien) ?? false
        ? ' (główny)'
        : (p.rezerwowy?.tenSamKurs(k.idKursu, k.dzien) ?? false)
            ? ' (zapasowy)'
            : '';
    return '${k.rutyna.nazwa}: ${hhmm(k.odjazd)} → ${nazwaPunktu(k.doPunktu)}$rola';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.black,
      title: Text('Wydaj paczkę ${widget.przydzial.kodPaczki}',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Przepisz kod z paczki', style: TextStyle(fontSize: 20, color: Colors.white)),
              const SizedBox(height: 8),
              TextInput(controller: _kod, hint: widget.przydzial.kodPaczki, autofocus: true),
              if (_kod.text.isNotEmpty && !_kodPasuje)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('To inny kod. Sprawdź paczkę.', style: TextStyle(fontSize: 18, color: Color(0xFFFF8A80))),
                ),
              const SizedBox(height: 20),
              const Text('Który kurier ją bierze?', style: TextStyle(fontSize: 20, color: Colors.white)),
              const SizedBox(height: 8),
              if (widget.kursy.isEmpty)
                const Text('Teraz nikt nie odjeżdża z tego punktu.',
                    style: TextStyle(fontSize: 18, color: Color(0xFFBDBDBD))),
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (final k in widget.kursy)
                  OptionButton(
                    label: _etykieta(k),
                    selected: identical(k, _kurs),
                    onPressed: () => setState(() => _kurs = k),
                  ),
              ]),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj', style: TextStyle(fontSize: 20, color: Colors.white)),
        ),
        TextButton(
          onPressed: _kodPasuje && _kurs != null ? () => Navigator.of(context).pop(_kurs) : null,
          child: const Text('Wydaj', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
