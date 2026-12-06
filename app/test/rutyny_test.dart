import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/rutyny.dart';
import 'package:pomoc_sasiedzka/logika/moje_zadanie.dart';

final _teraz = DateTime(2026, 12, 6, 10, 0);

Zdarzenie _rutyna(String id, String autor, {int odjazd = 600}) => Zdarzenie(
      id: id,
      autor: autor,
      utworzono: _teraz,
      wazneDo: _teraz.add(const Duration(days: 30)),
      tresc: TrescRutyna(nazwa: id, zPunktu: 'P01', doPunktu: 'P02', dni: const [1], odjazd: odjazd, przyjazd: odjazd + 30),
    );

Zdarzenie _rezygnacja(String autor, String idZdarzenia) => Zdarzenie(
      id: 'rez-$autor-$idZdarzenia',
      autor: autor,
      utworzono: _teraz,
      wazneDo: _teraz.add(const Duration(days: 3)),
      tresc: TrescRezygnacja(idZdarzenia: idZdarzenia),
    );

Zdarzenie _dyzur(String autor, DateTime od, DateTime doKiedy) => Zdarzenie(
      id: 'dyzur-$autor-${od.hour}',
      autor: autor,
      utworzono: _teraz,
      wazneDo: _teraz.add(const Duration(days: 7)),
      tresc: TrescDyzur(punktId: 'P02', poczatek: od, koniec: doKiedy),
    );

void main() {
  group('aktywneRutyny', () {
    test('filtruje po autorze i sortuje po odjeździe', () {
      final wynik = aktywneRutyny([_rutyna('b', 'ja', odjazd: 900), _rutyna('a', 'ja', odjazd: 480), _rutyna('c', 'ktos')], autor: 'ja');
      expect(wynik.map((z) => z.id), ['a', 'b']);
    });

    test('rezygnacja autora usuwa rutynę', () {
      final wynik = aktywneRutyny([_rutyna('a', 'ja'), _rutyna('b', 'ja'), _rezygnacja('ja', 'a')], autor: 'ja');
      expect(wynik.map((z) => z.id), ['b']);
    });

    test('cudza rezygnacja nie usuwa mojej rutyny', () {
      final wynik = aktywneRutyny([_rutyna('a', 'ja'), _rezygnacja('ktos', 'a')], autor: 'ja');
      expect(wynik.map((z) => z.id), ['a']);
    });
  });

  group('najblizszeZadanie', () {
    test('brak moich zdarzeń = brak zadania', () {
      final cudzy = _dyzur('ktos', _teraz.add(const Duration(hours: 1)), _teraz.add(const Duration(hours: 3)));
      expect(najblizszeZadanie([cudzy], autor: 'ja', teraz: _teraz), isNull);
    });

    test('nadchodzący dyżur: „za 2 h”', () {
      final d = _dyzur('ja', _teraz.add(const Duration(hours: 2)), _teraz.add(const Duration(hours: 6)));
      final (tytul, opis) = najblizszeZadanie([d], autor: 'ja', teraz: _teraz)!;
      expect(tytul, 'Masz dyżur za 2 h');
      expect(opis, contains('12:00–16:00'));
    });

    test('trwający dyżur ma pierwszeństwo, a zakończony znika', () {
      final trwa = _dyzur('ja', _teraz.subtract(const Duration(hours: 1)), _teraz.add(const Duration(hours: 1)));
      final pozniej = _dyzur('ja', _teraz.add(const Duration(hours: 5)), _teraz.add(const Duration(hours: 6)));
      expect(najblizszeZadanie([pozniej, trwa], autor: 'ja', teraz: _teraz)!.$1, 'Trwa Twój dyżur');
      expect(najblizszeZadanie([trwa], autor: 'ja', teraz: _teraz.add(const Duration(hours: 2))), isNull);
    });

    test('przewóz po „Biorę”, wcześniejszy niż dyżur', () {
      final biore = Zdarzenie(
        id: 'biore-1',
        autor: 'ja',
        idZgloszenia: 'zgl-1',
        utworzono: _teraz,
        wazneDo: _teraz.add(const Duration(days: 3)),
        tresc: TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: _teraz.add(const Duration(minutes: 30))),
      );
      final d = _dyzur('ja', _teraz.add(const Duration(hours: 2)), _teraz.add(const Duration(hours: 6)));
      final (tytul, opis) = najblizszeZadanie([d, biore], autor: 'ja', teraz: _teraz)!;
      expect(tytul, startsWith('Przewieź paczkę: Parafia – Wierzbno → Dom kultury'));
      expect(opis, 'Odbiór o 10:30');
    });
  });
}
