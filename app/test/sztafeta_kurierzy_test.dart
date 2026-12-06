// Sztafeta (osoba B): główny i rezerwowy kurier, zapowiedzi, „Do wydania”,
// odnawianie rutyn. Scenariusz z finalny_plan.md, rozdział 9.

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/moje_zadanie.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/rutyny.dart';
import 'package:pomoc_sasiedzka/logika/sztafeta.dart';

final _dzien = DateTime(2026, 12, 6);
DateTime _o(String hhmm) => _dzien.add(Duration(minutes: minutyZGodziny(hhmm)));

const _kod = 'P10-K7B';
const _planer = PlanerCsa();

final _zlecenie = Zdarzenie(
  id: 'zg-1',
  idZgloszenia: 'zg-1',
  autor: 'zglaszajacy',
  utworzono: _o('08:30'),
  wazneDo: _o('08:30').add(const Duration(hours: 48)),
  tresc: TrescZlecenie(
    kategoria: Kategoria.leki,
    nazwa: 'lewotyroksyna 75 µg',
    dom: LatLng(52.269, 20.985),
    punktDocelowy: 'P04',
    idLeku: 'lewotyroksyna',
    dawka: '75 µg',
  ),
);

var _licznik = 0;
Zdarzenie _z(String autor, String hhmm, Tresc t, {String? zgloszenie = 'zg-1'}) => Zdarzenie(
      id: 'z-${_licznik++}',
      autor: autor,
      idZgloszenia: zgloszenie,
      utworzono: _o(hhmm),
      wazneDo: _o(hhmm).add(const Duration(days: 3)),
      tresc: t,
    );

final _nadanaWP10 = _z('demo-dyzurny-P10', '08:45', const TrescPrzekazane(punktId: 'P10', kodPaczki: _kod));
final _uZosi = _z('demo-dyzurny-P10', '09:00', const TrescOdebrane(punktId: 'P10', kodPaczki: _kod, idKursu: 'demo-rutyna-zosia'));
final _wP02 = _z('demo-dyzurny-P02', '09:40', const TrescPrzekazane(punktId: 'P02', kodPaczki: _kod));

List<Zdarzenie> _baza([List<Zdarzenie> dodatkowe = const []]) =>
    [...zdarzeniaDemo(_dzien), _zlecenie, ...dodatkowe];

List<Zdarzenie> get _wWierzbnie => _baza([_nadanaWP10, _uZosi, _wP02]);

