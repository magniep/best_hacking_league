// Przypadki brzegowe logiki osoby B: planer CSA, rutyny, sztafeta (kurierzy,
// dyżury, zapowiedzi). Mały sztuczny świat: punkty A, B, C, D, sobota 2026-12-05
// i niedziela 2026-12-06. Każdy test opisuje sytuację, której nie sprawdzały
// testy „szczęśliwej ścieżki”.

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/rutyny.dart';
import 'package:pomoc_sasiedzka/logika/sztafeta.dart';

/// Niedziela 2026-12-06, godzina h:m.
DateTime _o(int h, [int m = 0]) => DateTime(2026, 12, 6, h, m);
const _planer = PlanerCsa();
const _zgloszenie = 'zg-1';
const _kod = 'A-K7B';

var _licznik = 0;
Zdarzenie _z(String autor, DateTime kiedy, Tresc t, {String? idZgloszenia, String? id}) => Zdarzenie(
      id: id ?? 'e-${(_licznik++).toString().padLeft(4, '0')}',
      autor: autor,
      idZgloszenia: idZgloszenia,
      utworzono: kiedy,
      wazneDo: kiedy.add(const Duration(days: 7)),
      tresc: t,
    );

int _min(int h, [int m = 0]) => h * 60 + m;

/// Rutyna `autor` z → do, codziennie, odjazd/przyjazd w minutach od północy.
Zdarzenie _rutyna(String autor, String z, String doP, int odjazd, int przyjazd, {String? id, DateTime? kiedy}) =>
    _z(
      autor,
      kiedy ?? _o(6),
      TrescRutyna(nazwa: autor, zPunktu: z, doPunktu: doP, dni: const [1, 2, 3, 4, 5, 6, 7], odjazd: odjazd, przyjazd: przyjazd),
      id: id,
    );

/// Dyżur całodobowy w punkcie przez trzy doby wokół niedzieli.
Zdarzenie _dyzur(String punkt, {String autor = 'dyzurny', DateTime? od, DateTime? doKiedy}) => _z(
      '$autor-$punkt',
      _o(0),
      TrescDyzur(punktId: punkt, poczatek: od ?? DateTime(2026, 12, 5), koniec: doKiedy ?? DateTime(2026, 12, 8)),
    );

List<Dyzur> _dyzury(List<Zdarzenie> z) => dyzuryOtwarte(z);
List<Rutyna> _rutyny(List<Zdarzenie> z) => rozkladJazdy(z);

PlanTrasy? _plan(List<Zdarzenie> z, String skad, String dokad, DateTime od, {WykluczKurs? wyklucz}) =>
    _planer.zaplanuj(zPunktu: skad, doPunktu: dokad, od: od, rutyny: _rutyny(z), dyzury: _dyzury(z), wyklucz: wyklucz);

final _zlecenie = Zdarzenie(
  id: _zgloszenie,
  idZgloszenia: _zgloszenie,
  autor: 'zglaszajacy',
  utworzono: _o(7),
  wazneDo: _o(7).add(const Duration(hours: 48)),
  tresc: const TrescZlecenie(kategoria: Kategoria.leki, nazwa: 'lek', dom: LatLng(52.2, 21.0), punktDocelowy: 'C'),
);

Zdarzenie _wPunkcie(String punkt, DateTime kiedy) =>
    _z('dyzurny-$punkt', kiedy, TrescPrzekazane(punktId: punkt, kodPaczki: _kod), idZgloszenia: _zgloszenie);

final _punktyABCD = [for (final p in ['A', 'B', 'C', 'D']) _dyzur(p)];

