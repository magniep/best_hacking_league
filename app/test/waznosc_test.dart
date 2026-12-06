// Terminy ważności (dane/waznosc.dart): co i kiedy znika z bazy, przy sprzątaniu
// magazynu i przy odbiorze od sąsiadów.

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/magazyn_zdarzen.dart';
import 'package:pomoc_sasiedzka/dane/waznosc.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/komunikacja/synchronizator.dart';
import 'package:pomoc_sasiedzka/logika/rutyny.dart';
import 'package:pomoc_sasiedzka/logika/sztafeta.dart';

final _start = DateTime(2026, 12, 6, 8);
DateTime _po(Duration d) => _start.add(d);
const _dzien = Duration(days: 1);

Zdarzenie _nowe(String autor, Tresc t, {DateTime? kiedy, String? idZgloszenia}) =>
    Zdarzenie.nowe(autor: autor, tresc: t, teraz: kiedy ?? _start, idZgloszenia: idZgloszenia);

Zdarzenie _rutyna({DateTime? kiedy}) => _nowe(
      'ala',
      const TrescRutyna(nazwa: 'Ala', zPunktu: 'P10', doPunktu: 'P02', dni: [1, 2, 3, 4, 5, 6, 7], odjazd: 570, przyjazd: 610),
      kiedy: kiedy,
    );

Zdarzenie _zlecenie() => _nowe(
      'zglaszajacy',
      const TrescZlecenie(kategoria: Kategoria.leki, nazwa: 'lek', dom: LatLng(52.2, 21.0), punktDocelowy: 'P04'),
    );

Zdarzenie _w(Zdarzenie zlecenie, String autor, Tresc t, Duration po) =>
    _nowe(autor, t, kiedy: _po(po), idZgloszenia: zlecenie.id);

const _gotowosc = TrescOferta(ilosc: 1, punktId: 'P10');
const _nadane = TrescPrzekazane(punktId: 'P10', kodPaczki: 'P10-K7B');

