import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/magazyn_zdarzen.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import '../logika/kategorie.dart';
import '../logika/planer.dart';
import '../logika/sztafeta.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// „Moje kursy”: powiadomienia kuriera (finalny_plan.md, rozdział 5, „Powiadomienia”).
///
/// - kurs główny: „Biorę” / „Nie dam rady”,
/// - kurs rezerwowy: tylko informacja, nic nie trzeba klikać,
/// - zapowiedź dalszego odcinka: „zajrzyj do punktu”,
/// - „Nikogo nie ma w punkcie”: PUNKT_PUSTY i najbliższy otwarty punkt.
///
/// Wszystko liczy `powiadomieniaKuriera` z `logika/sztafeta.dart`.
class EkranKuriera extends StatelessWidget {
  const EkranKuriera({super.key});

  @override
  Widget build(BuildContext context) {
    final ja = context.watch<Urzadzenie>().id;
    final teraz = context.watch<Zegar>().teraz();
    final planer = Provider.of<Planer>(context, listen: false);

    return ZdarzeniaBuilder(builder: (context, zdarzenia) {
      final powiadomienia = powiadomieniaKuriera(zdarzenia, autor: ja, teraz: teraz, planer: planer);
      return FormPage(
        title: 'Moje kursy',
        saveLabel: 'Nikogo nie ma w punkcie',
        onSave: () => _nikogoNieMa(context),
        children: [
          if (powiadomienia.isEmpty)
            const PustaLista('Nic dla Ciebie teraz. Gdy paczka będzie na Twojej trasie, zobaczysz ją tutaj.'),
          for (final p in powiadomienia) _karta(context, p, zdarzenia, ja, teraz),
        ],
      );
    });
  }

  Widget _karta(BuildContext context, PowiadomienieKuriera p, List<Zdarzenie> zdarzenia, String ja, DateTime teraz) {
    final o = p.odcinek;
    final trasa = '${nazwaPunktu(o.zPunktu)} → ${nazwaPunktu(o.doPunktu)}';
    final kategoria = p.zlecenie.kategoria;
    final paczka = '${p.kodPaczki == null ? 'paczka' : 'paczka ${p.kodPaczki}'} ${zCzym(kategoria)}';
    final lek = '${p.zlecenie.nazwa}${p.zlecenie.pilne ? ', PILNE' : ''}';

    switch (p.rola) {
      case RolaKuriera.glowny:
        return KartaSztafety(
          kategoria: kategoria,
          naglowek: p.potwierdzone ? 'Twój kurs: potwierdzony' : 'Twój kurs: paczka na Twojej trasie',
          tytul: '${_wielka(kiedy(o.odjazd, teraz))} jedziesz: $trasa',
          opis: p.potwierdzone
              ? 'Weź $paczka od dyżurnego w punkcie ${nazwaPunktu(o.zPunktu)} ($lek).'
              : 'Zabierzesz $paczka ($lek)?',
          wyroznij: !p.potwierdzone,
          akcje: [
            if (!p.potwierdzone)
              OptionButton(
                label: 'Biorę',
                selected: true,
                onPressed: () => zapiszZdarzenie(
                  context,
                  idZgloszenia: p.idZgloszenia,
                  potwierdzenie: 'Dzięki! Zgłaszający widzi, że kurier potwierdził.',
                  tresc: TrescBiore(zPunktu: o.zPunktu, doPunktu: o.doPunktu, odbior: o.odjazd, idRutyny: o.idKursu),
                ),
              ),
            OptionButton(
              label: 'Nie dam rady',
              onPressed: () => zapiszZdarzenie(
                context,
                idZgloszenia: p.idZgloszenia,
                potwierdzenie: 'W porządku. Paczkę weźmie ktoś inny.',
                tresc: TrescRezygnacja(
                  // Cofa też moje „Biorę”, jeśli było.
                  idZdarzenia: _mojeBiore(zdarzenia, ja, p)?.id,
                  idKursu: o.idKursu,
                  dzien: o.dzien,
                ),
              ),
            ),
          ],
        );
      case RolaKuriera.rezerwowy:
        return KartaSztafety(
          kategoria: kategoria,
          naglowek: 'Zapasowo',
          tytul: 'Jeśli ${kiedy(o.odjazd, teraz)} w punkcie ${nazwaPunktu(o.zPunktu)} będzie leżeć $paczka, '
              'weź ją do ${nazwaPunktu(o.doPunktu)}.',
          opis: 'Nic nie musisz klikać. Wystarczy, że zajrzysz do punktu, jeśli i tak tam będziesz.',
        );
      case RolaKuriera.zapowiedz:
        return KartaSztafety(
          kategoria: kategoria,
          naglowek: 'Zapowiedź',
          tytul: 'Prawdopodobnie ${kiedy(o.odjazd, teraz)} w punkcie ${nazwaPunktu(o.zPunktu)} '
              'będzie paczka ${zCzym(kategoria)} na Twoją trasę.',
          opis: 'Zajrzyj do punktu. To jeszcze nie jest pewne i nic nie musisz potwierdzać.',
        );
    }
  }

