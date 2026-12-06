// Przypadki brzegowe logiki osoby A: wybór apteki, automat, dyżurny, oś czasu.
// Każdy test opisuje sytuację, która w demo albo w terenie może się zdarzyć,
// a której nie sprawdzały testy „szczęśliwej ścieżki”.

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/dawka.dart';
import 'package:pomoc_sasiedzka/dane/haslo_odbioru.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/automat_apteki.dart';
import 'package:pomoc_sasiedzka/logika/os_czasu.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/punkt.dart';
import 'package:pomoc_sasiedzka/logika/wybor_apteki.dart';

DateTime _o(int h, [int m = 0]) => DateTime(2026, 12, 6, h, m);
final _punkty = {for (final p in punktyDemo) p.id: p};
final _demo = zdarzeniaDemo(DateTime(2026, 12, 6));
final _dyzury = [for (final z in _demo) if (z.typ == TypZdarzenia.dyzur) Dyzur.zZdarzenia(z)];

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
    return PlanTrasy([OdcinekPlanu(rutyna: r, odjazd: od, przyjazd: od.add(const Duration(hours: 2)))]);
  }
}

Zdarzenie _zlecenie({
  String cel = 'P04',
  int ilosc = 1,
  String dawka = '75 µg',
  DateTime? kiedy,
  Duration? waznosc,
  String? haslo = '0427',
}) =>
    Zdarzenie.nowe(
      autor: 'zglaszajacy',
      teraz: kiedy ?? _o(10),
      waznosc: waznosc,
      tresc: TrescZlecenie(
        kategoria: Kategoria.leki,
        nazwa: 'lewotyroksyna $dawka',
        dom: _punkty[cel]!.polozenie,
        punktDocelowy: cel,
        idLeku: 'lewotyroksyna',
        dawka: dawka,
        ilosc: ilosc,
        skrotHasla: haslo == null ? null : skrotHaslaOdbioru(haslo),
      ),
    );

Zdarzenie _po(Zdarzenie zlecenie, String autor, Tresc t, DateTime kiedy) =>
    Zdarzenie.nowe(autor: autor, tresc: t, idZgloszenia: zlecenie.id, teraz: kiedy);

bool _zglosic(Zdarzenie zlecenie, String aptekaId, {List<Zdarzenie> inne = const [], DateTime? teraz, List<PozycjaInwentarza>? inwentarz}) =>
    czyZglosicGotowosc(
      zlecenie: zlecenie,
      aptekaId: aptekaId,
      inwentarz: inwentarz ?? inwentarzDemo[aptekaId]!,
      zdarzenia: [..._demo, zlecenie, ...inne],
      punkty: _punkty,
      rutyny: const [],
      dyzury: _dyzury,
      planer: const _Planer(true),
      teraz: teraz ?? _o(10),
    );

PunktPrzekazania _apteka(String id, LatLng gdzie) =>
    PunktPrzekazania(id: id, name: 'Apteka $id', category: 'apteka', address: '', polozenie: gdzie);

