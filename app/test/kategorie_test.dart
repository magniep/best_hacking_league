// Kategorie pomocy: leki wydaje tylko apteka, żywność i higienę tylko pozostałe
// punkty, a listy są dzielone na sekcje, żeby kategorie się nie mieszały.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/apteka.dart';
import 'package:pomoc_sasiedzka/logika/automat_apteki.dart';
import 'package:pomoc_sasiedzka/logika/kategorie.dart';
import 'package:pomoc_sasiedzka/logika/moje_zadanie.dart';
import 'package:pomoc_sasiedzka/logika/os_czasu.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/walidacja.dart';
import 'package:pomoc_sasiedzka/logika/wybor_apteki.dart';

DateTime _o(int h, [int m = 0]) => DateTime(2026, 12, 6, h, m);
final _punkty = {for (final p in punktyDemo) p.id: p};
final _demo = zdarzeniaDemo(DateTime(2026, 12, 6));

Zdarzenie _zlecenie(Kategoria kategoria, String co, {String cel = 'P06', int ilosc = 1, String? dawka}) => Zdarzenie.nowe(
      autor: 'zglaszajacy',
      teraz: _o(10),
      tresc: TrescZlecenie(
        kategoria: kategoria,
        nazwa: co,
        dom: _punkty[cel]!.polozenie,
        punktDocelowy: cel,
        idLeku: co,
        dawka: dawka,
        ilosc: ilosc,
      ),
    );

List<NoweZdarzenieApteki> _krok(Zdarzenie zlecenie, Map<String, List<PozycjaInwentarza>> inwentarz,
        {List<Zdarzenie> inne = const []}) =>
    krokApteki(
      zdarzenia: [..._demo, zlecenie, ...inne],
      ja: 'laptop',
      inwentarz: inwentarz,
      punkty: _punkty,
      planer: const PlanerCsa(),
      teraz: _o(10, 5),
    );

