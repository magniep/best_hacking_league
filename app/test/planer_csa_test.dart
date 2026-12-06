// Planer CSA (osoba B): trasy z przesiadkami po rutynach, tylko przez otwarte punkty.

import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';

final _dzien = DateTime(2026, 12, 6);
DateTime _o(String hhmm, [int dzienPlus = 0]) =>
    DateTime(_dzien.year, _dzien.month, _dzien.day + dzienPlus).add(Duration(minutes: minutyZGodziny(hhmm)));

final _zdarzenia = zdarzeniaDemo(_dzien);
final _rutyny = _zdarzenia.where((z) => z.typ == TypZdarzenia.rutyna).map(Rutyna.zZdarzenia).toList();
final _dyzury = _zdarzenia.where((z) => z.typ == TypZdarzenia.dyzur).map(Dyzur.zZdarzenia).toList();

Rutyna _r(String id, String z, String doP, String odjazd, String przyjazd, {String autor = 'a'}) => Rutyna(
      id: id,
      autor: autor,
      nazwa: id,
      zPunktu: z,
      doPunktu: doP,
      dni: const [1, 2, 3, 4, 5, 6, 7],
      odjazd: minutyZGodziny(odjazd),
      przyjazd: minutyZGodziny(przyjazd),
    );

Dyzur _d(String punkt, String od, String doG, [int dzienPlus = 0]) => Dyzur(
      id: 'd-$punkt-$dzienPlus',
      autor: 'dyzurny-$punkt',
      punktId: punkt,
      poczatek: _o(od, dzienPlus),
      koniec: _o(doG, dzienPlus),
    );

List<String> _ids(PlanTrasy? p) => [for (final o in p!.odcinki) o.rutyna.id];

