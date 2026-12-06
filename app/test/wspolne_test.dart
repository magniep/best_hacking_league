import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/magazyn_zdarzen.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';

// Czas lokalny, tak jak w aplikacji. Niedziela 6.12.2026 – dzień demo.
final _teraz = DateTime(2026, 12, 6, 10, 0);

/// Jedna treść każdego typu.
final List<Tresc> _tresciWszystkichTypow = [
  const TrescRutyna(nazwa: 'Anna', zPunktu: 'P02', doPunktu: 'P03', dni: [1, 7], odjazd: 735, przyjazd: 760),
  TrescDyzur(punktId: 'P02', poczatek: _teraz, koniec: _teraz.add(const Duration(hours: 8))),
  TrescZlecenie(
    kategoria: Kategoria.leki,
    nazwa: 'lewotyroksyna 75 µg',
    dom: LatLng(52.269, 20.985),
    pilne: true,
    punktDocelowy: 'P04',
    idLeku: 'lewotyroksyna',
    dawka: '75 µg',
    ilosc: 2,
    nieMogeWyjsc: true,
    wImieniu: true,
    skrotHasla: 'abc',
  ),
  const TrescOferta(ilosc: 2, punktId: 'P10'),
  TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: _teraz, idRutyny: 'demo-rutyna-anna'),
  const TrescOdebrane(punktId: 'P02', kodPaczki: 'K7-B2', idKursu: 'demo-rutyna-anna'),
  const TrescPrzekazane(punktId: 'P03', kodPaczki: 'K7-B2'),
  const TrescDostarczone(punktId: 'P04'),
  const TrescAnulowane(powod: 'już niepotrzebne'),
  const TrescRezygnacja(idZdarzenia: 'biore-1'),
  const TrescPunktPusty(punktId: 'P09'),
];