void main() {
  group('Dawka: ten sam zapis w zgłoszeniu i w inwentarzu', () {
    test('„75”, „75,0” i „75.00” to ta sama dawka', () {
      expect(dawkaTekst('75', 'µg'), '75 µg');
      expect(dawkaTekst('75,0', 'µg'), '75 µg');
      expect(dawkaTekst('75.00', 'µg'), '75 µg');
    });

    test('ułamki bez zbędnych zer, zero i liczby ujemne odrzucone', () {
      expect(dawkaTekst('0,50', 'mg'), '0.5 mg');
      expect(dawkaTekst('.5', 'mg'), '0.5 mg');
      expect(dawkaTekst('0', 'mg'), isNull);
      expect(dawkaTekst('-5', 'mg'), isNull);
    });

    test('apteka wpisała „75,0 µg”, zgłoszenie „75 µg”: apteka się zgłasza', () {
      final inwentarz = [PozycjaInwentarza(idLeku: 'lewotyroksyna', dawka: dawkaTekst('75,0', 'µg')!, ilosc: 1)];
      expect(_zglosic(_zlecenie(), 'P10', inwentarz: inwentarz), isTrue);
    });
  });

  group('Wybór apteki: granice', () {
    test('dokładnie tyle opakowań, ile trzeba: tak; o jedno za mało: nie', () {
      expect(_zglosic(_zlecenie(ilosc: 2), 'P10'), isTrue);
      expect(_zglosic(_zlecenie(ilosc: 3), 'P10'), isFalse);
    });

    test('dyżur: od pierwszej minuty tak, w minucie końca już nie', () {
      expect(_zglosic(_zlecenie(), 'P10', teraz: _o(8)), isTrue);
      expect(_zglosic(_zlecenie(), 'P10', teraz: _o(7, 59)), isFalse);
      expect(_zglosic(_zlecenie(), 'P10', teraz: _o(20)), isFalse);
    });

    test('przeterminowane zgłoszenie: apteka się nie zgłasza', () {
      final z = _zlecenie(kiedy: _o(8), waznosc: const Duration(hours: 1));
      expect(_zglosic(z, 'P10', teraz: _o(9)), isFalse);
      expect(_zglosic(z, 'P10', teraz: _o(8, 59)), isTrue);
    });

    test('zgłoszenie bez dawki (np. z trybu samodzielnego pomostu): apteka się nie zgłasza', () {
      final bezDawki = Zdarzenie.nowe(
        autor: 'pomost',
        teraz: _o(10),
        tresc: TrescZlecenie(kategoria: Kategoria.leki, nazwa: 'lewotyroksyna', dom: _punkty['P04']!.polozenie, punktDocelowy: 'P04', idLeku: 'lewotyroksyna'),
      );
      expect(_zglosic(bezDawki, 'P10'), isFalse);
    });

    test('apteka jest punktem docelowym: zgłasza się bez planera i od razu „Spakuj”', () {
      final z = _zlecenie(cel: 'P10');
      final bezTrasy = czyZglosicGotowosc(
        zlecenie: z,
        aptekaId: 'P10',
        inwentarz: inwentarzDemo['P10']!,
        zdarzenia: [..._demo, z],
        punkty: _punkty,
        rutyny: const [],
        dyzury: _dyzury,
        planer: const _Planer(false),
        teraz: _o(10),
      );
      expect(bezTrasy, isTrue);
      final g = _po(z, 'grochow', const TrescOferta(ilosc: 1, punktId: 'P10'), _o(10));
      expect(stanGotowosci(gotowosc: g, zdarzenia: [z, g], punkty: _punkty, teraz: _o(10)), isA<Spakuj>());
    });

    test('trzy apteki: termin przesuwa się łańcuchowo (+15 min za każdą bliższą)', () {
      final cel = _punkty['P04']!.polozenie;
      final punkty = {
        ..._punkty,
        'A1': _apteka('A1', const LatLng(52.2700, 20.9850)), // ok. 0,1 km
        'A2': _apteka('A2', const LatLng(52.2710, 20.9850)), // ok. 0,2 km
        'A3': _apteka('A3', const LatLng(52.2720, 20.9850)), // ok. 0,3 km
      };
      expect(odlegloscKm(punkty['A1']!.polozenie, cel), lessThan(odlegloscKm(punkty['A2']!.polozenie, cel)));
      final z = _zlecenie();
      final g = [for (final id in ['A3', 'A1', 'A2']) _po(z, id, TrescOferta(ilosc: 1, punktId: id), _o(10))];
      final t = terminyAptek(zdarzenia: [z, ...g], idZgloszenia: z.id, punkty: punkty);
      expect(t['A2'], t['A1']!.add(odstepPoBlizszej));
      expect(t['A3'], t['A2']!.add(odstepPoBlizszej));
    });

    test('dwie apteki w tej samej odległości: pierwsza ta z mniejszym ID, niezależnie od kolejności zdarzeń', () {
      final punkty = {
        ..._punkty,
        'X2': _apteka('X2', const LatLng(52.30, 21.00)),
        'X1': _apteka('X1', const LatLng(52.30, 21.00)),
      };
      final z = _zlecenie();
      final g2 = _po(z, 'X2', const TrescOferta(ilosc: 1, punktId: 'X2'), _o(10));
      final g1 = _po(z, 'X1', const TrescOferta(ilosc: 1, punktId: 'X1'), _o(10));
      for (final kolejnosc in [[z, g1, g2], [z, g2, g1]]) {
        final t = terminyAptek(zdarzenia: kolejnosc, idZgloszenia: z.id, punkty: punkty);
        expect(t['X2'], t['X1']!.add(odstepPoBlizszej));
      }
    });

    test('GOTOWOŚĆ apteki spoza listy punktów nie blokuje innych', () {
      final z = _zlecenie();
      final obca = _po(z, 'obcy', const TrescOferta(ilosc: 1, punktId: 'P99'), _o(9));
      final p10 = _po(z, 'grochow', const TrescOferta(ilosc: 1, punktId: 'P10'), _o(10));
      final t = terminyAptek(zdarzenia: [z, obca, p10], idZgloszenia: z.id, punkty: _punkty);
      expect(t.keys, ['P10']);
    });

    test('obie apteki nadały (nie wiedziały o sobie): u drugiej „Nadane”, a nie „Nie wysyłaj”', () {
      final z = _zlecenie();
      final p10 = _po(z, 'grochow', const TrescOferta(ilosc: 1, punktId: 'P10'), _o(10));
      final p01 = _po(z, 'kabaty', const TrescOferta(ilosc: 1, punktId: 'P01'), _o(10));
      final nadP10 = _po(z, 'farm-p10', const TrescPrzekazane(punktId: 'P10', kodPaczki: 'P10-AAA'), _o(10, 45));
      final nadP01 = _po(z, 'farm-p01', const TrescPrzekazane(punktId: 'P01', kodPaczki: 'P01-BBB'), _o(11, 5));
      final zdarzenia = [z, p10, p01, nadP10, nadP01];
      expect(stanGotowosci(gotowosc: p01, zdarzenia: zdarzenia, punkty: _punkty, teraz: _o(11, 10)), isA<Nadane>());
      // Automat nie wycofuje GOTOWOŚCI apteki, która już nadała.
      final kroki = krokApteki(
        zdarzenia: [..._demo, ...zdarzenia],
        ja: 'kabaty',
        inwentarz: {'P01': inwentarzDemo['P01']!},
        punkty: _punkty,
        planer: const _Planer(true),
        teraz: _o(11, 10),
      );
      expect(kroki, isEmpty);
    });

    test('dwa PRZEKAZANE w tej samej sekundzie: wszyscy uznają tę samą aptekę za nadającą', () {
      final z = _zlecenie();
      final a = _po(z, 'farm-p10', const TrescPrzekazane(punktId: 'P10', kodPaczki: 'P10-AAA'), _o(10, 45));
      final b = _po(z, 'farm-p01', const TrescPrzekazane(punktId: 'P01', kodPaczki: 'P01-BBB'), _o(10, 45));
      expect(gdzieNadano([z, a, b], z.id), gdzieNadano([z, b, a], z.id));
    });

    test('„Nie mam” od innego autora niż GOTOWOŚĆ nie wycofuje jej', () {
      final z = _zlecenie();
      final g = _po(z, 'laptop-apteki', const TrescOferta(ilosc: 1, punktId: 'P10'), _o(10));
      final cudze = _po(z, 'ktos-inny', TrescRezygnacja(idZdarzenia: g.id), _o(10, 5));
      expect(aktywneGotowosci([z, g, cudze], z.id), [g]);
      expect(cofniecie([z, g, cudze], g), isNull);
    });

    test('anulowanie przed terminem: wycofanie bez odkładania; po terminie: „odłóż na półkę”', () {
      final z = _zlecenie();
      final g = _po(z, 'grochow', const TrescOferta(ilosc: 1, punktId: 'P10'), _o(10));
      final anul = _po(z, 'zglaszajacy', const TrescAnulowane(), _o(10, 20));
      final przed = stanGotowosci(gotowosc: g, zdarzenia: [z, g, anul], punkty: _punkty, teraz: _o(10, 21)) as Wycofaj;
      expect(przed.odlozNaPolke, isFalse);
      final po = stanGotowosci(gotowosc: g, zdarzenia: [z, g, anul], punkty: _punkty, teraz: _o(11)) as Wycofaj;
      expect(po.odlozNaPolke, isTrue);
    });
  });

  group('Automat apteki: granice', () {
    List<NoweZdarzenieApteki> krok(List<Zdarzenie> zdarzenia, DateTime teraz) => krokApteki(
          zdarzenia: [..._demo, ...zdarzenia],
          ja: 'laptop',
          inwentarz: {'P10': inwentarzDemo['P10']!},
          punkty: _punkty,
          planer: const _Planer(true),
          teraz: teraz,
        );

    test('zgłoszenie w nocy: GOTOWOŚĆ dopiero, gdy zacznie się dyżur apteki', () {
      final z = _zlecenie(kiedy: _o(6));
      expect(krok([z], _o(7)), isEmpty);
      expect(krok([z], _o(8)), hasLength(1));
    });

    test('zgłoszenie od razu zamknięte (anulowane): automat nic nie wysyła', () {
      final z = _zlecenie();
      expect(krok([z, _po(z, 'zglaszajacy', const TrescAnulowane(), _o(10))], _o(10, 1)), isEmpty);
    });
  });

  group('Dyżurny: granice', () {
    const kod = 'P10-K7B';

    test('ten sam kod w starym (zamkniętym) i nowym zgłoszeniu: liczy się otwarte', () {
      final stare = _zlecenie(kiedy: _o(8));
      final nowe = _zlecenie(kiedy: _o(9));
      final zdarzenia = [
        ..._demo,
        stare,
        _po(stare, 'f', const TrescPrzekazane(punktId: 'P10', kodPaczki: kod), _o(8, 10)),
        _po(stare, 'd', const TrescDostarczone(punktId: 'P10'), _o(8, 30)),
        nowe,
        _po(nowe, 'f', const TrescPrzekazane(punktId: 'P10', kodPaczki: kod), _o(9, 10)),
        _po(nowe, 'd', const TrescOdebrane(punktId: 'P10', kodPaczki: kod), _o(9, 30)),
      ];
      expect(zgloszeniePaczki(zdarzenia, kod), nowe.id);
      expect((przyjmij(zdarzenia, punktId: 'P02', kod: kod) as PrzyjmijPaczke).idZgloszenia, nowe.id);
    });

    test('paczka trafia do innego punktu, niż wynikało z danych (wydanie nie zapisane): przyjęcie działa', () {
      final z = _zlecenie();
      final zdarzenia = [..._demo, z, _po(z, 'f', const TrescPrzekazane(punktId: 'P10', kodPaczki: kod), _o(10))];
      expect(przyjmij(zdarzenia, punktId: 'P02', kod: kod), isA<PrzyjmijPaczke>());
    });

    test('hasło ze spacjami wokół przechodzi; hasło 3-cyfrowe nie', () {
      final z = _zlecenie(cel: 'P04');
      final zdarzenia = [..._demo, z, _po(z, 'd', const TrescPrzekazane(punktId: 'P04', kodPaczki: kod), _o(12))];
      expect(odbior(zdarzenia, punktId: 'P04', kod: kod, haslo: ' 0427 '), isA<WydajOdbiorcy>());
      expect(odbior(zdarzenia, punktId: 'P04', kod: kod, haslo: '427'), isA<ZleHaslo>());
    });

    test('zgłoszenie anulowane, gdy paczka już czeka: nie ma jej do odbioru', () {
      final z = _zlecenie(cel: 'P04');
      final zdarzenia = [
        ..._demo,
        z,
        _po(z, 'd', const TrescPrzekazane(punktId: 'P04', kodPaczki: kod), _o(12)),
        _po(z, 'zglaszajacy', const TrescAnulowane(), _o(12, 5)),
      ];
      expect(doOdbioru(zdarzenia, 'P04'), isEmpty);
      expect(odbior(zdarzenia, punktId: 'P04', kod: kod, haslo: '0427'), isA<BrakPaczkiDoOdbioru>());
    });
  });

  group('Oś czasu: granice', () {
    OsCzasu os(List<Zdarzenie> zdarzenia, String id, DateTime teraz) =>
        osCzasu(zdarzenia: [..._demo, ...zdarzenia], idZgloszenia: id, punkty: _punkty, planer: const _Planer(true), teraz: teraz);

    test('apteka jest punktem docelowym: po nadaniu od razu „Gotowe do odbioru”', () {
      final z = _zlecenie(cel: 'P10');
      final o = os([z, _po(z, 'f', const TrescPrzekazane(punktId: 'P10', kodPaczki: 'P10-AAA'), _o(10, 5))], z.id, _o(10, 6));
      expect(o.etapy.map((e) => e.opis), contains('Gotowe do odbioru w Apteka – Grochów'));
      expect(o.komunikat, isNull);
    });

    test('dokładnie 1 h bez apteki: komunikat już jest; minutę wcześniej jeszcze nie', () {
      final z = _zlecenie();
      expect(os([z], z.id, _o(10, 59)).komunikat, isNull);
      expect(os([z], z.id, _o(11)).komunikat, isNotNull);
    });

    test('jedyna apteka kliknęła „Nie mam”: po godzinie komunikat „brak apteki”', () {
      final z = _zlecenie();
      final g = _po(z, 'grochow', const TrescOferta(ilosc: 1, punktId: 'P10'), _o(10, 1));
      final o = os([z, g, _po(z, 'grochow', TrescRezygnacja(idZdarzenia: g.id), _o(10, 50))], z.id, _o(11, 1));
      expect(o.etapy.map((e) => e.opis), contains('Apteka potwierdziła'));
      expect(o.komunikat, contains('Żadna apteka'));
    });

    test('wydanie i przyjęcie w tej samej sekundzie: zawsze „W drodze” przed „W punkcie”', () {
      final z = _zlecenie();
      final nad = _po(z, 'f', const TrescPrzekazane(punktId: 'P10', kodPaczki: 'P10-AAA'), _o(10));
      final wyd = _po(z, 'd', const TrescOdebrane(punktId: 'P10', kodPaczki: 'P10-AAA', idKursu: 'demo-rutyna-zosia'), _o(11));
      final prz = _po(z, 'd', const TrescPrzekazane(punktId: 'P02', kodPaczki: 'P10-AAA'), _o(11));
      for (final kolejnosc in [[z, nad, wyd, prz], [z, nad, prz, wyd]]) {
        final opisy = os(kolejnosc, z.id, _o(11, 1)).etapy.map((e) => e.opis).toList();
        expect(opisy.indexWhere((o) => o.startsWith('W drodze')), lessThan(opisy.indexWhere((o) => o.startsWith('W punkcie'))));
      }
    });

    test('paczka u kuriera ze starego zdarzenia bez ID kursu: bez szacunku, bez błędu', () {
      final z = _zlecenie();
      final o = os([
        z,
        _po(z, 'f', const TrescPrzekazane(punktId: 'P10', kodPaczki: 'P10-AAA'), _o(10)),
        _po(z, 'd', const TrescOdebrane(punktId: 'P10', kodPaczki: 'P10-AAA'), _o(10, 30)),
      ], z.id, _o(10, 31));
      expect(o.etapy.last.opis, 'W drodze z Apteka – Grochów');
      expect(o.szacowanyOdbior, isNull);
    });

    test('nieznane zgłoszenie: pusta oś', () {
      expect(os([], 'nie-ma-takiego', _o(10)).etapy, isEmpty);
    });
  });
}