void main() {
  const csa = PlanerCsa();

  group('Dane demo', () {
    test('Grochów → Żoliborz: Zosia, Anna, Marek (dwie przesiadki)', () {
      final p = csa.zaplanuj(zPunktu: 'P10', doPunktu: 'P04', od: _o('08:30'), rutyny: _rutyny, dyzury: _dyzury);
      expect(_ids(p), ['demo-rutyna-zosia', 'demo-rutyna-anna', 'demo-rutyna-marek']);
      expect(p!.przesiadki, 2);
      expect(p.szacowanyPrzyjazd, _o('16:40'));
      expect(p.najblizszy.zPunktu, 'P10');
    });

    test('Wierzbno → Żoliborz: Anna przed Bartkiem (ten sam przyjazd do celu, wcześniejszy odjazd)', () {
      final p = csa.zaplanuj(zPunktu: 'P02', doPunktu: 'P04', od: _o('10:00'), rutyny: _rutyny, dyzury: _dyzury);
      expect(_ids(p), ['demo-rutyna-anna', 'demo-rutyna-marek']);
    });

    test('po wykluczeniu Anny kursem głównym zostaje Bartek', () {
      final p = csa.zaplanuj(
        zPunktu: 'P02',
        doPunktu: 'P04',
        od: _o('10:00'),
        rutyny: _rutyny,
        dyzury: _dyzury,
        wyklucz: (r, d) => r.id == 'demo-rutyna-anna',
      );
      expect(_ids(p), ['demo-rutyna-bartek', 'demo-rutyna-marek']);
    });

    test('Kabaty → Żoliborz: Tomek, Anna, Marek', () {
      final p = csa.zaplanuj(zPunktu: 'P01', doPunktu: 'P04', od: _o('07:00'), rutyny: _rutyny, dyzury: _dyzury);
      expect(_ids(p), ['demo-rutyna-tomek', 'demo-rutyna-anna', 'demo-rutyna-marek']);
    });

    test('po odjeździe Zosi trasa z Grochowa idzie jutro (dyżury demo są na 7 dni)', () {
      final p = csa.zaplanuj(zPunktu: 'P10', doPunktu: 'P04', od: _o('09:30'), rutyny: _rutyny, dyzury: _dyzury);
      expect(p!.najblizszy.dzien, DateTime(2026, 12, 7));
      expect(_ids(p), ['demo-rutyna-zosia', 'demo-rutyna-anna', 'demo-rutyna-marek']);
    });

    test('do zamkniętego P09 nie ma trasy', () {
      final p = csa.zaplanuj(zPunktu: 'P10', doPunktu: 'P09', od: _o('08:00'), rutyny: _rutyny, dyzury: _dyzury);
      expect(p, isNull);
    });

    test('ten sam punkt: brak planu', () {
      expect(csa.zaplanuj(zPunktu: 'P02', doPunktu: 'P02', od: _o('08:00'), rutyny: _rutyny, dyzury: _dyzury), isNull);
    });
  });

  group('Reguły', () {
    test('przesiadka tylko, gdy następny kurs odjeżdża po przyjeździe poprzedniego', () {
      final rutyny = [_r('ab', 'A', 'B', '10:00', '10:30'), _r('bc-za-wczesnie', 'B', 'C', '10:20', '10:50')];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '08:00', '20:00'), _d('C', '08:00', '20:00')];
      expect(csa.zaplanuj(zPunktu: 'A', doPunktu: 'C', od: _o('09:00'), rutyny: rutyny, dyzury: dyzury), isNull);
    });

    test('kurs bez dyżuru w punkcie końcowym przy przyjeździe jest niedopuszczalny', () {
      final rutyny = [_r('ab', 'A', 'B', '10:00', '10:30')];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '11:00', '20:00')];
      expect(csa.zaplanuj(zPunktu: 'A', doPunktu: 'B', od: _o('09:00'), rutyny: rutyny, dyzury: dyzury), isNull);
    });

    test('wcześniejszy przyjazd wygrywa z mniejszą liczbą przesiadek', () {
      final rutyny = [
        _r('wolno', 'A', 'C', '10:00', '13:00'),
        _r('ab', 'A', 'B', '10:00', '10:30'),
        _r('bc', 'B', 'C', '11:00', '11:30'),
      ];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '08:00', '20:00'), _d('C', '08:00', '20:00')];
      final p = csa.zaplanuj(zPunktu: 'A', doPunktu: 'C', od: _o('09:00'), rutyny: rutyny, dyzury: dyzury);
      expect(_ids(p), ['ab', 'bc']);
    });

    test('przy równym przyjeździe mniej przesiadek', () {
      final rutyny = [
        _r('prosto', 'A', 'C', '10:45', '11:30'),
        _r('ab', 'A', 'B', '10:00', '10:30'),
        _r('bc', 'B', 'C', '11:00', '11:30'),
      ];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '08:00', '20:00'), _d('C', '08:00', '20:00')];
      final p = csa.zaplanuj(zPunktu: 'A', doPunktu: 'C', od: _o('09:00'), rutyny: rutyny, dyzury: dyzury);
      expect(_ids(p), ['prosto']);
    });

    test('pełny remis: mniejsze ID kursu, niezależnie od kolejności rutyn', () {
      final a = [_r('x2', 'A', 'B', '10:00', '10:30'), _r('x1', 'A', 'B', '10:00', '10:30')];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '08:00', '20:00')];
      for (final rutyny in [a, a.reversed.toList()]) {
        final p = csa.zaplanuj(zPunktu: 'A', doPunktu: 'B', od: _o('09:00'), rutyny: rutyny, dyzury: dyzury);
        expect(_ids(p), ['x1']);
      }
    });

    test('kurs, który już odjechał, się nie liczy; jutrzejszy tak, jeśli są jutrzejsze dyżury', () {
      final rutyny = [_r('ab', 'A', 'B', '10:00', '10:30')];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '08:00', '20:00'), _d('A', '08:00', '20:00', 1), _d('B', '08:00', '20:00', 1)];
      final p = csa.zaplanuj(zPunktu: 'A', doPunktu: 'B', od: _o('10:01'), rutyny: rutyny, dyzury: dyzury);
      expect(p!.najblizszy.odjazd, _o('10:00', 1));
      expect(p.najblizszy.dzien, DateTime(2026, 12, 7));
    });

    test('wykluczenie dotyczy kursu jednego dnia', () {
      final rutyny = [_r('ab', 'A', 'B', '10:00', '10:30')];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '08:00', '20:00'), _d('A', '08:00', '20:00', 1), _d('B', '08:00', '20:00', 1)];
      final p = csa.zaplanuj(
        zPunktu: 'A',
        doPunktu: 'B',
        od: _o('09:00'),
        rutyny: rutyny,
        dyzury: dyzury,
        wyklucz: (r, d) => r.id == 'ab' && d == DateTime(2026, 12, 6),
      );
      expect(p!.najblizszy.dzien, DateTime(2026, 12, 7));
    });

    test('trasa nie przechodzi przez cel w połowie', () {
      final rutyny = [_r('ab', 'A', 'B', '10:00', '10:30'), _r('bc', 'B', 'C', '11:00', '11:30')];
      final dyzury = [_d('A', '08:00', '20:00'), _d('B', '08:00', '20:00'), _d('C', '08:00', '20:00')];
      final p = csa.zaplanuj(zPunktu: 'A', doPunktu: 'B', od: _o('09:00'), rutyny: rutyny, dyzury: dyzury);
      expect(_ids(p), ['ab']);
    });
  });
}