void main() {
  group('Zdarzenie', () {
    test('lista treści w teście obejmuje wszystkie typy', () {
      expect(_tresciWszystkichTypow.map((t) => t.typ).toSet(), TypZdarzenia.values.toSet());
    });

    for (final tresc in _tresciWszystkichTypow) {
      test('JSON tam i z powrotem: ${tresc.typ.name}', () {
        final z = Zdarzenie.nowe(autor: 'urzadzenie-a', tresc: tresc, idZgloszenia: 'zg-1', teraz: _teraz);
        // Przez tekst, tak jak przy przesyłaniu.
        final odczytane = Zdarzenie.fromJson(jsonDecode(jsonEncode(z.toJson())) as Map<String, dynamic>);

        expect(odczytane.id, z.id);
        expect(odczytane.typ, z.typ);
        expect(odczytane.autor, z.autor);
        expect(odczytane.idZgloszenia, z.idZgloszenia);
        expect(odczytane.utworzono, z.utworzono);
        expect(odczytane.wazneDo, z.wazneDo);
        expect(odczytane.priorytet, z.priorytet);
        expect(odczytane.tresc.toJson(), z.tresc.toJson());
      });
    }

    test('REZYGNACJA z kursu (bez BIORĘ): JSON tam i z powrotem', () {
      final t = TrescRezygnacja(idKursu: 'demo-rutyna-anna', dzien: DateTime(2026, 12, 7));
      final z = Zdarzenie.nowe(autor: 'a', tresc: t, idZgloszenia: 'zg-1', teraz: _teraz);
      final o = Zdarzenie.fromJson(jsonDecode(jsonEncode(z.toJson())) as Map<String, dynamic>).tresc as TrescRezygnacja;
      expect((o.idZdarzenia, o.idKursu, o.dzien), (null, 'demo-rutyna-anna', DateTime(2026, 12, 7)));
    });

    test('stare zdarzenia wczytują się po zmianie kontraktu', () {
      // OFERTA z dawnym polem doKiedy, REZYGNACJA bez nowych pól.
      final oferta = TrescOferta.fromJson({'ilosc': 1, 'punktId': 'P01', 'doKiedy': '2026-12-06T10:00:00.000Z'});
      expect(oferta.punktId, 'P01');
      expect(TrescRezygnacja.fromJson({'idZdarzenia': 'x'}).idZdarzenia, 'x');
    });

    test('rutyna ważna domyślnie 7 dni', () {
      expect(domyslnaWaznosc(TypZdarzenia.rutyna), const Duration(days: 7));
    });

    test('zlecenie jest swoim własnym zgłoszeniem', () {
      final z = Zdarzenie.nowe(
        autor: 'a',
        tresc: TrescZlecenie(kategoria: Kategoria.woda, nazwa: 'Woda 5 l', dom: LatLng(52.2, 21.0)),
        teraz: _teraz,
      );
      expect(z.idZgloszenia, z.id);
    });

    test('priorytety: zamknięcia i PRZEKAZANE > pilne > zwykłe', () {
      int p(Tresc t) => Zdarzenie.nowe(autor: 'a', tresc: t, teraz: _teraz).priorytet;
      final pilne = TrescZlecenie(kategoria: Kategoria.leki, nazwa: 'x', dom: LatLng(52.2, 21.0), pilne: true);
      final zwykle = TrescZlecenie(kategoria: Kategoria.leki, nazwa: 'x', dom: LatLng(52.2, 21.0));

      expect(p(const TrescDostarczone(punktId: 'P04')), Priorytet.zamkniecie);
      expect(p(const TrescAnulowane()), Priorytet.zamkniecie);
      // PRZEKAZANE też najpierw: dalsze apteki szybko widzą, że lek nadano.
      expect(p(const TrescPrzekazane(punktId: 'P10', kodPaczki: 'P10-K7B')), Priorytet.zamkniecie);
      expect(p(pilne), Priorytet.pilny);
      expect(p(zwykle), Priorytet.zwykly);
    });

    test('zlecenie ważne domyślnie 48 h', () {
      final z = Zdarzenie.nowe(
        autor: 'a',
        tresc: TrescZlecenie(kategoria: Kategoria.inne, nazwa: 'x', dom: LatLng(52.2, 21.0)),
        teraz: _teraz,
      );
      expect(z.przeterminowane(_teraz.add(const Duration(hours: 47))), isFalse);
      expect(z.przeterminowane(_teraz.add(const Duration(hours: 48))), isTrue);
    });
  });

  group('Magazyn i skrót', () {
    test('skrót nie zależy od kolejności', () {
      expect(skrotZbioru(['a', 'b', 'c']), skrotZbioru(['c', 'a', 'b']));
      expect(skrotZbioru(['a', 'b']), isNot(skrotZbioru(['a', 'b', 'c'])));
    });

    test('dwa magazyny z tymi samymi zdarzeniami w innej kolejności mają ten sam skrót', () async {
      final zdarzenia = zdarzeniaDemo(_teraz);
      final a = MagazynWPamieci();
      final b = MagazynWPamieci();
      await a.dodajWiele(zdarzenia);
      await b.dodajWiele(zdarzenia.reversed);
      expect(a.skrot(), b.skrot());
    });

    test('duplikat nic nie zmienia', () async {
      final m = MagazynWPamieci();
      final z = Zdarzenie.nowe(autor: 'a', tresc: const TrescPunktPusty(punktId: 'P09'), teraz: _teraz);
      var sygnaly = 0;
      final sub = m.zmiany.listen((_) => sygnaly++);

      expect(await m.dodaj(z), isTrue);
      expect(await m.dodaj(z), isFalse);
      expect(await m.dodajWiele([z, z]), 0);
      await Future<void>.delayed(Duration.zero);

      expect(m.identyfikatory(), {z.id});
      expect(sygnaly, 1);
      await sub.cancel();
    });

    test('usuwa przeterminowane', () async {
      final m = MagazynWPamieci();
      await m.dodaj(Zdarzenie.nowe(
        autor: 'a',
        tresc: const TrescPunktPusty(punktId: 'P09'),
        teraz: _teraz,
        waznosc: const Duration(hours: 1),
      ));
      expect(await m.usunPrzeterminowane(_teraz.add(const Duration(minutes: 30))), 0);
      expect(await m.usunPrzeterminowane(_teraz.add(const Duration(hours: 2))), 1);
      expect(m.identyfikatory(), isEmpty);
    });
  });

  group('Dane demo', () {
    test('ten sam dzień = te same ID na każdym urządzeniu', () {
      final a = zdarzeniaDemo(_teraz).map((z) => z.id).toSet();
      final b = zdarzeniaDemo(_teraz).map((z) => z.id).toSet();
      expect(a, b);
      expect(a.length, zdarzeniaDemo(_teraz).length, reason: 'ID nie mogą się powtarzać');
    });

    test('rutyny jeżdżą codziennie (demo jest w niedzielę)', () {
      final rutyny = zdarzeniaDemo(_teraz).where((z) => z.typ == TypZdarzenia.rutyna).map(Rutyna.zZdarzenia);
      for (final r in rutyny) {
        expect(r.dni, containsAll([1, 2, 3, 4, 5, 6, 7]), reason: r.nazwa);
      }
    });

    test('rutyny i dyżury dotyczą istniejących punktów', () {
      final ids = punktyDemo.map((p) => p.id).toSet();
      for (final z in zdarzeniaDemo(_teraz)) {
        switch (z.tresc) {
          case TrescRutyna(:final zPunktu, :final doPunktu):
            expect(ids, containsAll([zPunktu, doPunktu]), reason: z.id);
          case TrescDyzur(:final punktId):
            expect(ids, contains(punktId), reason: z.id);
          default:
            fail('Nieoczekiwany typ w danych demo: ${z.typ}');
        }
      }
    });

    test('punkty zgadzają się z map/data/przyklad.geojson', () {
      // `flutter test` uruchamia testy w folderze app/.
      final plik = File('../map/data/przyklad.geojson');
      final geo = jsonDecode(plik.readAsStringSync()) as Map<String, dynamic>;
      final zPliku = {
        for (final f in (geo['features'] as List).cast<Map<String, dynamic>>())
          (f['properties'] as Map<String, dynamic>)['id'] as String: f,
      };

      expect(zPliku.keys.toSet(), punktyDemo.map((p) => p.id).toSet());
      for (final p in punktyDemo) {
        final f = zPliku[p.id]!;
        final wsp = ((f['geometry'] as Map<String, dynamic>)['coordinates'] as List).cast<num>();
        final wl = f['properties'] as Map<String, dynamic>;
        // GeoJSON: [długość, szerokość].
        expect(p.polozenie.longitude, wsp[0], reason: p.id);
        expect(p.polozenie.latitude, wsp[1], reason: p.id);
        expect(p.name, wl['name'], reason: p.id);
      }
    });

    test('punkty bez dyżuru to te zamknięte w pliku mapy (P09)', () {
      final zDyzurem = zdarzeniaDemo(_teraz)
          .where((z) => z.typ == TypZdarzenia.dyzur)
          .map((z) => (z.tresc as TrescDyzur).punktId)
          .toSet();
      final bezDyzuru = punktyDemo.map((p) => p.id).toSet().difference(zDyzurem);
      expect(bezDyzuru, {'P09'});
    });
  });

  group('Atrapa planera', () {
    final rutyny = zdarzeniaDemo(_teraz).where((z) => z.typ == TypZdarzenia.rutyna).map(Rutyna.zZdarzenia).toList();
    const planer = PlanerBezPrzesiadek();

    test('wybiera najwcześniejszą bezpośrednią rutynę (Anna przed Bartkiem)', () {
      final rano = DateTime(2026, 12, 6, 9, 0);
      final plan = planer.zaplanuj(zPunktu: 'P02', doPunktu: 'P03', od: rano, rutyny: rutyny, dyzury: const []);
      expect(plan, isNotNull);
      expect(plan!.najblizszy.rutyna.id, 'demo-rutyna-anna');
      expect(plan.przesiadki, 0);
    });

    test('po odjeździe Anny wybiera Bartka', () {
      final poAnnie = DateTime(2026, 12, 6, 12, 20);
      final plan = planer.zaplanuj(zPunktu: 'P02', doPunktu: 'P03', od: poAnnie, rutyny: rutyny, dyzury: const []);
      expect(plan!.najblizszy.rutyna.id, 'demo-rutyna-bartek');
    });

    test('brak bezpośredniej rutyny = brak planu (przesiadki to zadanie CSA)', () {
      final plan = planer.zaplanuj(zPunktu: 'P01', doPunktu: 'P04', od: _teraz, rutyny: rutyny, dyzury: const []);
      expect(plan, isNull);
    });
  });

  group('Pomocnicze', () {
    test('godziny', () {
      expect(minutyZGodziny('12:15'), 735);
      expect(godzinaZMinut(735), '12:15');
      expect(godzinaZMinut(minutyZGodziny('07:05')), '07:05');
    });
  });
}
