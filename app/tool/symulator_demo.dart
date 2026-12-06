// Symulator scenariusza demo w konsoli (finalny_plan.md, rozdział 9).
//
// Przechodzi demo krok po kroku na PRAWDZIWEJ logice aplikacji (automat apteki,
// CSA, sztafeta, oś czasu, przyjęcie i odbiór w punkcie) i wypisuje, co w danej
// chwili widzi każdy laptop. Bez Fluttera i bez sieci: wszyscy mają wspólny zbiór
// zdarzeń, jakby laptopy właśnie się zsynchronizowały.
//
// Uruchomienie (w folderze app/, gdy jest Flutter):   dart run tool/symulator_demo.dart
// Bez Fluttera: patrz „Symulator demo” w app/README.md.

import 'dart:io';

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
import 'package:pomoc_sasiedzka/logika/wybor_apteki.dart';

// ---------------------------------------------------------------------------
// Wygląd w konsoli
// ---------------------------------------------------------------------------

final _kolor = stdout.supportsAnsiEscapes;
String _b(String s) => _kolor ? '\x1B[1m$s\x1B[0m' : s;
String _szary(String s) => _kolor ? '\x1B[90m$s\x1B[0m' : s;
String _zielony(String s) => _kolor ? '\x1B[32m$s\x1B[0m' : s;
String _czerwony(String s) => _kolor ? '\x1B[31m$s\x1B[0m' : s;
String _zolty(String s) => _kolor ? '\x1B[33m$s\x1B[0m' : s;

void _krok(String tytul) {
  stdout.writeln();
  stdout.writeln(_b('━━━ $tytul ${'━' * (70 - tytul.length).clamp(3, 70)}'));
}

void _laptop(String kto, List<String> linie) {
  stdout.writeln('  ${_b('▌ $kto')}');
  for (final l in linie.isEmpty ? [_szary('(nic)')] : linie) {
    stdout.writeln('  ▌   $l');
  }
}

void _akcja(String hhmm, String opis) => stdout.writeln('  ${_zolty(hhmm)}  $opis');

// ---------------------------------------------------------------------------
// Świat: wspólny zbiór zdarzeń i zegar demo
// ---------------------------------------------------------------------------

final _dzien = DateTime(2026, 12, 6);
DateTime _o(String hhmm) => _dzien.add(Duration(minutes: minutyZGodziny(hhmm)));
String _g(DateTime t) => godzinaZMinut(t.hour * 60 + t.minute);

const _planer = PlanerCsa();
final _punkty = {for (final p in punktyDemo) p.id: p};
String _n(String? id) => _punkty[id]?.name ?? id ?? '?';

final _z = <Zdarzenie>[...zdarzeniaDemo(_dzien)];

void _zapisz(String autor, String hhmm, Tresc t, {String? zgloszenie}) =>
    _z.add(Zdarzenie.nowe(autor: autor, tresc: t, idZgloszenia: zgloszenie, teraz: _o(hhmm)));

String _kiedy(DateTime t, String teraz) {
  final dni = DateTime(t.year, t.month, t.day).difference(DateTime(_dzien.year, _dzien.month, _dzien.day)).inDays;
  return '${dni == 0 ? 'dziś' : dni == 1 ? 'jutro' : 'za $dni dni'} o ${_g(t)}';
}

// ---------------------------------------------------------------------------
// Widoki: to samo, co liczą ekrany aplikacji
// ---------------------------------------------------------------------------

/// Ramka „Moje zadanie” na ekranie startowym (ui/moje_zadanie.dart).
String _ramka(String autor, String hhmm) {
  final teraz = _o(hhmm);
  final p = powiadomieniaKuriera(_z, autor: autor, teraz: teraz, planer: _planer);
  final glowny = p.where((x) => x.rola == RolaKuriera.glowny && !x.potwierdzone).firstOrNull;
  if (glowny != null) {
    final o = glowny.odcinek;
    return '${_b('Paczka na Twojej trasie')}: ${_kiedy(o.odjazd, hhmm)}, ${_n(o.zPunktu)} → ${_n(o.doPunktu)}';
  }
  final zadanie = najblizszeZadanie(_z, autor: autor, teraz: teraz);
  if (zadanie != null) {
    final t = zadanie.$1.startsWith('Nie jedź') ? _czerwony(zadanie.$1) : _b(zadanie.$1);
    return '$t: ${zadanie.$2}';
  }
  return _szary('Brak zadań teraz');
}

