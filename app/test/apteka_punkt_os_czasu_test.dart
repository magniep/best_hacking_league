// Logika pod ekrany osoby A: farmaceuta (A4), dyżurny „Przyjmij” i „Odbiór” (A5),
// oś czasu zgłaszającego (A6). Scenariusz z finalny_plan.md, rozdział 9:
// Letrox 75 z Grochowa (P10) do Żoliborza (P04) przez P02 i P03.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/haslo_odbioru.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/apteka.dart';
import 'package:pomoc_sasiedzka/logika/os_czasu.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/punkt.dart';
import 'package:pomoc_sasiedzka/logika/wybor_apteki.dart';

DateTime _o(int h, [int m = 0]) => DateTime(2026, 12, 6, h, m);
final _punkty = {for (final p in punktyDemo) p.id: p};
final _demo = zdarzeniaDemo(DateTime(2026, 12, 6));
const _haslo = '0427';
const _kod = 'P10-K7B';

final _zlecenie = Zdarzenie.nowe(
  autor: 'sasiad',
  teraz: _o(10),
  tresc: TrescZlecenie(
    kategoria: Kategoria.leki,
    nazwa: 'lewotyroksyna 75 µg',
    dom: _punkty['P04']!.polozenie,
    punktDocelowy: 'P04',
    idLeku: 'lewotyroksyna',
    dawka: '75 µg',
    wImieniu: true,
    skrotHasla: skrotHaslaOdbioru(_haslo),
  ),
);
final _id = _zlecenie.id;

Zdarzenie _z(String autor, Tresc t, DateTime kiedy) =>
    Zdarzenie.nowe(autor: autor, tresc: t, idZgloszenia: _id, teraz: kiedy);

final _gotowoscP10 = _z('grochow', const TrescOferta(ilosc: 1, punktId: 'P10'), _o(10, 1));
final _gotowoscP01 = _z('kabaty', const TrescOferta(ilosc: 1, punktId: 'P01'), _o(10, 2));
final _nadane = _z('grochow', const TrescPrzekazane(punktId: 'P10', kodPaczki: _kod), _o(10, 50));
final _bioreZosia = _z('demo-zosia', TrescBiore(zPunktu: 'P10', doPunktu: 'P02', odbior: _o(11), idRutyny: 'demo-rutyna-zosia'), _o(10, 55));
final _uZosi = _z('dyzurny-p10', const TrescOdebrane(punktId: 'P10', kodPaczki: _kod, idKursu: 'demo-rutyna-zosia'), _o(11));
final _wP02 = _z('dyzurny-p02', const TrescPrzekazane(punktId: 'P02', kodPaczki: _kod), _o(11, 40));
final _uAnny = _z('dyzurny-p02', const TrescOdebrane(punktId: 'P02', kodPaczki: _kod, idKursu: 'demo-rutyna-anna'), _o(12, 15));
final _wP03 = _z('dyzurny-p03', const TrescPrzekazane(punktId: 'P03', kodPaczki: _kod), _o(12, 40));
final _uMarka = _z('dyzurny-p03', const TrescOdebrane(punktId: 'P03', kodPaczki: _kod, idKursu: 'demo-rutyna-marek'), _o(16));
final _wP04 = _z('dyzurny-p04', const TrescPrzekazane(punktId: 'P04', kodPaczki: _kod), _o(16, 30));
final _wydane = _z('dyzurny-p04', const TrescDostarczone(punktId: 'P04'), _o(17));

/// Planer z jedną trasą na wszystko: dociera o 16:30.
class _Planer implements Planer {
  const _Planer(this.jest);
  final bool jest;

  @override
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
    WykluczKurs? wyklucz,
  }) {
    if (!jest) return null;
    final r = Rutyna(id: 'r', autor: 'k', nazwa: 'k', zPunktu: zPunktu, doPunktu: doPunktu, dni: const [7], odjazd: 0, przyjazd: 0);
    return PlanTrasy([OdcinekPlanu(rutyna: r, odjazd: od, przyjazd: _o(16, 30))]);
  }
}

List<Zdarzenie> _dane(List<Zdarzenie> inne) => [..._demo, _zlecenie, ...inne];