void main() {
  group('Pojedyncze zdarzenia', () {
    test('rutyna znika z rozkładu dokładnie po 7 dniach, nie wcześniej', () {
      final r = _rutyna();
      expect(doUsuniecia([r], _po(const Duration(days: 7, minutes: -1))), isEmpty);
      expect(doUsuniecia([r], _po(const Duration(days: 7))), {r.id});
    });

    test('REZYGNACJA żyje tyle co rutyna i dyżur, które wycofuje', () {
      expect(domyslnaWaznosc(TypZdarzenia.rezygnacja), domyslnaWaznosc(TypZdarzenia.rutyna));
      expect(domyslnaWaznosc(TypZdarzenia.rezygnacja), domyslnaWaznosc(TypZdarzenia.dyzur));
    });

    test('przeterminowana REZYGNACJA zostaje, dopóki jej rutyna jest w bazie', () {
      // Rutyna z dłuższą ważnością niż rezygnacja: bez reguły „usunięta” rutyna wróciłaby do rozkładu.
      final r = Zdarzenie.nowe(
        autor: 'ala',
        teraz: _start,
        waznosc: const Duration(days: 30),
        tresc: const TrescRutyna(nazwa: 'Ala', zPunktu: 'P10', doPunktu: 'P02', dni: [1], odjazd: 570, przyjazd: 610),
      );
      final rez = _nowe('ala', TrescRezygnacja(idZdarzenia: r.id), kiedy: _po(_dzien));
      final pozniej = _po(const Duration(days: 10));
      expect(doUsuniecia([r, rez], pozniej), isEmpty);
      final poSprzataniu = [r, rez].where((z) => !doUsuniecia([r, rez], pozniej).contains(z.id));
      expect(rozkladJazdy(poSprzataniu), isEmpty);
    });

    test('REZYGNACJA i jej rutyna znikają w tym samym sprzątaniu', () {
      final r = _rutyna();
      final rez = _nowe('ala', TrescRezygnacja(idZdarzenia: r.id), kiedy: _start);
      expect(doUsuniecia([r, rez], _po(const Duration(days: 7))), {r.id, rez.id});
    });

    test('przeterminowana REZYGNACJA bez celu w bazie znika', () {
      final rez = _nowe('ala', const TrescRezygnacja(idZdarzenia: 'nie-ma'), kiedy: _start);
      expect(doUsuniecia([rez], _po(const Duration(days: 7))), {rez.id});
    });
  });

  group('Zdarzenia zgłoszenia znikają razem', () {
    test('nic nie nadano: całe zgłoszenie (z GOTOWOŚCIĄ) znika po 48 h', () {
      final z = _zlecenie();
      final g = _w(z, 'apteka', _gotowosc, const Duration(minutes: 1));
      expect(doUsuniecia([z, g], _po(const Duration(hours: 47))), isEmpty);
      expect(doUsuniecia([z, g], _po(const Duration(hours: 48))), {z.id, g.id});
    });

    test('paczka w drodze: zostaje mimo terminów, aż do 14 dni od zgłoszenia', () {
      final z = _zlecenie();
      final g = _w(z, 'apteka', _gotowosc, const Duration(minutes: 1));
      final n = _w(z, 'farmaceuta', _nadane, const Duration(hours: 1));
      final wszystko = [z, g, n];
      // 4 dni: zlecenie (48 h) i PRZEKAZANE (72 h) po terminie, a paczka dalej leży w punkcie.
      final cztery = _po(const Duration(days: 4));
      expect(doUsuniecia(wszystko, cztery), isEmpty);
      expect(stanPaczki(wszystko, z.id), isA<PaczkaWPunkcie>());
      expect(doUsuniecia(wszystko, _po(maksCzasPaczki - const Duration(minutes: 1))), isEmpty);
      expect(doUsuniecia(wszystko, _po(maksCzasPaczki)), {z.id, g.id, n.id});
    });

    test('zamknięte: znika dopiero, gdy minie termin ostatniego zdarzenia', () {
      final z = _zlecenie();
      final n = _w(z, 'farmaceuta', _nadane, const Duration(hours: 1));
      final d = _w(z, 'dyzurny', const TrescDostarczone(punktId: 'P04'), const Duration(hours: 30));
      final wszystko = [z, n, d];
      expect(doUsuniecia(wszystko, d.wazneDo.subtract(const Duration(minutes: 1))), isEmpty);
      expect(doUsuniecia(wszystko, d.wazneDo), {z.id, n.id, d.id});
    });

    test('zdarzenia zgłoszenia, które do nas nie dotarło: znikają po swoich terminach', () {
      final z = _zlecenie();
      final g = _w(z, 'apteka', _gotowosc, Duration.zero);
      expect(doUsuniecia([g], g.wazneDo.subtract(const Duration(minutes: 1))), isEmpty);
      expect(doUsuniecia([g], g.wazneDo), {g.id});
    });
  });

  group('Magazyn', () {
    test('z zegarem nie przyjmuje przeterminowanych od sąsiada', () async {
      var teraz = _po(const Duration(days: 8));
      final m = MagazynWPamieci(teraz: () => teraz);
      final stara = _rutyna();
      final swieza = _rutyna(kiedy: _po(const Duration(days: 7)));
      expect(await m.dodajWiele([stara, swieza]), 1);
      expect(m.identyfikatory(), {swieza.id});
      expect(await m.dodaj(stara), isFalse);
      teraz = _po(const Duration(days: 20));
      expect(m.identyfikatory(), {swieza.id}, reason: 'odbiór nie sprząta starych, to robi usunPrzeterminowane');
    });

    test('przyjmuje „przeterminowane” PRZEKAZANE paczki, która jest jeszcze w drodze', () async {
      final z = _zlecenie();
      final n = _w(z, 'farmaceuta', _nadane, const Duration(hours: 1));
      final m = MagazynWPamieci(teraz: () => _po(const Duration(days: 5)));
      expect(await m.dodajWiele([z, n]), 2);
    });

    test('usunPrzeterminowane stosuje te same reguły', () async {
      final r = _rutyna();
      final z = _zlecenie();
      final n = _w(z, 'farmaceuta', _nadane, const Duration(hours: 1));
      final m = MagazynWPamieci();
      await m.dodajWiele([r, z, n]);
      expect(await m.usunPrzeterminowane(_po(const Duration(days: 8))), 1);
      expect(m.identyfikatory(), {z.id, n.id});
    });

    test('bez zegara przyjmuje wszystko (testy ze stałymi datami)', () async {
      final m = MagazynWPamieci();
      expect(await m.dodaj(_rutyna(kiedy: DateTime(2000))), isTrue);
    });

    test('dane demo przy starcie aplikacji nie wypadają', () async {
      final teraz = DateTime.now();
      final m = MagazynWPamieci(teraz: () => teraz);
      final demo = zdarzeniaDemo(teraz);
      expect(await m.dodajWiele(demo), demo.length);
    });

    test('po sprzątaniu u jednego sąsiada drugi nie wciska mu usuniętych z powrotem', () async {
      final teraz = _po(const Duration(days: 8));
      final a = MagazynWPamieci(teraz: () => teraz);
      final b = MagazynWPamieci();
      final stara = _rutyna();
      await a.dodajWiele([stara]);
      await b.dodajWiele([stara]);
      await a.usunPrzeterminowane(teraz);
      // Wymiana: b wysyła a to, czego a nie ma.
      final brakujace = (await b.wszystkie()).where((z) => !a.identyfikatory().contains(z.id));
      expect(await a.dodajWiele(brakujace), 0);
      expect(a.identyfikatory(), isEmpty);
    });
  });

  group('Synchronizator', () {
    test('sprząta magazyn także bez transportu (np. Windows)', () async {
      final teraz = _po(const Duration(days: 8));
      final m = MagazynWPamieci();
      await m.dodajWiele([_rutyna()]);
      final s = Synchronizator(magazyn: m, teraz: () => teraz)..start();
      await pumpEventQueue();
      expect(m.identyfikatory(), isEmpty);
      s.dispose();
    });

    test('bez zegara nic nie usuwa (dotychczasowe zachowanie)', () async {
      final m = MagazynWPamieci();
      await m.dodajWiele([_rutyna(kiedy: DateTime(2000))]);
      final s = Synchronizator(magazyn: m)..start();
      await pumpEventQueue();
      expect(m.identyfikatory(), hasLength(1));
      s.dispose();
    });
  });
}
