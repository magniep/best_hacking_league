// Scenariusz demo od początku do końca (finalny_plan.md, rozdział 9) na kodzie
// obu osób: automat apteki i oś czasu (A), CSA i sztafeta (B), przyjęcie
// i odbiór w punkcie (A), wydanie kurierowi (B). Prawdziwy planer CSA.

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/haslo_odbioru.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/apteka.dart';
import 'package:pomoc_sasiedzka/logika/automat_apteki.dart';
import 'package:pomoc_sasiedzka/logika/moje_zadanie.dart';
import 'package:pomoc_sasiedzka/logika/os_czasu.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/punkt.dart';
import 'package:pomoc_sasiedzka/logika/sztafeta.dart';
import 'package:pomoc_sasiedzka/logika/walidacja.dart';
import 'package:pomoc_sasiedzka/logika/wybor_apteki.dart';

final _dzien = DateTime(2026, 12, 6);
DateTime _o(String hhmm) => _dzien.add(Duration(minutes: minutyZGodziny(hhmm)));

const _planer = PlanerCsa();
final _punkty = {for (final p in punktyDemo) p.id: p};
const _haslo = '0427';

void main() {
  test('zgłoszenie → wybór apteki → sztafeta z kurierem zapasowym → odbiór na hasło', () {
    final z = <Zdarzenie>[...zdarzeniaDemo(_dzien)];
    void dodaj(String autor, String hhmm, Tresc t, {String? zgloszenie}) =>
        z.add(Zdarzenie.nowe(autor: autor, tresc: t, idZgloszenia: zgloszenie, teraz: _o(hhmm)));

    // 1. Sąsiad zgłasza lek dla pani z Żoliborza (punkt docelowy P04).
    final zlecenie = Zdarzenie.nowe(
      autor: 'sasiad',
      teraz: _o('08:30'),
      tresc: TrescZlecenie(
        kategoria: Kategoria.leki,
        nazwa: 'lewotyroksyna 75 µg',
        dom: LatLng(52.269, 20.985),
        punktDocelowy: 'P04',
        idLeku: 'lewotyroksyna',
        dawka: '75 µg',
        wImieniu: true,
        skrotHasla: skrotHaslaOdbioru(_haslo),
      ),
    );
    z.add(zlecenie);
    final id = zlecenie.id;
    List<String> etapy(String hhmm) =>
        osCzasu(zdarzenia: z, idZgloszenia: id, punkty: _punkty, planer: _planer, teraz: _o(hhmm))
            .etapy
            .map((e) => e.opis)
            .toList();

    // 2. Automat (laptop aptek P01 i P10) sam zgłasza gotowość obu aptek.
    const laptopAptek = 'laptop-aptek';
    final inwentarz = {for (final a in ['P01', 'P10']) a: inwentarzDemo[a]!};
    List<NoweZdarzenieApteki> krok(String hhmm) => krokApteki(
        zdarzenia: z, ja: laptopAptek, inwentarz: inwentarz, punkty: _punkty, planer: _planer, teraz: _o(hhmm));
    final gotowosci = krok('08:31');
    expect(gotowosci.map((g) => (g.tresc as TrescOferta).punktId).toSet(), {'P01', 'P10'},
        reason: 'obie apteki mają lek, dyżur i trasę (CSA)');
    for (final g in gotowosci) {
      dodaj(laptopAptek, '08:31', g.tresc, zgloszenie: g.idZgloszenia);
    }
    expect(etapy('08:32'), contains('Apteka potwierdziła'));

    // Grochów (bliżej) dostaje „Spakuj” po 42 min, Kabaty jeszcze czekają.
    List<ZadanieFarmaceuty> zadania(String hhmm) =>
        zadaniaFarmaceuty(zdarzenia: z, ja: laptopAptek, apteki: {'P01', 'P10'}, punkty: _punkty, teraz: _o(hhmm));
    expect(zadania('09:00').where((t) => t.stan is Spakuj), isEmpty);
    final spakuj = zadania('09:14').where((t) => t.stan is Spakuj).toList();
    expect(spakuj.map((t) => t.aptekaId), ['P10']);

    // Farmaceuta (dyżurny apteki P10) nadaje paczkę.
    const kod = 'P10-K7B';
    dodaj('demo-dyzurny-P10', '09:15', nadaj(spakuj.single, kod), zgloszenie: id);
    final wycofania = krok('09:16');
    expect(wycofania.map((w) => w.tresc).whereType<TrescRezygnacja>(), hasLength(1),
        reason: 'Kabaty wycofują się same');
    for (final w in wycofania) {
      dodaj(laptopAptek, '09:16', w.tresc, zgloszenie: w.idZgloszenia);
    }
    expect(gdzieNadano(z, id), 'P10');

    // 3. Sztafeta: Zosia (odjazd 9:30, po nadaniu paczki) jest główna.
    expect(glownyIRezerwowy(z, id, teraz: _o('09:16'), planer: _planer)!.glowny!.rutyna.id, 'demo-rutyna-zosia');
    expect(kursyZPunktu(z, 'P10', teraz: _o('09:17')).map((k) => k.idKursu), contains('demo-rutyna-zosia'));
    dodaj('demo-dyzurny-P10', '09:17', const TrescOdebrane(punktId: 'P10', kodPaczki: kod, idKursu: 'demo-rutyna-zosia'),
        zgloszenie: id);
    expect(etapy('09:20').last, 'W drodze (Apteka – Grochów → Parafia – Wierzbno)');

    // Przyjęcie w Wierzbnie (logika A).
    final wP02 = przyjmij(z, punktId: 'P02', kod: kod) as PrzyjmijPaczke;
    dodaj('demo-dyzurny-P02', '10:10', wP02.tresc, zgloszenie: wP02.idZgloszenia);
    expect(etapy('10:11').last, 'W punkcie Parafia – Wierzbno');

    // Anna główna klika „Biorę”, Bartek zapasowy.
    final anna = powiadomieniaKuriera(z, autor: 'demo-anna', teraz: _o('10:15'), planer: _planer).single;
    expect(anna.rola, RolaKuriera.glowny);
    dodaj('demo-anna', '10:16',
        TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: anna.odcinek.odjazd, idRutyny: anna.odcinek.idKursu),
        zgloszenie: id);
    expect(powiadomieniaKuriera(z, autor: 'demo-bartek', teraz: _o('10:17'), planer: _planer).single.rola,
        RolaKuriera.rezerwowy);
    expect(etapy('10:17').last, startsWith('Kurier potwierdził'));

    // 4. Anna nie przychodzi; dyżurny wydaje paczkę Bartkowi, Anna widzi „Nie jedź”.
    dodaj('demo-dyzurny-P02', '12:30', const TrescOdebrane(punktId: 'P02', kodPaczki: kod, idKursu: 'demo-rutyna-bartek'),
        zgloszenie: id);
    expect(najblizszeZadanie(z, autor: 'demo-anna', teraz: _o('12:31'))!.$1, 'Nie jedź: paczkę wziął inny kurier');

    // 5. Plac Zbawiciela, Marek, Żoliborz.
    final wP03 = przyjmij(z, punktId: 'P03', kod: kod) as PrzyjmijPaczke;
    dodaj('demo-dyzurny-P03', '12:55', wP03.tresc, zgloszenie: id);
    expect(glownyIRezerwowy(z, id, teraz: _o('13:00'), planer: _planer)!.glowny!.rutyna.id, 'demo-rutyna-marek');
    dodaj('demo-dyzurny-P03', '16:00', const TrescOdebrane(punktId: 'P03', kodPaczki: kod, idKursu: 'demo-rutyna-marek'),
        zgloszenie: id);
    final wP04 = przyjmij(z, punktId: 'P04', kod: kod) as PrzyjmijPaczke;
    expect(wP04.toPunktDocelowy, isTrue);
    dodaj('demo-dyzurny-P04', '16:40', wP04.tresc, zgloszenie: id);
    expect(etapy('16:41').last, 'Gotowe do odbioru w Biblioteka – Plac Wilsona');

    // 6. Odbiór na hasło (logika A).
    expect(doOdbioru(z, 'P04').single.kodPaczki, kod);
    expect(odbior(z, punktId: 'P04', kod: kod, haslo: '1111'), isA<ZleHaslo>());
    final wydaj = odbior(z, punktId: 'P04', kod: 'p10-k7b', haslo: _haslo) as WydajOdbiorcy;
    dodaj('demo-dyzurny-P04', '17:00', wydaj.tresc, zgloszenie: wydaj.idZgloszenia);
    final koniec = osCzasu(zdarzenia: z, idZgloszenia: id, punkty: _punkty, planer: _planer, teraz: _o('17:01'));
    expect(koniec.zamknieta, isTrue);
    expect(koniec.etapy.last.opis, 'Odebrane');

    // Ruch paczki zapisali tylko dyżurni, a gotowości są z aptek: walidacja nic nie odrzuca.
    expect(zdarzeniaWazne(z), hasLength(z.length));
  });

  test('drugie zgłoszenie z punktem docelowym bez dyżurów (P09): apteki się nie zgłaszają', () {
    final z = <Zdarzenie>[
      ...zdarzeniaDemo(_dzien),
      Zdarzenie.nowe(
        autor: 'ktos',
        teraz: _o('08:30'),
        tresc: TrescZlecenie(
          kategoria: Kategoria.leki,
          nazwa: 'lewotyroksyna 75 µg',
          dom: LatLng(52.272, 20.972),
          punktDocelowy: 'P09',
          idLeku: 'lewotyroksyna',
          dawka: '75 µg',
        ),
      ),
    ];
    final gotowosci = krokApteki(
      zdarzenia: z,
      ja: 'laptop-aptek',
      inwentarz: {for (final a in ['P01', 'P10']) a: inwentarzDemo[a]!},
      punkty: _punkty,
      planer: _planer,
      teraz: _o('08:31'),
    );
    expect(gotowosci, isEmpty, reason: 'brak trasy do zamkniętego P09');
  });
}
