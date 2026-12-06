// Poprawki znalezione symulacją miasta (tool/symulacja_miasta.dart):
// - kurier, który odjechał, zanim paczka dotarła, nie może być główny,
// - trasa nie wraca do punktów, w których paczka już była (chyba że inaczej się nie da).

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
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
Zdarzenie _z(String autor, String hhmm, Tresc t) => Zdarzenie(
      id: 'p-${_licznik++}',
      autor: autor,
      idZgloszenia: 'zg-1',
      utworzono: _o(hhmm),
      wazneDo: _o(hhmm).add(const Duration(days: 3)),
      tresc: t,
    );

/// Rutyna P02 → P07 o 13:00: druga droga na Żoliborz (P07 → P08 Piotr, P08 → P04 Kasia).
final _okrezna = Zdarzenie(
  id: 'rutyna-okrezna',
  autor: 'ewa',
  utworzono: _dzien,
  wazneDo: _dzien.add(const Duration(days: 7)),
  tresc: TrescRutyna(
      nazwa: 'Ewa, na Ochotę', zPunktu: 'P02', doPunktu: 'P07', dni: const [1, 2, 3, 4, 5, 6, 7], odjazd: 13 * 60, przyjazd: 13 * 60 + 30),
);

void main() {
  test('paczka dotarła do Wierzbna 12:40: Anna (12:15) i Bartek (12:30) już odjechali, więc nie są główni', () {
    final z = [
      ...zdarzeniaDemo(_dzien),
      _zlecenie,
      _z('demo-dyzurny-P10', '09:15', const TrescPrzekazane(punktId: 'P10', kodPaczki: _kod)),
      _z('demo-dyzurny-P10', '09:30', const TrescOdebrane(punktId: 'P10', kodPaczki: _kod, idKursu: 'demo-rutyna-zosia')),
      _z('demo-dyzurny-P02', '12:40', const TrescPrzekazane(punktId: 'P02', kodPaczki: _kod)),
    ];
    final p = glownyIRezerwowy(z, 'zg-1', teraz: _o('12:41'), planer: _planer)!;
    expect(p.glowny!.dzien, DateTime(2026, 12, 7), reason: 'dziś nikt już nie odjeżdża po 12:40');
    expect(p.glowny!.rutyna.id, 'demo-rutyna-anna');
  });

  test('w ramach tolerancji kurier wciąż jest główny, jeśli paczka była przed jego odjazdem', () {
    final z = [
      ...zdarzeniaDemo(_dzien),
      _zlecenie,
      _z('demo-dyzurny-P02', '11:00', const TrescPrzekazane(punktId: 'P02', kodPaczki: _kod)),
    ];
    final p = glownyIRezerwowy(z, 'zg-1', teraz: _o('12:35'), planer: _planer)!;
    expect(p.glowny!.rutyna.id, 'demo-rutyna-anna', reason: 'Anna 12:15, spóźnienie do 30 min');
    expect(p.glowny!.dzien, DateTime(2026, 12, 6));
  });

  group('nie wraca do odwiedzonych punktów', () {
    List<Zdarzenie> baza({required bool byla}) => [
          ...zdarzeniaDemo(_dzien),
          _okrezna,
          _zlecenie,
          if (byla) ...[
            _z('demo-dyzurny-P03', '09:30', const TrescPrzekazane(punktId: 'P03', kodPaczki: _kod)),
            _z('demo-dyzurny-P03', '10:00', const TrescOdebrane(punktId: 'P03', kodPaczki: _kod)),
          ],
          _z('demo-dyzurny-P02', '10:30', const TrescPrzekazane(punktId: 'P02', kodPaczki: _kod)),
        ];

    test('bez historii: najszybciej przez Plac Zbawiciela (Anna)', () {
      final p = glownyIRezerwowy(baza(byla: false), 'zg-1', teraz: _o('10:31'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-anna');
    });

    test('paczka była już na Placu Zbawiciela: jedzie okrężną drogą przez Ochotę', () {
      final p = glownyIRezerwowy(baza(byla: true), 'zg-1', teraz: _o('10:31'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'rutyna-okrezna');
      expect(p.plan!.odcinki.map((o) => o.doPunktu), ['P07', 'P08', 'P04']);
    });

    test('gdy innej drogi nie ma, wolno wrócić', () {
      final bezOkreznej = baza(byla: true)..remove(_okrezna);
      final p = glownyIRezerwowy(bezOkreznej, 'zg-1', teraz: _o('10:31'), planer: _planer)!;
      expect(p.glowny!.rutyna.id, 'demo-rutyna-anna');
    });
  });
}