void main() {
  final sklep = {'P06': inwentarzDemo['P06']!};

  group('kto wydaje', () {
    test('sklep z magazynem zgłasza gotowość na żywność i na higienę', () {
      for (final z in [_zlecenie(Kategoria.jedzenie, 'chleb'), _zlecenie(Kategoria.higiena, 'mydło')]) {
        final nowe = _krok(z, sklep);
        expect(nowe, hasLength(1));
        expect((nowe.single.tresc as TrescOferta).punktId, 'P06');
      }
    });

    test('sklep nie zgłasza się, gdy nie ma tylu sztuk', () {
      expect(_krok(_zlecenie(Kategoria.jedzenie, 'chleb', ilosc: 7), sklep), isEmpty);
      expect(_krok(_zlecenie(Kategoria.jedzenie, 'makaron'), sklep), isEmpty);
    });

    test('apteka nie wydaje żywności, nawet gdyby miała ją w inwentarzu', () {
      const stan = [PozycjaInwentarza(idLeku: 'chleb', dawka: '', ilosc: 5, kategoria: Kategoria.jedzenie)];
      expect(_krok(_zlecenie(Kategoria.jedzenie, 'chleb', cel: 'P10'), {'P10': stan}), isEmpty);
    });

    test('sklep nie wydaje leku, nawet gdyby miał go w inwentarzu', () {
      const stan = [PozycjaInwentarza(idLeku: 'lewotyroksyna', dawka: '75 µg', ilosc: 5)];
      expect(_krok(_zlecenie(Kategoria.leki, 'lewotyroksyna', dawka: '75 µg'), {'P06': stan}), isEmpty);
    });

    test('apteka dalej zgłasza gotowość na lek', () {
      final nowe = _krok(_zlecenie(Kategoria.leki, 'lewotyroksyna', cel: 'P10', dawka: '75 µg'), {'P10': inwentarzDemo['P10']!});
      expect(nowe, hasLength(1));
    });

    test('rezerwacja żywności: drugie zgłoszenie nie dostaje tego, co obiecano pierwszemu', () {
      const stan = [PozycjaInwentarza(idLeku: 'chleb', dawka: '', ilosc: 1, kategoria: Kategoria.jedzenie)];
      final pierwsze = _zlecenie(Kategoria.jedzenie, 'chleb');
      final gotowosc = Zdarzenie.nowe(
        autor: 'laptop',
        idZgloszenia: pierwsze.id,
        teraz: _o(10, 1),
        tresc: const TrescOferta(ilosc: 1, punktId: 'P06'),
      );
      expect(rezerwacje([pierwsze, gotowosc], aptekaId: 'P06', idLeku: 'chleb', dawka: ''), 1);
      expect(_krok(_zlecenie(Kategoria.jedzenie, 'chleb'), {'P06': stan}, inne: [pierwsze, gotowosc]), isEmpty);
    });
  });

  group('walidacja', () {
    Zdarzenie gotowosc(Zdarzenie zlecenie, String punkt) => Zdarzenie.nowe(
          autor: 'laptop',
          idZgloszenia: zlecenie.id,
          teraz: _o(10, 1),
          tresc: TrescOferta(ilosc: 1, punktId: punkt),
        );
    bool wazne(Zdarzenie zlecenie, String punkt) {
      final g = gotowosc(zlecenie, punkt);
      return zdarzeniaWazne([..._demo, zlecenie, g]).contains(g);
    }

    test('gotowość na żywność tylko spoza apteki, na lek tylko z apteki', () {
      final chleb = _zlecenie(Kategoria.jedzenie, 'chleb');
      final lek = _zlecenie(Kategoria.leki, 'lewotyroksyna', dawka: '75 µg');
      expect(wazne(chleb, 'P06'), isTrue);
      expect(wazne(chleb, 'P10'), isFalse);
      expect(wazne(lek, 'P10'), isTrue);
      expect(wazne(lek, 'P06'), isFalse);
    });
  });

  group('napisy i kolejność', () {
    test('kod paczki zaczyna się od litery kategorii', () {
      expect(nowyKodPaczkiKategorii(Kategoria.leki, 'P10', Random(7)), startsWith('L-P10-'));
      expect(nowyKodPaczkiKategorii(Kategoria.jedzenie, 'P06', Random(7)), startsWith('Z-P06-'));
      expect(nowyKodPaczkiKategorii(Kategoria.higiena, 'P06', Random(7)), startsWith('H-P06-'));
    });

    test('sekcje: leki pierwsze, potem żywność, potem higiena; puste sekcje znikają', () {
      final sekcje = wSekcjach([Kategoria.higiena, Kategoria.leki, Kategoria.higiena], (k) => k);
      expect([for (final (k, lista) in sekcje) (k, lista.length)], [(Kategoria.leki, 1), (Kategoria.higiena, 2)]);
    });

    test('oś czasu żywności mówi o punkcie, nie o aptece', () {
      final z = _zlecenie(Kategoria.jedzenie, 'chleb');
      final nowe = _krok(z, sklep).single;
      final g = Zdarzenie.nowe(autor: 'laptop', idZgloszenia: z.id, teraz: _o(10, 5), tresc: nowe.tresc);
      final os = osCzasu(
        zdarzenia: [..._demo, z, g],
        idZgloszenia: z.id,
        punkty: _punkty,
        planer: const PlanerCsa(),
        teraz: _o(10, 10),
      );
      expect(os.etapy.map((e) => e.opis), contains('Punkt potwierdził, że ma to na stanie'));
    });

    test('„Moje zadanie” kuriera mówi, co jest w paczce', () {
      final z = _zlecenie(Kategoria.jedzenie, 'chleb', cel: 'P03');
      final biore = Zdarzenie.nowe(
        autor: 'kurier',
        idZgloszenia: z.id,
        teraz: _o(10, 5),
        tresc: TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: _o(12, 15)),
      );
      final zadanie = najblizszeZadanie([z, biore], autor: 'kurier', teraz: _o(11));
      expect(zadanie?.$1, startsWith('Przewieź paczkę z żywnością: '));
    });
  });
}