/// „Moje kursy” (ui/ekran_kuriera.dart).
List<String> _kurier(String autor, String hhmm) => [
      'Ramka: ${_ramka(autor, hhmm)}',
      for (final p in powiadomieniaKuriera(_z, autor: autor, teraz: _o(hhmm), planer: _planer))
        switch (p.rola) {
          RolaKuriera.glowny => '${_b(p.potwierdzone ? '[Twój kurs ✓]' : '[Twój kurs]')} '
              '${_kiedy(p.odcinek.odjazd, hhmm)}: ${_n(p.odcinek.zPunktu)} → ${_n(p.odcinek.doPunktu)}, '
              'paczka ${p.kodPaczki}${p.potwierdzone ? '' : '   [Biorę] [Nie dam rady]'}',
          RolaKuriera.rezerwowy => '${_b('[Zapasowo]')} jeśli ${_kiedy(p.odcinek.odjazd, hhmm)} '
              'w ${_n(p.odcinek.zPunktu)} będzie leżeć paczka ${p.kodPaczki}, weź ją do ${_n(p.odcinek.doPunktu)}',
          RolaKuriera.zapowiedz => '${_b('[Zapowiedź]')} prawdopodobnie ${_kiedy(p.odcinek.odjazd, hhmm)} '
              'w ${_n(p.odcinek.zPunktu)} będzie paczka na Twoją trasę',
        },
    ];

/// Oś czasu zgłaszającego (logika/os_czasu.dart).
List<String> _os(String id, String hhmm) {
  final os = osCzasu(zdarzenia: _z, idZgloszenia: id, punkty: _punkty, planer: _planer, teraz: _o(hhmm));
  return [
    for (final e in os.etapy) '${_g(e.kiedy)}  ${e.opis}',
    if (os.szacowanyOdbior != null) _szary('Szacowany odbiór: ${_kiedy(os.szacowanyOdbior!, hhmm)}'),
    if (os.komunikat != null) _czerwony(os.komunikat!),
  ];
}

/// Ekran dyżurnego (ui/ekran_dyzurnego.dart): „Do wydania”, „Odbiór”.
List<String> _dyzurny(String punkt, String hhmm) {
  final teraz = _o(hhmm);
  return [
    for (final p in doWydania(_z, punkt, teraz: teraz, planer: _planer))
      '${_b('[Do wydania]')} ${p.kodPaczki} ${p.zlecenie.nazwa}: '
          '${p.glowny == null ? _czerwony('brak trasy') : 'główny ${p.glowny!.rutyna.nazwa} ${_g(p.glowny!.odjazd)}'
              '${p.rezerwowy == null ? '' : ', zapasowy ${p.rezerwowy!.rutyna.nazwa} ${_g(p.rezerwowy!.odjazd)}'}'}',
    for (final p in doOdbioru(_z, punkt))
      '${_b('[Odbiór]')} ${p.kodPaczki} ${p.tresc.nazwa}: czeka na odbiorcę od ${_g(p.od)}, wydanie na hasło',
  ];
}

const _laptopAptek = 'laptop-aptek';
final _inwentarz = {for (final a in ['P01', 'P10']) a: inwentarzDemo[a]!};

/// Ekran farmaceuty (logika/apteka.dart).
List<String> _farmaceuta(String hhmm) => [
      for (final t in zadaniaFarmaceuty(
          zdarzenia: _z, ja: _laptopAptek, apteki: _inwentarz.keys.toSet(), punkty: _punkty, teraz: _o(hhmm)))
        '${_n(t.aptekaId)}: ${switch (t.stan) {
          CzekajDo(:final termin) => _szary('gotowość wysłana, czeka do ${_g(termin)}'),
          Spakuj() => '${_b('SPAKUJ ${t.tresc.nazwa} × ${t.tresc.ilosc}')}   [Nadane] [Nie mam]',
          Wycofaj() => _czerwony('Nie wysyłaj, odłóż na półkę'),
          Nadane() => 'nadane',
        }}',
    ];

void _automatApteki(String hhmm) {
  var ile = 0;
  for (final n in krokApteki(
      zdarzenia: _z, ja: _laptopAptek, inwentarz: _inwentarz, punkty: _punkty, planer: _planer, teraz: _o(hhmm))) {
    _zapisz(_laptopAptek, hhmm, n.tresc, zgloszenie: n.idZgloszenia);
    final opis = switch (n.tresc) {
      TrescOferta(:final punktId) => '${_zielony('GOTOWOŚĆ ${_n(punktId)}')} (sama, bez farmaceuty)',
      TrescRezygnacja() => '${_czerwony('wycofanie gotowości')} (ktoś inny już nadał)',
      _ => n.tresc.typ.name,
    };
    _akcja(hhmm, 'Automat apteki: $opis');
    ile++;
  }
  if (ile == 0) _akcja(hhmm, 'Automat apteki: ${_czerwony('nic nie wysyła')} (brak trasy do punktu docelowego, bo ma zamknięte dyżury)');
}

