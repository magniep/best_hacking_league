// stanPaczki: wspólny kontrakt między osobą A (oś czasu) a osobą B (sztafeta).

import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/sztafeta.dart';

final _start = DateTime(2026, 12, 6, 9, 0);

Zdarzenie _dyzurny(Tresc t, int minuty, {String zgloszenie = 'zg-1'}) => Zdarzenie.nowe(
      autor: 'dyzurny',
      idZgloszenia: zgloszenie,
      teraz: _start.add(Duration(minutes: minuty)),
      tresc: t,
    );

void main() {
  const kod = 'P10-K7B';
  final nadana = _dyzurny(const TrescPrzekazane(punktId: 'P10', kodPaczki: kod), 0);
  final uZosi = _dyzurny(const TrescOdebrane(punktId: 'P10', kodPaczki: kod, idKursu: 'demo-rutyna-zosia'), 30);
  final wP02 = _dyzurny(const TrescPrzekazane(punktId: 'P02', kodPaczki: kod), 70);
  final dostarczona = _dyzurny(const TrescDostarczone(punktId: 'P04'), 400);

  test('bez zdarzeń dyżurnych: nienadana', () {
    expect(stanPaczki([], 'zg-1'), isA<PaczkaNieNadana>());
  });

  test('kolejne etapy sztafety', () {
    expect((stanPaczki([nadana], 'zg-1') as PaczkaWPunkcie).punktId, 'P10');
    final u = stanPaczki([nadana, uZosi], 'zg-1') as PaczkaUKuriera;
    expect((u.zPunktu, u.idKursu), ('P10', 'demo-rutyna-zosia'));
    expect((stanPaczki([nadana, uZosi, wP02], 'zg-1') as PaczkaWPunkcie).punktId, 'P02');
  });

  test('kolejność zdarzeń na liście nie ma znaczenia', () {
    expect((stanPaczki([wP02, nadana, uZosi], 'zg-1') as PaczkaWPunkcie).punktId, 'P02');
  });

  test('DOSTARCZONE wygrywa zawsze', () {
    final s = stanPaczki([dostarczona, nadana, uZosi, wP02], 'zg-1') as PaczkaDostarczona;
    expect(s.punktId, 'P04');
  });

  test('ten sam czas: PRZEKAZANE po ODEBRANE', () {
    final odebrana = _dyzurny(const TrescOdebrane(punktId: 'P02', kodPaczki: kod), 70);
    expect(stanPaczki([wP02, odebrana], 'zg-1'), isA<PaczkaWPunkcie>());
  });

  test('zdarzenia innego zgłoszenia się nie liczą', () {
    final cudze = _dyzurny(const TrescPrzekazane(punktId: 'P01', kodPaczki: 'P01-AAA'), 5, zgloszenie: 'zg-2');
    expect(stanPaczki([cudze], 'zg-1'), isA<PaczkaNieNadana>());
  });
}
