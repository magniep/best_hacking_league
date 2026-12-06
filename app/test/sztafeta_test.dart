// Hasło odbioru, inwentarz apteki i ramka „Moje zadanie” po zmianie na
// „dyżurny jedynym świadkiem ruchu paczki” (finalny_plan.md, rozdziały 3–5).

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/haslo_odbioru.dart';
import 'package:pomoc_sasiedzka/dane/inwentarz.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/ui/components/dose_input.dart';
import 'package:pomoc_sasiedzka/ui/lista_lekow.dart';
import 'package:pomoc_sasiedzka/logika/moje_zadanie.dart';

final _teraz = DateTime(2026, 12, 6, 10, 0);

void main() {
  group('Hasło odbioru', () {
    test('4 cyfry, skrót pasuje tylko do właściwego hasła', () {
      final haslo = noweHasloOdbioru(Random(1));
      expect(haslo, matches(RegExp(r'^\d{4}$')));
      final skrot = skrotHaslaOdbioru(haslo);
      expect(hasloPasuje(haslo, skrot), isTrue);
      expect(hasloPasuje(haslo == '0000' ? '0001' : '0000', skrot), isFalse);
      expect(hasloPasuje(haslo, null), isFalse);
    });
  });

  group('Słownik i dawki', () {
    test('na liście nie ma leków kontrolowanych', () {
      for (final lek in ['diazepam', 'midazolam', 'metadon', 'morfina']) {
        expect(listaLekow, isNot(contains(lek)));
      }
    });

    test('dawka: przecinek jak kropka, bez liczby brak dawki', () {
      expect(dawkaTekst('75', 'µg'), '75 µg');
      expect(dawkaTekst(' 2,5 ', 'mg'), '2.5 mg');
      expect(dawkaTekst('', 'mg'), isNull);
      expect(dawkaTekst('dużo', 'mg'), isNull);
    });
  });

  group('Inwentarz apteki', () {
    test('ten sam lek i dawka sumują się, „skończył się” usuwa pozycję', () {
      final inwentarz = Inwentarz();
      inwentarz.dodaj('P10', const PozycjaInwentarza(idLeku: 'lewotyroksyna', dawka: '75 µg', ilosc: 2));
      inwentarz.dodaj('P10', const PozycjaInwentarza(idLeku: 'lewotyroksyna', dawka: '75 µg', ilosc: 3));
      inwentarz.dodaj('P10', const PozycjaInwentarza(idLeku: 'lewotyroksyna', dawka: '50 µg', ilosc: 1));
      expect(inwentarz.ile('P10', 'lewotyroksyna', '75 µg'), 5);
      expect(inwentarz.pozycje('P10'), hasLength(2));
      expect(inwentarz.pozycje('P01'), isEmpty);

      inwentarz.skonczylSie('P10', 'lewotyroksyna|75 µg');
      expect(inwentarz.ile('P10', 'lewotyroksyna', '75 µg'), 0);
      expect(inwentarz.pozycje('P10'), hasLength(1));
    });
  });

  group('Moje zadanie: przewóz liczony ze zdarzeń dyżurnych', () {
    const ja = 'kurier-anna';
    final zlecenie = Zdarzenie.nowe(
      autor: 'zglaszajacy',
      teraz: _teraz,
      tresc: TrescZlecenie(kategoria: Kategoria.leki, nazwa: 'lewotyroksyna 75 µg', dom: LatLng(52.269, 20.985)),
    );
    final zgloszenie = zlecenie.id;
    final biore = Zdarzenie.nowe(
      autor: ja,
      teraz: _teraz,
      idZgloszenia: zgloszenie,
      tresc: TrescBiore(
        zPunktu: 'P02',
        doPunktu: 'P03',
        odbior: DateTime(2026, 12, 6, 12, 15),
        idRutyny: 'demo-rutyna-anna',
      ),
    );
    Zdarzenie dyzurny(Tresc t) => Zdarzenie.nowe(autor: 'dyzurny', teraz: _teraz, idZgloszenia: zgloszenie, tresc: t);

    test('po „Biorę” jest zadanie przewozu', () {
      final zadanie = najblizszeZadanie([zlecenie, biore], autor: ja, teraz: _teraz);
      expect(zadanie?.$1, startsWith('Przewieź paczkę'));
    });

    test('dyżurny wydał paczkę innemu kursowi: „Nie jedź”', () {
      final wydana = dyzurny(const TrescOdebrane(punktId: 'P02', kodPaczki: 'P10-K7B', idKursu: 'demo-rutyna-bartek'));
      final zadanie = najblizszeZadanie([zlecenie, biore, wydana], autor: ja, teraz: _teraz);
      expect(zadanie?.$1, startsWith('Nie jedź'));
    });

    test('dyżurny wydał paczkę mnie: przewóz trwa, ramka pusta', () {
      final wydana = dyzurny(const TrescOdebrane(punktId: 'P02', kodPaczki: 'P10-K7B', idKursu: 'demo-rutyna-anna'));
      expect(najblizszeZadanie([zlecenie, biore, wydana], autor: ja, teraz: _teraz), isNull);
    });

    test('dyżurny przyjął paczkę w punkcie docelowym odcinka: zadanie znika', () {
      final przyjeta = dyzurny(const TrescPrzekazane(punktId: 'P03', kodPaczki: 'P10-K7B'));
      expect(najblizszeZadanie([zlecenie, biore, przyjeta], autor: ja, teraz: _teraz), isNull);
    });
  });
}