// ---------------------------------------------------------------------------
// Scenariusz
// ---------------------------------------------------------------------------

void main() {
  stdout.writeln(_b('Symulator demo: lek z apteki na Żoliborz sztafetą sąsiadów'));
  stdout.writeln(_szary('Prawdziwa logika aplikacji, dane demo z 6.12.2026, planer CSA.'));
  stdout.writeln(_szary('Laptopy: Sąsiad (zgłasza), Apteki P01+P10, Anna, Bartek, Marek, dyżurni punktów.'));

  _krok('0. Rano: punkty i rutyny');
  final otwarte = otwartePunkty(_z, _o('08:30'));
  _laptop('Mapa o 8:30', [
    for (final p in punktyDemo)
      otwarte.containsKey(p.id)
          ? '${_zielony('●')} ${p.name} (do ${_g(otwarte[p.id]!)})'
          : '${_szary('○')} ${_szary('${p.name} (zamknięte)')}',
  ]);

  // 1. Zgłoszenie
  _krok('1. Zgłoszenie');
  const haslo = '0427';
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
      skrotHasla: skrotHaslaOdbioru(haslo),
    ),
  );
  _z.add(zlecenie);
  final id = zlecenie.id;
  _akcja('08:30', 'Sąsiad: „Potrzebuję leku” w imieniu pani z Żoliborza → punkt ${_n('P04')}');
  _laptop('Sąsiad', ['Hasło odbioru: ${_b(haslo)} (zapisz na kartce)']);

  // 2. Wybór apteki
  _krok('2. Wybór apteki: aplikacje aptek same ustalają, która nadaje');
  _automatApteki('08:31');
  final terminy = terminyAptek(zdarzenia: _z, idZgloszenia: id, punkty: _punkty);
  _laptop('Apteki (8:31)', [
    for (final MapEntry(key: a, value: t) in terminy.entries)
      '${_n(a)}: ${odlegloscKm(_punkty[a]!.polozenie, _punkty['P04']!.polozenie).toStringAsFixed(1)} km '
          'od celu → „Spakuj” o ${_g(t)}, jeśli nikt nie nada wcześniej',
  ]);
  _laptop('Sąsiad: oś czasu', _os(id, '08:32'));
  _akcja('09:14', _szary('Zegar demo: +45 min'));
  _laptop('Farmaceuci (9:14)', _farmaceuta('09:14'));
  const kod = 'P10-K7B';
  final spakuj = zadaniaFarmaceuty(
          zdarzenia: _z, ja: _laptopAptek, apteki: {'P01', 'P10'}, punkty: _punkty, teraz: _o('09:14'))
      .firstWhere((t) => t.stan is Spakuj);
  _zapisz('demo-dyzurny-P10', '09:15', nadaj(spakuj, kod), zgloszenie: id);
  _akcja('09:15', 'Farmaceuta Grochów: pakuje, pisze markerem ${_b(kod)}, klika [Nadane]');
  _automatApteki('09:16');
  _laptop('Farmaceuci (9:16)', _farmaceuta('09:16'));

  // 3. Główny i rezerwowy
  _krok('3. Sztafeta: kto bierze paczkę');
  _laptop('Zosia (9:16)', _kurier('demo-zosia', '09:16'));
  _laptop('Dyżurny Grochów (9:16)', _dyzurny('P10', '09:16'));
  _zapisz('demo-dyzurny-P10', '09:17',
      const TrescOdebrane(punktId: 'P10', kodPaczki: kod, idKursu: 'demo-rutyna-zosia'), zgloszenie: id);
  _akcja('09:17', 'Dyżurny Grochów: wpisuje kod, wybiera kurs Zosi → [Wydaj]');
  final wP02 = przyjmij(_z, punktId: 'P02', kod: kod) as PrzyjmijPaczke;
  _zapisz('demo-dyzurny-P02', '10:10', wP02.tresc, zgloszenie: id);
  _akcja('10:10', 'Dyżurny Wierzbno: [Przyjmij] $kod (Zosia dojechała)');
  for (final (kto, autor) in [('Anna', 'demo-anna'), ('Bartek', 'demo-bartek'), ('Marek', 'demo-marek')]) {
    _laptop('$kto (10:15)', _kurier(autor, '10:15'));
  }
  final anna = powiadomieniaKuriera(_z, autor: 'demo-anna', teraz: _o('10:15'), planer: _planer).first;
  _zapisz('demo-anna', '10:16',
      TrescBiore(zPunktu: 'P02', doPunktu: 'P03', odbior: anna.odcinek.odjazd, idRutyny: anna.odcinek.idKursu),
      zgloszenie: id);
  _akcja('10:16', 'Anna: [Biorę]');
  _laptop('Anna (10:17)', _kurier('demo-anna', '10:17'));
  _laptop('Sąsiad: oś czasu', _os(id, '10:17'));

  // 4. Kurier wypada
  _krok('4. Anna nie przychodzi, paczkę bierze zapasowy Bartek');
  _laptop('Dyżurny Wierzbno (12:30)', _dyzurny('P02', '12:30'));
  _zapisz('demo-dyzurny-P02', '12:30',
      const TrescOdebrane(punktId: 'P02', kodPaczki: kod, idKursu: 'demo-rutyna-bartek'), zgloszenie: id);
  _akcja('12:30', 'Dyżurny Wierzbno: wydaje paczkę Bartkowi (kurs 12:30)');
  _laptop('Anna (12:31), po synchronizacji', _kurier('demo-anna', '12:31'));
  _laptop('Marek (12:31)', _kurier('demo-marek', '12:31'));

  // 5. Do celu
  _krok('5. Plac Zbawiciela → Żoliborz');
  final wP03 = przyjmij(_z, punktId: 'P03', kod: kod) as PrzyjmijPaczke;
  _zapisz('demo-dyzurny-P03', '12:55', wP03.tresc, zgloszenie: id);
  _akcja('12:55', 'Dyżurny Plac Zbawiciela: [Przyjmij] $kod');
  _laptop('Marek (13:00)', _kurier('demo-marek', '13:00'));
  _zapisz('demo-dyzurny-P03', '16:00',
      const TrescOdebrane(punktId: 'P03', kodPaczki: kod, idKursu: 'demo-rutyna-marek'), zgloszenie: id);
  _akcja('16:00', 'Dyżurny Plac Zbawiciela: wydaje paczkę Markowi');
  final wP04 = przyjmij(_z, punktId: 'P04', kod: kod) as PrzyjmijPaczke;
  _zapisz('demo-dyzurny-P04', '16:40', wP04.tresc, zgloszenie: id);
  _akcja('16:40', 'Dyżurny Plac Wilsona: [Przyjmij] $kod');
  _laptop('Sąsiad: oś czasu', _os(id, '16:41'));

  // 6. Odbiór
  _krok('6. Odbiór na hasło');
  _laptop('Dyżurny Plac Wilsona (16:50)', _dyzurny('P04', '16:50'));
  final zle = odbior(_z, punktId: 'P04', kod: kod, haslo: '1111');
  _akcja('16:55', 'Ktoś podaje hasło 1111 → ${zle is ZleHaslo ? _czerwony('złe hasło, paczka nie wydana') : '?'}');
  final wydaj = odbior(_z, punktId: 'P04', kod: kod, haslo: haslo) as WydajOdbiorcy;
  _zapisz('demo-dyzurny-P04', '17:00', wydaj.tresc, zgloszenie: id);
  _akcja('17:00', 'Sąsiad podaje hasło $haslo → ${_zielony('paczka wydana')}');
  _laptop('Sąsiad: oś czasu', _os(id, '17:01'));

  // 7. Brak trasy
  _krok('7. Drugie zgłoszenie: dom przy zamkniętym punkcie (Bielany)');
  final drugie = Zdarzenie.nowe(
    autor: 'ktos',
    teraz: _o('09:00'),
    tresc: TrescZlecenie(
      kategoria: Kategoria.leki,
      nazwa: 'lewotyroksyna 75 µg',
      dom: LatLng(52.272, 20.972),
      punktDocelowy: 'P09',
      idLeku: 'lewotyroksyna',
      dawka: '75 µg',
    ),
  );
  _z.add(drugie);
  _automatApteki('09:01');
  _laptop('Zgłaszający: oś czasu po godzinie (10:05)', _os(drugie.id, '10:05'));

  stdout.writeln();
  stdout.writeln(_szary('Zdarzeń w bazie na koniec: ${_z.length}.'));
}