void main() {
  group('Planer CSA: granice', () {
    test('kurs przez północ (23:30 → 0:30) jedzie do następnego dnia', () {
      final z = [..._punktyABCD, _rutyna('nocny', 'A', 'C', _min(23, 30), _min(0, 30))];
      final p = _plan(z, 'A', 'C', _o(22))!;
      expect(p.najblizszy.odjazd, _o(23, 30));
      expect(p.szacowanyPrzyjazd, DateTime(2026, 12, 7, 0, 30));
    });

    test('przesiadka dokładnie w minucie przyjazdu: tak; minutę wcześniej: nie', () {
      final rowno = [
        ..._punktyABCD,
        _rutyna('k1', 'A', 'B', _min(9), _min(10)),
        _rutyna('k2', 'B', 'C', _min(10), _min(11)),
      ];
      expect(_plan(rowno, 'A', 'C', _o(8))!.szacowanyPrzyjazd, _o(11));
      final zaWczesnie = [
        ..._punktyABCD,
        _rutyna('k1', 'A', 'B', _min(9), _min(10)),
        _rutyna('k2', 'B', 'C', _min(9, 59), _min(11)),
      ];
      // Dziś k2 odjeżdża za wcześnie: trasa jutro.
      expect(_plan(zaWczesnie, 'A', 'C', _o(8))!.szacowanyPrzyjazd, DateTime(2026, 12, 7, 11));
    });

    test('dyżur w celu kończy się dokładnie w minucie przyjazdu: kurs niedopuszczalny', () {
      final z = [
        _dyzur('A'),
        _dyzur('C', od: _o(8), doKiedy: _o(10)),
        _rutyna('k', 'A', 'C', _min(9), _min(10)),
      ];
      expect(_plan(z, 'A', 'C', _o(8)), isNull);
    });

    test('ten sam przyjazd: mniej przesiadek wygrywa', () {
      final z = [
        ..._punktyABCD,
        _rutyna('k1', 'A', 'B', _min(9), _min(9, 30)),
        _rutyna('k2', 'B', 'C', _min(9, 30), _min(11)),
        _rutyna('prosto', 'A', 'C', _min(9, 15), _min(11)),
      ];
      final p = _plan(z, 'A', 'C', _o(8))!;
      expect(p.przesiadki, 0);
      expect(p.najblizszy.rutyna.autor, 'prosto');
    });

    test('dwie identyczne rutyny różnych osób: wynik nie zależy od kolejności zdarzeń', () {
      final a = _rutyna('ala', 'A', 'C', _min(9), _min(10), id: 'r-a');
      final b = _rutyna('bartek', 'A', 'C', _min(9), _min(10), id: 'r-b');
      final p1 = _plan([..._punktyABCD, a, b], 'A', 'C', _o(8))!;
      final p2 = _plan([..._punktyABCD, b, a], 'A', 'C', _o(8))!;
      expect(p1.najblizszy.idKursu, p2.najblizszy.idKursu);
    });

    test('rutyna tylko w poniedziałek: w niedzielę trasa na jutro', () {
      final z = [
        ..._punktyABCD,
        _z('pon', _o(6), const TrescRutyna(nazwa: 'pon', zPunktu: 'A', doPunktu: 'C', dni: [1], odjazd: 540, przyjazd: 600)),
      ];
      expect(_plan(z, 'A', 'C', _o(8))!.najblizszy.odjazd, DateTime(2026, 12, 7, 9));
    });

    test('ten sam punkt startu i celu: brak trasy, bez wyjątku', () {
      expect(_plan(_punktyABCD, 'A', 'A', _o(8)), isNull);
    });

    test('rutyna z punktu do tego samego punktu jest pomijana', () {
      final z = [..._punktyABCD, _rutyna('krag', 'A', 'A', _min(9), _min(10)), _rutyna('k', 'A', 'C', _min(12), _min(13))];
      expect(_plan(z, 'A', 'C', _o(8))!.odcinki.single.rutyna.autor, 'k');
    });

    test('trasa nie przechodzi przez cel w połowie (cel osiągnięty = koniec)', () {
      final z = [
        ..._punktyABCD,
        _rutyna('k1', 'A', 'C', _min(9), _min(10)),
        _rutyna('k2', 'C', 'D', _min(10), _min(10, 30)),
      ];
      expect(_plan(z, 'A', 'C', _o(8))!.odcinki, hasLength(1));
    });
  });

  group('Rutyny: granice', () {
    test('odnowienie dokładnie po 2 dniach: tak; minutę wcześniej: nie', () {
      final r = _rutyna('ala', 'A', 'C', _min(9), _min(10), kiedy: _o(6));
      expect(rutynyDoOdnowienia([r], autor: 'ala', teraz: _o(6).add(const Duration(days: 2))), hasLength(1));
      expect(
        rutynyDoOdnowienia([r], autor: 'ala', teraz: _o(6).add(const Duration(days: 2, minutes: -1))),
        isEmpty,
      );
    });

    test('rezygnacja z rutyny przez kogoś innego nie usuwa jej z rozkładu', () {
      final r = _rutyna('ala', 'A', 'C', _min(9), _min(10));
      final cudza = _z('bartek', _o(7), TrescRezygnacja(idZdarzenia: r.id));
      expect(_rutyny([r, cudza]), hasLength(1));
      final wlasna = _z('ala', _o(7), TrescRezygnacja(idZdarzenia: r.id));
      expect(_rutyny([r, wlasna]), isEmpty);
    });

    test('w trakcie odnowienia (stara i nowa widoczne naraz) kurs jest w rozkładzie raz', () {
      final stara = _rutyna('ala', 'A', 'C', _min(9), _min(10), kiedy: _o(6), id: 'r-stara');
      final nowa = _rutyna('ala', 'A', 'C', _min(9), _min(10), kiedy: _o(7), id: 'r-nowa');
      expect(_rutyny([nowa, stara]).single.id, 'r-stara');
    });
  });

  group('Dyżury: granice', () {
    test('„Nikogo nie ma” przed początkiem dyżuru albo innego dnia go nie skraca', () {
      final d = _dyzur('A', od: _o(8), doKiedy: _o(20));
      final przed = _z('kurier', _o(7, 30), const TrescPunktPusty(punktId: 'A'));
      final wczoraj = _z('kurier', DateTime(2026, 12, 5, 12), const TrescPunktPusty(punktId: 'A'));
      expect(dyzuryOtwarte([d, przed, wczoraj]).single.koniec, _o(20));
    });

    test('„Nikogo nie ma” w trakcie: dyżur kończy się w tej chwili, a punkt jest zamknięty', () {
      final d = _dyzur('A', od: _o(8), doKiedy: _o(20));
      final pusto = _z('kurier', _o(12), const TrescPunktPusty(punktId: 'A'));
      expect(dyzuryOtwarte([d, pusto]).single.koniec, _o(12));
      expect(otwartePunkty([d, pusto], _o(12, 1)), isEmpty);
    });

    test('dwa nakładające się dyżury: punkt otwarty do późniejszego końca', () {
      final z = [
        _dyzur('A', autor: 'ala', od: _o(8), doKiedy: _o(14)),
        _dyzur('A', autor: 'bartek', od: _o(12), doKiedy: _o(20)),
      ];
      expect(otwartePunkty(z, _o(13))['A'], _o(20));
    });

    test('nocny dyżur (od wczoraj 20:00 do 8:00): o 2:00 dyżurny ma swój punkt', () {
      final noc = _dyzur('A', autor: 'ala', od: DateTime(2026, 12, 5, 20), doKiedy: _o(8));
      expect(mojPunkt([noc], autor: 'ala-A', teraz: _o(2)), 'A');
    });

    test('dyżur na jutro nie jest „moim punktem” dziś', () {
      final jutro = _dyzur('A', autor: 'ala', od: DateTime(2026, 12, 7, 8), doKiedy: DateTime(2026, 12, 7, 20));
      expect(mojPunkt([jutro], autor: 'ala-A', teraz: _o(10)), isNull);
    });
  });

  group('Sztafeta: granice', () {
    test('„Nie dam rady” od kogoś, kto nie jest autorem rutyny, nie wyklucza kursu', () {
      final r = _rutyna('ala', 'A', 'C', _min(9), _min(10), id: 'r-ala');
      final cudze = _z('bartek', _o(8), TrescRezygnacja(idKursu: 'r-ala', dzien: _o(0)), idZgloszenia: _zgloszenie);
      final z = [..._punktyABCD, _zlecenie, r, _wPunkcie('A', _o(8)), cudze];
      expect(glownyIRezerwowy(z, _zgloszenie, teraz: _o(8, 30), planer: _planer)!.glowny!.idKursu, 'r-ala');
    });

    test('„Nie dam rady” obowiązuje też po odnowieniu rutyny (nowe ID, ten sam kurs)', () {
      final stara = _rutyna('ala', 'A', 'C', _min(9), _min(10), id: 'r-stara', kiedy: _o(6));
      final nie = _z('ala', _o(7), TrescRezygnacja(idKursu: 'r-stara', dzien: _o(0)), idZgloszenia: _zgloszenie);
      final odnowienie = _z('ala', _o(7, 30), const TrescRezygnacja(idZdarzenia: 'r-stara'));
      final nowa = _rutyna('ala', 'A', 'C', _min(9), _min(10), id: 'r-nowa', kiedy: _o(7, 30));
      final z = [..._punktyABCD, _zlecenie, stara, nie, odnowienie, nowa, _wPunkcie('A', _o(8))];
      final p = glownyIRezerwowy(z, _zgloszenie, teraz: _o(8, 30), planer: _planer)!;
      // Dziś Ala nie jedzie; jutro tak.
      expect(p.glowny!.odjazd, DateTime(2026, 12, 7, 9));
    });

    test('paczka w punkcie docelowym: nie ma przydziału (czeka na odbiór na hasło)', () {
      final z = [..._punktyABCD, _zlecenie, _rutyna('ala', 'C', 'A', _min(9), _min(10)), _wPunkcie('C', _o(8))];
      expect(glownyIRezerwowy(z, _zgloszenie, teraz: _o(8, 30), planer: _planer), isNull);
      expect(doWydania(z, 'C', teraz: _o(8, 30), planer: _planer), isEmpty);
    });

    test('DOSTARCZONE wygrywa nad późniejszym (np. spóźnionym) PRZEKAZANE', () {
      final z = [
        _zlecenie,
        _wPunkcie('C', _o(9)),
        _z('dyzurny-C', _o(9, 30), const TrescDostarczone(punktId: 'C'), idZgloszenia: _zgloszenie),
        _wPunkcie('B', _o(10)),
      ];
      expect(stanPaczki(z, _zgloszenie), isA<PaczkaDostarczona>());
    });

    test('cofnięte „Biorę”: powiadomienie znów niepotwierdzone', () {
      final r = _rutyna('ala', 'A', 'C', _min(9), _min(10), id: 'r-ala');
      final biore = _z('ala', _o(8, 10), TrescBiore(zPunktu: 'A', doPunktu: 'C', odbior: _o(9), idRutyny: 'r-ala'),
          idZgloszenia: _zgloszenie);
      final cofam = _z('ala', _o(8, 20), TrescRezygnacja(idZdarzenia: biore.id), idZgloszenia: _zgloszenie);
      final baza = [..._punktyABCD, _zlecenie, r, _wPunkcie('A', _o(8)), biore];
      bool potwierdzone(List<Zdarzenie> z) =>
          powiadomieniaKuriera(z, autor: 'ala', teraz: _o(8, 30), planer: _planer).single.potwierdzone;
      expect(potwierdzone(baza), isTrue);
      expect(potwierdzone([...baza, cofam]), isFalse);
    });

    test('kursy z punktu tuż przed północą: widać też kurs z 0:30', () {
      final z = [_rutyna('nocny', 'A', 'C', _min(0, 30), _min(1))];
      final kursy = kursyZPunktu(z, 'A', teraz: DateTime(2026, 12, 6, 23, 50));
      expect(kursy.map((k) => k.odjazd), [DateTime(2026, 12, 7, 0, 30)]);
    });

    test('zapowiedź po krótkim kursie wydanym z opóźnieniem: liczona od dziś, nie od jutra', () {
      // Bartek wiezie A → B 9:00–9:10; dyżurny wydał mu paczkę dopiero o 9:20
      // (w tolerancji spóźnienia). Dalej Celina B → C o 11:00.
      final z = [
        ..._punktyABCD,
        _zlecenie,
        _rutyna('bartek', 'A', 'B', _min(9), _min(9, 10), id: 'r-bartek'),
        _rutyna('celina', 'B', 'C', _min(11), _min(12), id: 'r-celina'),
        _wPunkcie('A', _o(8)),
        _z('dyzurny-A', _o(9, 20), const TrescOdebrane(punktId: 'A', kodPaczki: _kod, idKursu: 'r-bartek'),
            idZgloszenia: _zgloszenie),
      ];
      final dlaCeliny = zapowiedzi(z, autor: 'celina', teraz: _o(9, 21), planer: _planer);
      expect(dlaCeliny.map((p) => p.odcinek.odjazd), [_o(11)]);
    });

    test('zapowiedź nie trafia do kuriera, który na ten kurs kliknął „Nie dam rady”', () {
      final z = [
        ..._punktyABCD,
        _zlecenie,
        _rutyna('bartek', 'A', 'B', _min(9), _min(10), id: 'r-bartek'),
        _rutyna('celina', 'B', 'C', _min(11), _min(12), id: 'r-celina'),
        _rutyna('darek', 'B', 'C', _min(13), _min(14), id: 'r-darek'),
        _wPunkcie('A', _o(8)),
        _z('dyzurny-A', _o(9), const TrescOdebrane(punktId: 'A', kodPaczki: _kod, idKursu: 'r-bartek'),
            idZgloszenia: _zgloszenie),
        _z('celina', _o(9, 5), TrescRezygnacja(idKursu: 'r-celina', dzien: _o(0)), idZgloszenia: _zgloszenie),
      ];
      expect(zapowiedzi(z, autor: 'celina', teraz: _o(9, 10), planer: _planer), isEmpty);
      expect(zapowiedzi(z, autor: 'darek', teraz: _o(9, 10), planer: _planer).single.odcinek.odjazd, _o(13));
    });
  });
}
