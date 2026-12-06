// Automat apteki w tle: zgłoszenie w magazynie -> GOTOWOŚĆ zapisana sama.

import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/automat_apteki_w_tle.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/inwentarz.dart';
import 'package:pomoc_sasiedzka/dane/magazyn_zdarzen.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/dane/zegar.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';

class _ZawszeTrasa implements Planer {
  const _ZawszeTrasa();

  @override
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
    WykluczKurs? wyklucz,
  }) {
    final r = Rutyna(id: 'r', autor: 'k', nazwa: 'k', zPunktu: zPunktu, doPunktu: doPunktu, dni: const [7], odjazd: 0, przyjazd: 60);
    return PlanTrasy([OdcinekPlanu(rutyna: r, odjazd: od, przyjazd: od)]);
  }
}

void main() {
  test('zgłoszenie w magazynie: automat sam zapisuje GOTOWOŚĆ apteki z inwentarza', () async {
    final teraz = DateTime(2026, 12, 6, 10, 0);
    final magazyn = MagazynWPamieci();
    await magazyn.dodajWiele(zdarzeniaDemo(teraz));
    final inwentarz = Inwentarz()..dodajWiele('P10', inwentarzDemo['P10']!);
    final automat = AutomatAptekiWTle(
      magazyn: magazyn,
      inwentarz: inwentarz,
      zegar: Zegar(zrodlo: () => teraz),
      planer: const _ZawszeTrasa(),
      ja: 'laptop-grochow',
      punkty: {for (final p in punktyDemo) p.id: p},
    );
    addTearDown(automat.stop);
    automat.start();

    final zlecenie = Zdarzenie.nowe(
      autor: 'zglaszajacy',
      teraz: teraz,
      tresc: TrescZlecenie(
        kategoria: Kategoria.leki,
        nazwa: 'lewotyroksyna 75 µg',
        dom: punktyDemo.firstWhere((p) => p.id == 'P04').polozenie,
        punktDocelowy: 'P04',
        idLeku: 'lewotyroksyna',
        dawka: '75 µg',
      ),
    );
    await magazyn.dodaj(zlecenie);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await automat.krok();

    final oferty = (await magazyn.wszystkie()).where((z) => z.typ == TypZdarzenia.oferta).toList();
    expect(oferty, hasLength(1));
    expect((oferty.single.idZgloszenia, oferty.single.autor), (zlecenie.id, 'laptop-grochow'));
    expect((oferty.single.tresc as TrescOferta).punktId, 'P10');
  });
}