void main() {
  group('Farmaceuta (A4)', () {
    test('kod paczki: ID apteki i 3 znaki bez łatwych do pomylenia', () {
      final kod = nowyKodPaczki('P10', Random(7));
      expect(kod, matches(RegExp(r'^P10-[A-HJKMNP-Z2-9]{3}$')));
    });

    List<ZadanieFarmaceuty> zadania(List<Zdarzenie> inne, DateTime teraz, String ja, String apteka) =>
        zadaniaFarmaceuty(zdarzenia: _dane(inne), ja: ja, apteki: {apteka}, punkty: _punkty, teraz: teraz);

    test('Grochów: najpierw czeka, po 10:43 „Spakuj”, po nadaniu znika', () {
      expect(zadania([_gotowoscP10], _o(10, 30), 'grochow', 'P10').single.stan, isA<CzekajDo>());
      final spakuj = zadania([_gotowoscP10], _o(10, 45), 'grochow', 'P10').single;
      expect(spakuj.stan, isA<Spakuj>());
      expect(nadaj(spakuj, _kod).punktId, 'P10');
      expect(nieMam(spakuj).idZdarzenia, _gotowoscP10.id);
      expect(zadania([_gotowoscP10, _nadane], _o(10, 51), 'grochow', 'P10'), isEmpty);
    });

    test('Kabaty: cudza GOTOWOŚĆ ich nie dotyczy; po nadaniu w Grochowie znikają (przed terminem)', () {
      expect(zadania([_gotowoscP01, _gotowoscP10], _o(10, 30), 'kabaty', 'P01').single.aptekaId, 'P01');
      expect(zadania([_gotowoscP01, _gotowoscP10, _nadane], _o(10, 51), 'kabaty', 'P01'), isEmpty);
    });

    test('Kabaty po swoim terminie: „Nie wysyłaj” na górze listy', () {
      final z = zadania([_gotowoscP01, _gotowoscP10, _nadane], _o(11, 10), 'kabaty', 'P01').single;
      expect((z.stan as Wycofaj).odlozNaPolke, isTrue);
    });
  });

  group('Dyżurny: przyjęcie i odbiór (A5)', () {
    test('„Przyjmij” w P02 paczkę od Zosi (kod bez względu na wielkość liter)', () {
      final w = przyjmij(_dane([_nadane, _uZosi]), punktId: 'P02', kod: ' p10-k7b ') as PrzyjmijPaczke;
      expect((w.idZgloszenia, w.tresc.punktId, w.tresc.kodPaczki, w.toPunktDocelowy), (_id, 'P02', _kod, false));
    });

    test('„Przyjmij”: nieznany kod, drugi raz w tym samym punkcie, zgłoszenie zamknięte', () {
      expect(przyjmij(_dane([_nadane]), punktId: 'P02', kod: 'XXX'), isA<NieznanyKod>());
      expect(przyjmij(_dane([_nadane, _uZosi, _wP02]), punktId: 'P02', kod: _kod), isA<JuzWPunkcie>());
      final anulowane = _z('sasiad', const TrescAnulowane(), _o(11));
      expect(przyjmij(_dane([_nadane, anulowane]), punktId: 'P02', kod: _kod), isA<ZgloszenieZamkniete>());
    });

    test('w punkcie docelowym: „Gotowe do odbioru”, odbiór tylko na dobre hasło', () {
      final dotarla = [_nadane, _uZosi, _wP02, _uAnny, _wP03, _uMarka];
      expect((przyjmij(_dane(dotarla), punktId: 'P04', kod: _kod) as PrzyjmijPaczke).toPunktDocelowy, isTrue);

      final wP04 = _dane([...dotarla, _wP04]);
      expect(doOdbioru(wP04, 'P04').single.kodPaczki, _kod);
      expect(doOdbioru(wP04, 'P03'), isEmpty);
      expect(odbior(wP04, punktId: 'P04', kod: _kod, haslo: '1111'), isA<ZleHaslo>());
      final ok = odbior(wP04, punktId: 'P04', kod: _kod, haslo: _haslo) as WydajOdbiorcy;
      expect((ok.idZgloszenia, ok.tresc.punktId), (_id, 'P04'));

      // Po wydaniu paczki nie ma już do odbioru.
      expect(odbior([...wP04, _wydane], punktId: 'P04', kod: _kod, haslo: _haslo), isA<BrakPaczkiDoOdbioru>());
    });

    test('odbiór paczki, która jeszcze nie dotarła: brak', () {
      expect(odbior(_dane([_nadane, _uZosi]), punktId: 'P04', kod: _kod, haslo: _haslo), isA<BrakPaczkiDoOdbioru>());
    });

    test('najpierw paczki odbiorców, którzy nie mogą wyjść', () {
      final drugie = Zdarzenie.nowe(
        autor: 'babcia',
        teraz: _o(9),
        tresc: TrescZlecenie(
          kategoria: Kategoria.leki,
          nazwa: 'x',
          dom: _punkty['P04']!.polozenie,
          punktDocelowy: 'P04',
          nieMogeWyjsc: true,
        ),
      );
      final wP04Drugie = Zdarzenie.nowe(
        autor: 'dyzurny-p04',
        teraz: _o(17),
        idZgloszenia: drugie.id,
        tresc: const TrescPrzekazane(punktId: 'P04', kodPaczki: 'P01-AAA'),
      );
      final lista = doOdbioru(_dane([_nadane, _wP04, drugie, wP04Drugie]), 'P04');
      expect(lista.map((p) => p.kodPaczki), ['P01-AAA', _kod]);
    });
  });

  group('Oś czasu (A6)', () {
    OsCzasu os(List<Zdarzenie> inne, DateTime teraz, {bool trasa = true}) =>
        osCzasu(zdarzenia: _dane(inne), idZgloszenia: _id, punkty: _punkty, planer: _Planer(trasa), teraz: teraz);

    test('cała droga, etapy po kolei z godzinami', () {
      final o = os([_gotowoscP01, _gotowoscP10, _nadane, _bioreZosia, _uZosi, _wP02, _uAnny, _wP03, _uMarka, _wP04, _wydane], _o(18));
      expect(o.zamknieta, isTrue);
      expect(o.etapy.map((e) => e.opis), [
        'Zgłoszono',
        'Apteka potwierdziła',
        'Nadane w aptece Apteka – Grochów',
        'Kurier potwierdził (Apteka – Grochów → ${_punkty['P02']!.name})',
        'W drodze (Apteka – Grochów → ${_punkty['P02']!.name})',
        'W punkcie ${_punkty['P02']!.name}',
        'W drodze (${_punkty['P02']!.name} → ${_punkty['P03']!.name})',
        'W punkcie ${_punkty['P03']!.name}',
        'W drodze (${_punkty['P03']!.name} → ${_punkty['P04']!.name})',
        'Gotowe do odbioru w ${_punkty['P04']!.name}',
        'Odebrane',
      ]);
      expect(o.etapy[2].kiedy, _o(10, 50));
      expect(o.komunikat, isNull);
    });

    test('zegar kuriera do przodu: „Kurier potwierdził” nie zostaje na dole osi', () {
      // Laptop kuriera ma czas przesunięty o godzinę: „Biorę” ma znacznik 12:55,
      // choć kliknięto je przed wydaniem paczki w P10 (11:00).
      final bioreDoPrzodu = _z('demo-zosia',
          TrescBiore(zPunktu: 'P10', doPunktu: 'P02', odbior: _o(11), idRutyny: 'demo-rutyna-zosia'), _o(12, 55));
      final opisy = os([_gotowoscP10, _nadane, bioreDoPrzodu, _uZosi, _wP02, _uAnny, _wP03], _o(13))
          .etapy
          .map((e) => e.opis)
          .toList();
      expect(opisy.last, 'W punkcie ${_punkty['P03']!.name}');
      expect(opisy.indexOf('Kurier potwierdził (Apteka – Grochów → ${_punkty['P02']!.name})'),
          opisy.indexOf('W drodze (Apteka – Grochów → ${_punkty['P02']!.name})') - 1);
    });

    test('pierwsza godzina bez apteki: cisza; potem szczery komunikat z najbliższą apteką', () {
      expect(os([], _o(10, 30)).komunikat, isNull);
      final k = os([], _o(11)).komunikat!;
      expect(k, contains('Żadna apteka jeszcze nie potwierdziła'));
      expect(k, contains('Apteka – Grochów'));
      expect(k, contains('112'));
    });

    test('paczka w punkcie: szacowany odbiór z planera albo komunikat „brak trasy”', () {
      expect(os([_gotowoscP10, _nadane], _o(10, 51)).szacowanyOdbior, _o(16, 30));
      final bezTrasy = os([_gotowoscP10, _nadane], _o(10, 51), trasa: false);
      expect(bezTrasy.szacowanyOdbior, isNull);
      expect(bezTrasy.komunikat, contains('nie ma trasy'));
    });

    test('ostatni odcinek u kuriera: szacunek to przyjazd jego kursu', () {
      final o = os([_gotowoscP10, _nadane, _uZosi, _wP02, _uAnny, _wP03, _uMarka], _o(16, 5));
      final marek = (_demo.firstWhere((z) => z.id == 'demo-rutyna-marek').tresc as TrescRutyna).przyjazd;
      expect(o.szacowanyOdbior, DateTime(2026, 12, 6, marek ~/ 60, marek % 60));
    });

    test('cofnięte „Biorę” nie trafia na oś', () {
      final r = Zdarzenie.nowe(autor: 'demo-zosia', teraz: _o(10, 56), tresc: TrescRezygnacja(idZdarzenia: _bioreZosia.id));
      final o = os([_gotowoscP10, _nadane, _bioreZosia, r], _o(10, 57));
      expect(o.etapy.where((e) => e.opis.startsWith('Kurier')), isEmpty);
    });
  });
}