  static String _wielka(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static Zdarzenie? _mojeBiore(List<Zdarzenie> zdarzenia, String ja, PowiadomienieKuriera p) => zdarzenia
      .where((z) =>
          z.autor == ja &&
          z.idZgloszenia == p.idZgloszenia &&
          z.tresc is TrescBiore &&
          (z.tresc as TrescBiore).zPunktu == p.odcinek.zPunktu &&
          (z.tresc as TrescBiore).doPunktu == p.odcinek.doPunktu)
      .firstOrNull;

  /// „Nikogo nie ma”: kurier wybiera punkt, powstaje PUNKT_PUSTY, a aplikacja
  /// podpowiada najbliższy otwarty punkt.
  Future<void> _nikogoNieMa(BuildContext context) async {
    final punktId = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: const Text('W którym punkcie nikogo nie ma?',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
        content: SingleChildScrollView(
          child: Wrap(spacing: 10, runSpacing: 10, children: [
            for (final p in punktyDemo)
              OptionButton(label: p.name, onPressed: () => Navigator.of(context).pop(p.id)),
          ]),
        ),
      ),
    );
    if (punktId == null || !context.mounted) return;

    final magazyn = context.read<MagazynZdarzen>();
    final teraz = context.read<Zegar>().teraz();
    await zapiszZdarzenie(
      context,
      tresc: TrescPunktPusty(punktId: punktId),
      potwierdzenie: 'Zapisane: w punkcie ${nazwaPunktu(punktId)} nikogo nie ma.',
    );

    final otwarte = otwartePunkty(await magazyn.wszystkie(), teraz)..remove(punktId);
    final tu = punktyDemo.firstWhere((p) => p.id == punktId).polozenie;
    const odleglosc = Distance();
    final najblizszy = punktyDemo.where((p) => otwarte.containsKey(p.id)).toList()
      ..sort((a, b) => odleglosc(tu, a.polozenie).compareTo(odleglosc(tu, b.polozenie)));
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Najbliższy otwarty punkt', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        content: Text(
          najblizszy.isEmpty
              ? 'Teraz żaden punkt nie jest otwarty. Zabierz paczkę i zostaw ją przy następnym przejeździe.'
              : '${najblizszy.first.name} (${najblizszy.first.address}), '
                  'otwarte do ${hhmm(otwarte[najblizszy.first.id]!)}, '
                  '${(odleglosc(tu, najblizszy.first.polozenie) / 1000).toStringAsFixed(1)} km stąd.\n\n'
                  'Jeśli tam nie dojdziesz, zabierz paczkę i zostaw ją przy następnym przejeździe.',
          style: const TextStyle(fontSize: 20),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Rozumiem', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