void main() {
  group('Główny i rezerwowy', () {
    test('zgłoszenie bez nadanej paczki: brak przydziału', () {
      expect(glownyIRezerwowy(_baza(), 'zg-1', teraz: _o('08:40'), planer: _planer), isNull);
    });

    test('paczka w aptece Grochów: główna Zosia, rezerwowego brak', () {
      final p = glownyIRezerwowy(_baza([_nadanaWP10]), 'zg-1', teraz: _o('08:50'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-zosia');
      expect(p.rezerwowy, isNull);
      expect(p.plan!.szacowanyPrzyjazd, _o('16:40'));
      expect(p.kodPaczki, _kod);
    });

    test('paczka u kuriera: brak przydziału (nie leży w punkcie)', () {
      expect(glownyIRezerwowy(_baza([_nadanaWP10, _uZosi]), 'zg-1', teraz: _o('09:10'), planer: _planer), isNull);
    });

    test('paczka w Wierzbnie: główna Anna, rezerwowy Bartek', () {
      final p = glownyIRezerwowy(_wWierzbnie, 'zg-1', teraz: _o('10:00'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-anna');
      expect(p.rezerwowy!.rutyna.id, 'demo-rutyna-bartek');
      expect(p.plan!.odcinki.map((o) => o.rutyna.id), ['demo-rutyna-anna', 'demo-rutyna-marek']);
    });

    test('kolejność zdarzeń nie zmienia wyniku (każdy telefon liczy to samo)', () {
      final p = glownyIRezerwowy(_wWierzbnie.reversed, 'zg-1', teraz: _o('10:00'), planer: _planer)!;
      expect((p.glowny!.rutyna.id, p.rezerwowy!.rutyna.id), ('demo-rutyna-anna', 'demo-rutyna-bartek'));
    });

    test('Anna: „Nie dam rady” → główny Bartek', () {
      final rezygnacja = _z('demo-anna', '10:05', TrescRezygnacja(idKursu: 'demo-rutyna-anna', dzien: _dzien));
      final p = glownyIRezerwowy([..._wWierzbnie, rezygnacja], 'zg-1', teraz: _o('10:10'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-bartek');
      expect(p.rezerwowy, isNull);
    });

    test('cudze „Nie dam rady” nic nie zmienia', () {
      final rezygnacja = _z('ktos-obcy', '10:05', TrescRezygnacja(idKursu: 'demo-rutyna-anna', dzien: _dzien));
      final p = glownyIRezerwowy([..._wWierzbnie, rezygnacja], 'zg-1', teraz: _o('10:10'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-anna');
    });

    test('„Nie dam rady” dotyczy tylko tego zgłoszenia', () {
      final rezygnacja = _z('demo-anna', '10:05', TrescRezygnacja(idKursu: 'demo-rutyna-anna', dzien: _dzien),
          zgloszenie: 'inne');
      final p = glownyIRezerwowy([..._wWierzbnie, rezygnacja], 'zg-1', teraz: _o('10:10'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-anna');
    });

    test('Anna spóźniona do 30 min dalej jest główna, potem Bartek', () {
      expect(glownyIRezerwowy(_wWierzbnie, 'zg-1', teraz: _o('12:44'), planer: _planer)!.glowny!.rutyna.id,
          'demo-rutyna-anna');
      expect(glownyIRezerwowy(_wWierzbnie, 'zg-1', teraz: _o('12:46'), planer: _planer)!.glowny!.rutyna.id,
          'demo-rutyna-bartek');
    });

    test('„Nikogo nie ma” na Placu Zbawiciela: dziś przez P03 nie, trasa przechodzi na jutro', () {
      final pusty = _z('demo-bartek', '11:00', const TrescPunktPusty(punktId: 'P03'), zgloszenie: null);
      final p = glownyIRezerwowy([..._wWierzbnie, pusty], 'zg-1', teraz: _o('11:05'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-anna');
      expect(p.glowny!.dzien, DateTime(2026, 12, 7));
    });

    test('brak dyżurów w punkcie docelowym: brak trasy', () {
      final bezP04 = _wWierzbnie.where((z) => !(z.tresc is TrescDyzur && (z.tresc as TrescDyzur).punktId == 'P04'));
      final p = glownyIRezerwowy(bezP04, 'zg-1', teraz: _o('10:00'), planer: _planer)!;
      expect(p.brakTrasy, isTrue);
      expect(p.glowny, isNull);
    });

    test('rezerwowy to nie ten sam kurier jutro', () {
      final p = glownyIRezerwowy(_baza([_nadanaWP10]), 'zg-1', teraz: _o('08:50'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-zosia');
      expect(p.rezerwowy, isNull);
    });

    test('paczka w punkcie docelowym albo dostarczona: brak przydziału', () {
      final wP04 = _z('demo-dyzurny-P04', '16:40', const TrescPrzekazane(punktId: 'P04', kodPaczki: _kod));
      expect(glownyIRezerwowy([..._wWierzbnie, wP04], 'zg-1', teraz: _o('16:45'), planer: _planer), isNull);
      final dostarczona = _z('demo-dyzurny-P02', '10:00', const TrescDostarczone(punktId: 'P04'));
      expect(glownyIRezerwowy([..._wWierzbnie, dostarczona], 'zg-1', teraz: _o('10:05'), planer: _planer), isNull);
    });
  });

  group('Powiadomienia kuriera', () {
    List<PowiadomienieKuriera> dla(String autor, List<Zdarzenie> z, String hhmm) =>
        powiadomieniaKuriera(z, autor: autor, teraz: _o(hhmm), planer: _planer);

    test('Anna główna, Bartek rezerwowy, Marek zapowiedź, Ola nic', () {
      final anna = dla('demo-anna', _wWierzbnie, '10:00');
      expect(anna.map((p) => p.rola), [RolaKuriera.glowny]);
      expect(anna.single.potwierdzone, isFalse);
      expect(anna.single.kodPaczki, _kod);

      expect(dla('demo-bartek', _wWierzbnie, '10:00').map((p) => p.rola), [RolaKuriera.rezerwowy]);

      final marek = dla('demo-marek', _wWierzbnie, '10:00');
      expect(marek.map((p) => p.rola), [RolaKuriera.zapowiedz]);
      expect(marek.single.odcinek.odjazd, _o('16:00'));

      expect(dla('demo-ola', _wWierzbnie, '10:00'), isEmpty);
    });

    test('po „Biorę” powiadomienie Anny jest potwierdzone', () {
      final biore = _z('demo-anna', '10:02',
          TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: _o('12:15'), idRutyny: 'demo-rutyna-anna'));
      expect(dla('demo-anna', [..._wWierzbnie, biore], '10:05').single.potwierdzone, isTrue);
    });

    test('„Biorę” złożone przed odnowieniem rutyny dalej obowiązuje', () {
      final biore = _z('demo-anna', '10:02',
          TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: _o('12:15'), idRutyny: 'demo-rutyna-anna'));
      final staraTresc = zdarzeniaDemo(_dzien).firstWhere((z) => z.id == 'demo-rutyna-anna').tresc;
      final nowa = _z('demo-anna', '10:03', staraTresc, zgloszenie: null);
      final rezygnacja = _z('demo-anna', '10:03', const TrescRezygnacja(idZdarzenia: 'demo-rutyna-anna'), zgloszenie: null);
      final powiadomienia = dla('demo-anna', [..._wWierzbnie, biore, nowa, rezygnacja], '10:05');
      expect(powiadomienia.single.rola, RolaKuriera.glowny);
      expect(powiadomienia.single.odcinek.rutyna.id, nowa.id);
      expect(powiadomienia.single.potwierdzone, isTrue);
    });

    test('paczka u Anny: Marek ma zapowiedź od Placu Zbawiciela', () {
      final uAnny = _z('demo-dyzurny-P02', '12:20',
          const TrescOdebrane(punktId: 'P02', kodPaczki: _kod, idKursu: 'demo-rutyna-anna'));
      final marek = dla('demo-marek', [..._wWierzbnie, uAnny], '12:25');
      expect(marek.single.rola, RolaKuriera.zapowiedz);
      expect(marek.single.odcinek.zPunktu, 'P03');
      expect(dla('demo-bartek', [..._wWierzbnie, uAnny], '12:25'), isEmpty);
    });

    test('zapowiedź tylko w ciągu 24 h', () {
      final z = zapowiedzi(_wWierzbnie, autor: 'demo-marek', teraz: _o('10:00'), planer: _planer);
      expect(z, hasLength(1));
    });
  });

  group('Dyżurny', () {
    test('Do wydania w Wierzbnie: paczka z głównym i rezerwowym', () {
      final lista = doWydania(_wWierzbnie, 'P02', teraz: _o('12:00'), planer: _planer);
      expect(lista.single.kodPaczki, _kod);
      expect(lista.single.glowny!.rutyna.id, 'demo-rutyna-anna');
      expect(doWydania(_wWierzbnie, 'P10', teraz: _o('12:00'), planer: _planer), isEmpty);
    });

    test('kursy odjeżdżające z Wierzbna około południa: Anna i Bartek', () {
      final kursy = kursyZPunktu(_wWierzbnie, 'P02', teraz: _o('12:00'));
      expect(kursy.map((k) => k.idKursu), ['demo-rutyna-anna', 'demo-rutyna-bartek']);
      expect(kursyZPunktu(_wWierzbnie, 'P02', teraz: _o('13:10')), isEmpty);
    });

    test('W punkcie: paczka w P02; w punkcie docelowym oznaczona do odbioru', () {
      expect(paczkiWPunkcie(_wWierzbnie, 'P02').single.doOdbioru, isFalse);
      final wP04 = _z('demo-dyzurny-P04', '16:40', const TrescPrzekazane(punktId: 'P04', kodPaczki: _kod));
      final p04 = paczkiWPunkcie([..._wWierzbnie, wP04], 'P04');
      expect(p04.single.doOdbioru, isTrue);
      expect(paczkiWPunkcie([..._wWierzbnie, wP04], 'P02'), isEmpty);
    });
  });

  group('Rutyny', () {
    test('dyżur z „Nikogo nie ma” kończy się w tej chwili', () {
      final pusty = _z('ktos', '11:00', const TrescPunktPusty(punktId: 'P03'), zgloszenie: null);
      final p03 = dyzuryOtwarte([...zdarzeniaDemo(_dzien), pusty]).firstWhere((d) => d.punktId == 'P03');
      expect(p03.koniec, _o('11:00'));
    });

    test('odnowienie: rozkład ma jedną rutynę o tym samym podpisie', () {
      final stara = zdarzeniaDemo(_dzien).firstWhere((z) => z.id == 'demo-rutyna-anna');
      final nowa = _z('demo-anna', '10:03', stara.tresc, zgloszenie: null);
      final rozklad = rozkladJazdy([...zdarzeniaDemo(_dzien), nowa]);
      expect(rozklad.where((r) => r.autor == 'demo-anna'), hasLength(1));
    });

    test('rutyny do odnowienia: tylko moje i starsze niż 2 dni', () {
      final teraz = _dzien.add(const Duration(days: 2, hours: 1));
      final doOdnowienia = rutynyDoOdnowienia(zdarzeniaDemo(_dzien), autor: 'demo-anna', teraz: teraz);
      expect(doOdnowienia.single.$2.idZdarzenia, 'demo-rutyna-anna');
      expect(rutynyDoOdnowienia(zdarzeniaDemo(_dzien), autor: 'demo-anna', teraz: _o('12:00')), isEmpty);
    });
  });

  group('Punkty', () {
    test('mój punkt: trwający dyżur, potem najbliższy dzisiejszy', () {
      final demo = zdarzeniaDemo(_dzien);
      expect(mojPunkt(demo, autor: 'demo-dyzurny-P02', teraz: _o('12:00')), 'P02');
      expect(mojPunkt(demo, autor: 'demo-dyzurny-P04', teraz: _o('09:00')), 'P04', reason: 'dyżur od 10:00');
      expect(mojPunkt(demo, autor: 'demo-dyzurny-P04', teraz: _o('19:30')), isNull);
      expect(mojPunkt(demo, autor: 'demo-anna', teraz: _o('12:00')), isNull);
    });

    test('otwarte punkty: bez P09, P04 dopiero od 10:00', () {
      final o = otwartePunkty(zdarzeniaDemo(_dzien), _o('09:30'));
      expect(o.keys, isNot(contains('P09')));
      expect(o.keys, isNot(contains('P04')));
      expect(o['P10'], _o('20:00'));
    });
  });

  test('scenariusz demo, kroki 3–6: Anna nie przychodzi, jedzie Bartek, potem Marek', () {
    final z = [..._wWierzbnie];
    List<PowiadomienieKuriera> dla(String autor, String hhmm) =>
        powiadomieniaKuriera(z, autor: autor, teraz: _o(hhmm), planer: _planer);

    // 3. Anna główna klika „Biorę”, Bartek zapasowy, Marek ma zapowiedź.
    expect(dla('demo-anna', '10:00').single.rola, RolaKuriera.glowny);
    z.add(_z('demo-anna', '10:01',
        TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: _o('12:15'), idRutyny: 'demo-rutyna-anna')));
    expect(dla('demo-anna', '10:02').single.potwierdzone, isTrue);
    expect(dla('demo-bartek', '10:02').single.rola, RolaKuriera.rezerwowy);
    expect(dla('demo-marek', '10:02').single.rola, RolaKuriera.zapowiedz);

    // 4. Anna nie przychodzi. O 12:30 dyżurny P02 wydaje paczkę Bartkowi.
    final kursy = kursyZPunktu(z, 'P02', teraz: _o('12:30'));
    expect(kursy.map((k) => k.idKursu), containsAll(['demo-rutyna-anna', 'demo-rutyna-bartek']));
    z.add(_z('demo-dyzurny-P02', '12:30',
        const TrescOdebrane(punktId: 'P02', kodPaczki: _kod, idKursu: 'demo-rutyna-bartek')));
    expect(doWydania(z, 'P02', teraz: _o('12:31'), planer: _planer), isEmpty, reason: 'punkt wydaje raz');
    expect(najblizszeZadanie(z, autor: 'demo-anna', teraz: _o('12:31'))!.$1, 'Nie jedź: paczkę wziął inny kurier');
    expect(dla('demo-anna', '12:31'), isEmpty);
    expect(dla('demo-marek', '12:31').single.rola, RolaKuriera.zapowiedz);

    // 5. Bartek dojeżdża na Plac Zbawiciela; Marek jest teraz główny.
    z.add(_z('demo-dyzurny-P03', '12:55', const TrescPrzekazane(punktId: 'P03', kodPaczki: _kod)));
    final marek = dla('demo-marek', '13:00').single;
    expect((marek.rola, marek.odcinek.odjazd), (RolaKuriera.glowny, _o('16:00')));
    z.add(_z('demo-dyzurny-P03', '16:00',
        const TrescOdebrane(punktId: 'P03', kodPaczki: _kod, idKursu: 'demo-rutyna-marek')));
    z.add(_z('demo-dyzurny-P04', '16:40', const TrescPrzekazane(punktId: 'P04', kodPaczki: _kod)));

    // 6. Paczka czeka w P04 na odbiór na hasło; nikt już nie dostaje powiadomień.
    expect(paczkiWPunkcie(z, 'P04').single.doOdbioru, isTrue);
    expect(glownyIRezerwowy(z, 'zg-1', teraz: _o('16:45'), planer: _planer), isNull);
    for (final kto in ['demo-anna', 'demo-bartek', 'demo-marek', 'demo-zosia']) {
      expect(dla(kto, '16:45'), isEmpty, reason: kto);
    }
    z.add(_z('demo-dyzurny-P04', '17:10', const TrescDostarczone(punktId: 'P04')));
    expect(paczkiWPunkcie(z, 'P04'), isEmpty);
  });
}
