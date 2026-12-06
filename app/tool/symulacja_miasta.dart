// Symulacja miasta: hipotetyczna sytuacja kryzysowa na większych danych.
//
// Generuje Warszawę z 24 punktami przekazania (w tym 5 aptek), kilkudziesięcioma
// sąsiadami z rutynami (dom → praca rano, powrót po południu, czasem sprawunki),
// dyżurami wolontariuszy i zgłoszeniami w ciągu dnia. Potem puszcza zegar co 5 minut
// i na PRAWDZIWEJ logice aplikacji odgrywa zachowanie ludzi:
//
// - automat aptek sam zgłasza gotowość, farmaceuta nadaje, gdy dostanie „Spakuj”,
// - dyżurny wydaje paczkę kurierowi głównemu, a gdy ten się nie zjawi, zapasowemu,
// - część kurierów nie przychodzi (bez słowa albo klikając „Nie dam rady”),
// - paczka dociera do następnego punktu o godzinie przyjazdu z rutyny,
// - odbiorca przychodzi z hasłem, gdy punkt docelowy jest otwarty.
//
// Bez sieci: wszyscy widzą wspólny zbiór zdarzeń (jakby synchronizacja była natychmiastowa).
//
//   dart run tool/symulacja_miasta.dart                     jeden scenariusz, szczegóły
//   dart run tool/symulacja_miasta.dart --kurierzy 30 --nieobecnosc 0.3 --zgloszenia 50 --ziarno 7
//   dart run tool/symulacja_miasta.dart --skan              porównanie: ilu sąsiadów, ilu nie przychodzi

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/haslo_odbioru.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/apteka.dart';
import 'package:pomoc_sasiedzka/logika/automat_apteki.dart';
import 'package:pomoc_sasiedzka/logika/os_czasu.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/punkt.dart';
import 'package:pomoc_sasiedzka/logika/rutyny.dart';
import 'package:pomoc_sasiedzka/logika/sztafeta.dart';
import 'package:pomoc_sasiedzka/logika/wybor_apteki.dart';

// ---------------------------------------------------------------------------
// Wygląd
// ---------------------------------------------------------------------------

final _kolor = stdout.supportsAnsiEscapes;
String _b(String s) => _kolor ? '\x1B[1m$s\x1B[0m' : s;
String _szary(String s) => _kolor ? '\x1B[90m$s\x1B[0m' : s;
String _zielony(String s) => _kolor ? '\x1B[32m$s\x1B[0m' : s;
String _czerwony(String s) => _kolor ? '\x1B[31m$s\x1B[0m' : s;
String _zolty(String s) => _kolor ? '\x1B[33m$s\x1B[0m' : s;

void _naglowek(String t) {
  stdout.writeln();
  stdout.writeln(_b('━━━ $t ${'━' * (70 - t.length).clamp(3, 70)}'));
}

String _hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
String _godz(Duration d) => '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')} min';
String _proc(int a, int b) => b == 0 ? '–' : '${(100 * a / b).round()}%';

// ---------------------------------------------------------------------------
// Miasto
// ---------------------------------------------------------------------------

/// (id, nazwa, kategoria, szer., dł.). P01–P10 jak w danych demo, reszta dodana.
const _punktyMiasta = [
  ('P01', 'Apteka – Kabaty', 'apteka', 52.1310, 21.0660),
  ('P02', 'Parafia – Wierzbno', 'parafia', 52.1950, 21.0150),
  ('P03', 'Dom kultury – Plac Zbawiciela', 'dom_kultury', 52.2195, 21.0145),
  ('P04', 'Biblioteka – Plac Wilsona', 'biblioteka', 52.2690, 20.9850),
  ('P05', 'Spółdzielnia – Dworzec Wileński', 'inne', 52.2545, 21.0350),
  ('P06', 'Sklep – Saska Kępa', 'sklep', 52.2350, 21.0600),
  ('P07', 'Dom kultury – Plac Narutowicza', 'dom_kultury', 52.2195, 20.9850),
  ('P08', 'Harcówka – Rondo Daszyńskiego', 'inne', 52.2300, 20.9840),
  ('P09', 'Parafia – Marymont', 'parafia', 52.2720, 20.9720),
  ('P10', 'Apteka – Grochów', 'apteka', 52.2410, 21.1000),
  ('P11', 'Apteka – Bemowo', 'apteka', 52.2400, 20.9100),
  ('P12', 'Apteka – Tarchomin', 'apteka', 52.3150, 20.9500),
  ('P13', 'Szkoła – Bródno', 'szkola', 52.2900, 21.0300),
  ('P14', 'Biblioteka – Gocław', 'biblioteka', 52.2280, 21.0950),
  ('P15', 'Parafia – Wawer', 'parafia', 52.2050, 21.1500),
  ('P16', 'Dom kultury – Ursus', 'dom_kultury', 52.1950, 20.8850),
  ('P17', 'Klub – Służew', 'inne', 52.1730, 21.0250),
  ('P18', 'Szkoła – Wilanów', 'szkola', 52.1650, 21.0900),
  ('P19', 'Apteka – Mokotów', 'apteka', 52.2050, 21.0050),
  ('P20', 'Świetlica – Targówek', 'inne', 52.2750, 21.0550),
  ('P21', 'Biblioteka – Bielany', 'biblioteka', 52.2900, 20.9400),
  ('P22', 'Parafia – Włochy', 'parafia', 52.1950, 20.9300),
  ('P23', 'Harcówka – Powiśle', 'inne', 52.2400, 21.0300),
  ('P24', 'Sklep – Ochota', 'sklep', 52.2100, 20.9700),
];

/// Punkt bez dyżurów (jak w demo): zgłoszenia tam dostają „brak trasy”.
const _zamkniety = 'P09';

/// Leki, o które ludzie najczęściej proszą w symulacji.
const _leki = [
  ('lewotyroksyna', '75 µg'),
  ('insulina', '100 j./ml'),
  ('metformina', '500 mg'),
  ('salbutamol', '100 µg'),
  ('furosemid', '40 mg'),
  ('bisoprolol', '5 mg'),
  ('warfaryna', '3 mg'),
  ('lewetyracetam', '500 mg'),
];

final _dzien0 = DateTime(2026, 12, 7); // poniedziałek
const _dniSymulacji = 3;
const _krok = Duration(minutes: 5);
const _laptopAptek = 'laptop-aptek';

class Parametry {
  final int kurierzy;
  final int zgloszenia;
  final double nieobecnosc;
  final int ziarno;
  const Parametry({this.kurierzy = 60, this.zgloszenia = 40, this.nieobecnosc = 0.2, this.ziarno = 1});
}

class Miasto {
  final Map<String, PunktPrzekazania> punkty;
  final List<Zdarzenie> poczatkowe;
  final Map<String, List<PozycjaInwentarza>> inwentarz;
  final List<(DateTime, Zdarzenie, String)> zgloszenia; // (kiedy, ZLECENIE, hasło)
  final int rutyn;
  final Map<String, (int, int)> godziny; // dyżury: minuty od północy
  Miasto(this.punkty, this.poczatkowe, this.inwentarz, this.zgloszenia, this.rutyn, this.godziny);
}

const _odleglosc = Distance();
double _km(LatLng a, LatLng b) => _odleglosc(a, b) / 1000;

Miasto zbudujMiasto(Parametry p) {
  final los = Random(p.ziarno);
  final punkty = {
    for (final (id, nazwa, kat, lat, lng) in _punktyMiasta)
      id: PunktPrzekazania(id: id, name: nazwa, category: kat, address: nazwa, polozenie: LatLng(lat, lng)),
  };
  final ids = punkty.keys.toList();
  final apteki = [for (final pk in punkty.values) if (pk.category == 'apteka') pk.id];
  final zwykle = [for (final id in ids) if (!apteki.contains(id)) id];
  final zdarzenia = <Zdarzenie>[];

  // Dyżury: apteki 8–20, reszta losowo (start 7–10, koniec 17–22); jeden punkt zamknięty.
  final godzinyDyzurow = {
    for (final id in ids)
      if (id != _zamkniety)
        id: apteki.contains(id) ? (8 * 60, 20 * 60) : ((7 + los.nextInt(4)) * 60, (17 + los.nextInt(6)) * 60),
  };
  for (var d = 0; d < _dniSymulacji + 4; d++) {
    final dzien = _dzien0.add(Duration(days: d));
    for (final MapEntry(key: id, value: (od, doM)) in godzinyDyzurow.entries) {
      zdarzenia.add(Zdarzenie(
        id: 'dyzur-$id-$d',
        autor: 'dyzurny-$id',
        utworzono: dzien,
        wazneDo: dzien.add(const Duration(days: 1)),
        tresc: TrescDyzur(
            punktId: id, poczatek: dzien.add(Duration(minutes: od)), koniec: dzien.add(Duration(minutes: doM))),
      ));
    }
  }

  // Rutyny: każdy sąsiad ma dom i pracę 3–14 km dalej; część ma też sprawunki w południe.
  var rutyn = 0;
  int doPieciu(num m) => (m / 5).round() * 5;
  void rutyna(String kto, String imie, String cel, String z, String doP, int odjazd) {
    final czas = doPieciu(8 + 3.2 * _km(punkty[z]!.polozenie, punkty[doP]!.polozenie));
    zdarzenia.add(Zdarzenie(
      id: 'rutyna-$kto-${rutyn++}',
      autor: kto,
      utworzono: _dzien0,
      wazneDo: _dzien0.add(domyslnaWaznosc(TypZdarzenia.rutyna)),
      tresc: TrescRutyna(
          nazwa: '$imie, $cel', zPunktu: z, doPunktu: doP, dni: const [1, 2, 3, 4, 5, 6, 7], odjazd: odjazd, przyjazd: odjazd + czas),
    ));
  }

  for (var i = 0; i < p.kurierzy; i++) {
    final kto = 'sasiad-$i';
    final imie = _imiona[i % _imiona.length] + (i >= _imiona.length ? ' ${i ~/ _imiona.length + 1}' : '');
    final dom = ids[los.nextInt(ids.length)];
    final dalej = [for (final id in ids) if (id != dom && _km(punkty[dom]!.polozenie, punkty[id]!.polozenie) > 3 && _km(punkty[dom]!.polozenie, punkty[id]!.polozenie) < 14) id];
    if (dalej.isEmpty) continue;
    final praca = dalej[los.nextInt(dalej.length)];
    rutyna(kto, imie, 'do pracy', dom, praca, doPieciu(6 * 60 + 30 + los.nextInt(180)));
    rutyna(kto, imie, 'do domu', praca, dom, doPieciu(15 * 60 + los.nextInt(240)));
    if (los.nextDouble() < 0.35) {
      final gdzie = ids.where((id) => id != praca).toList()[los.nextInt(ids.length - 1)];
      rutyna(kto, imie, 'sprawunki', praca, gdzie, doPieciu(11 * 60 + los.nextInt(180)));
    }
  }

  // Inwentarz: każda apteka ma 3–6 leków z listy, po 1–4 opakowania.
  final inwentarz = {
    for (final a in apteki)
      a: [
        for (final (lek, dawka) in (List.of(_leki)..shuffle(los)).take(3 + los.nextInt(4)))
          PozycjaInwentarza(idLeku: lek, dawka: dawka, ilosc: 1 + los.nextInt(4)),
      ],
  };

  // Zgłoszenia pierwszego dnia, 7:00–19:00, do punktu przy domu.
  final zgloszenia = <(DateTime, Zdarzenie, String)>[];
  for (var i = 0; i < p.zgloszenia; i++) {
    final kiedy = _dzien0.add(Duration(minutes: 7 * 60 + los.nextInt(12 * 60)));
    final (lek, dawka) = _leki[los.nextInt(_leki.length)];
    final cel = zwykle[los.nextInt(zwykle.length)];
    final haslo = (1000 + los.nextInt(9000)).toString();
    final c = punkty[cel]!.polozenie;
    zgloszenia.add((
      kiedy,
      Zdarzenie.nowe(
        autor: 'zglaszajacy-$i',
        teraz: kiedy,
        tresc: TrescZlecenie(
          kategoria: Kategoria.leki,
          nazwa: '$lek $dawka',
          dom: LatLng(c.latitude + (los.nextDouble() - 0.5) / 200, c.longitude + (los.nextDouble() - 0.5) / 200),
          punktDocelowy: cel,
          idLeku: lek,
          dawka: dawka,
          wImieniu: los.nextBool(),
          skrotHasla: skrotHaslaOdbioru(haslo),
        ),
      ),
      haslo,
    ));
  }
  zgloszenia.sort((a, b) => a.$1.compareTo(b.$1));
  return Miasto(punkty, zdarzenia, inwentarz, zgloszenia, rutyn, godzinyDyzurow);
}

const _imiona = [
  'Anna', 'Bartek', 'Celina', 'Darek', 'Ewa', 'Filip', 'Gosia', 'Henryk', 'Iza', 'Janek', //
  'Kasia', 'Leszek', 'Magda', 'Norbert', 'Ola', 'Piotr', 'Renata', 'Staszek', 'Tamara', 'Urszula',
  'Wojtek', 'Zosia', 'Marek', 'Tomek', 'Basia', 'Kuba', 'Natalia', 'Paweł', 'Julia', 'Igor',
];

// ---------------------------------------------------------------------------
// Symulacja
// ---------------------------------------------------------------------------

class Wynik {
  final Miasto miasto;
  final List<Zdarzenie> zdarzenia;
  final Map<String, DateTime> zgloszono = {};
  final Map<String, DateTime> gotowosc = {};
  final Map<String, DateTime> nadano = {};
  final Map<String, DateTime> wPunkcieDocelowym = {};
  final Map<String, DateTime> odebrano = {};
  final Map<String, int> odcinki = {};
  final Map<String, String> haslo = {};
  final Set<String> bezTrasyKiedys = {};
  int zapasowyPrzejal = 0;
  int nieprzyszli = 0;
  int nieDamRady = 0;
  int wycofaniaAptek = 0;
  int odjechalPrzedPaczka = 0;
  final Map<String, int> kursyKuriera = {};
  final Map<String, int> ruchWPunkcie = {};
  Duration czasLiczenia = Duration.zero;
  /// Ruchy do wizualizacji: t = minuty od północy pierwszego dnia, z = numer zgłoszenia.
  final List<Map<String, Object?>> ruchy = [];
  final Map<String, int> nr = {};
  Wynik(this.miasto, this.zdarzenia);
}

Wynik symuluj(Parametry p, {int dziennik = 0}) {
  final stoper = Stopwatch()..start();
  final m = zbudujMiasto(p);
  final los = Random(p.ziarno * 7919);
  final z = <Zdarzenie>[...m.poczatkowe];
  final w = Wynik(m, z);
  const planer = PlanerCsa(dni: _dniSymulacji);
  final rutyny = rutynyPoId(z);
  var wpisow = 0;
  void log(DateTime t, String s) {
    if (wpisow++ < dziennik) stdout.writeln('  ${_zolty('${_dzienTyg(t)} ${_hhmm(t)}')}  $s');
  }

  String n(String id) => m.punkty[id]!.name;
  void zapis(DateTime t, String typ, String id, [Map<String, Object?> x = const {}]) =>
      w.ruchy.add({'t': t.difference(_dzien0).inMinutes, 'typ': typ, 'z': w.nr[id], ...x});
  String imie(OdcinekPlanu o) => o.rutyna.nazwa.split(',').first;
  // Ile zdarzeń zapisał symulator dla zgłoszenia: zmiana unieważnia zapamiętany przydział.
  final liczba = <String, int>{};
  final kontrola = <String, (int, DateTime)>{};
  var zmiana = true;
  void dodaj(String autor, DateTime t, Tresc tr, String idZgl) {
    z.add(Zdarzenie.nowe(autor: autor, tresc: tr, idZgloszenia: idZgl, teraz: t));
    liczba.update(idZgl, (x) => x + 1, ifAbsent: () => 1);
  }

  // Czy kurier zjawi się na danym kursie danego dnia: losowane raz.
  final zjawiSie = <(String, DateTime), bool>{};
  bool przyjdzie(OdcinekPlanu o) => zjawiSie.putIfAbsent((o.idKursu, o.dzien), () => los.nextDouble() >= p.nieobecnosc);
  final rezygnowal = <(String, DateTime, String)>{};
  final sprawdzone = <(String, DateTime, String)>{};
  final odbiorO = <String, DateTime>{};
  var nrPaczki = 0;
  var doZgloszenia = 0;

  final koniec = _dzien0.add(const Duration(days: _dniSymulacji));
  for (var t = _dzien0.add(const Duration(hours: 6)); t.isBefore(koniec); t = t.add(_krok)) {
    // 1. Nowe zgłoszenia.
    while (doZgloszenia < m.zgloszenia.length && !m.zgloszenia[doZgloszenia].$1.isAfter(t)) {
      final (kiedy, zl, haslo) = m.zgloszenia[doZgloszenia++];
      z.add(zl);
      w.zgloszono[zl.id] = kiedy;
      w.haslo[zl.id] = haslo;
      final tr = zl.tresc as TrescZlecenie;
      w.nr[zl.id] = w.nr.length;
      zapis(kiedy, 'zgloszenie', zl.id, {'p': tr.punktDocelowy, 'lek': tr.nazwa});
      log(kiedy, 'Zgłoszenie: ${tr.nazwa} do ${n(tr.punktDocelowy!)}');
      zmiana = true;
    }

    // 2. Automat aptek (gotowości i wycofania): po zmianach i co godzinę, bo to najdroższy krok.
    final krokAutomatu = zmiana || t.minute == 0;
    zmiana = false;
    for (final nz in !krokAutomatu ? const <NoweZdarzenieApteki>[] : krokApteki(zdarzenia: z, ja: _laptopAptek, inwentarz: m.inwentarz, punkty: m.punkty, planer: planer, teraz: t)) {
      z.add(Zdarzenie.nowe(autor: _laptopAptek, tresc: nz.tresc, idZgloszenia: nz.idZgloszenia, teraz: t));
      if (nz.tresc case TrescOferta(:final punktId)) {
        w.gotowosc.putIfAbsent(nz.idZgloszenia, () => t);
        zapis(t, 'gotowosc', nz.idZgloszenia, {'p': punktId});
      }
      if (nz.tresc is TrescRezygnacja) w.wycofaniaAptek++;
    }

    // 3. Farmaceuci: „Spakuj” → nadają od razu.
    for (final zad in zadaniaFarmaceuty(zdarzenia: z, ja: _laptopAptek, apteki: m.inwentarz.keys.toSet(), punkty: m.punkty, teraz: t)) {
      if (zad.stan is! Spakuj) continue;
      final kod = '${zad.aptekaId}-${(++nrPaczki).toString().padLeft(3, '0')}';
      dodaj('dyzurny-${zad.aptekaId}', t, nadaj(zad, kod), zad.gotowosc.idZgloszenia!);
      w.nadano[zad.gotowosc.idZgloszenia!] = t;
      zmiana = true;
      zapis(t, 'nadane', zad.gotowosc.idZgloszenia!, {'p': zad.aptekaId, 'kod': kod});
      log(t, 'Apteka ${n(zad.aptekaId)} nadaje ${_b(kod)} (${zad.tresc.nazwa})');
    }

    // 4. Paczki w drodze i w punktach.
    final otwarte = otwarteZgloszenia(z);
    for (final MapEntry(key: id, value: zl) in otwarte.entries) {
      final stan = stanPaczki(z, id);
      switch (stan) {
        case PaczkaUKuriera(:final idKursu, :final od, :final kodPaczki):
          final r = rutyny[idKursu]!;
          final przyjazd = DateTime(od.year, od.month, od.day).add(Duration(minutes: r.przyjazd));
          if (przyjazd.isAfter(t)) break;
          final wynik = przyjmij(z, punktId: r.doPunktu, kod: kodPaczki) as PrzyjmijPaczke;
          dodaj('dyzurny-${r.doPunktu}', przyjazd, wynik.tresc, id);
          w.ruchWPunkcie.update(r.doPunktu, (x) => x + 1, ifAbsent: () => 1);
          zapis(przyjazd, 'przyjazd', id, {'p': r.doPunktu, 'cel': wynik.toPunktDocelowy});
          if (wynik.toPunktDocelowy) {
            w.wPunkcieDocelowym[id] = przyjazd;
            odbiorO[id] = przyjazd.add(Duration(minutes: 15 + los.nextInt(150)));
            log(przyjazd, '$kodPaczki ${_zielony('gotowa do odbioru')} w ${n(r.doPunktu)}');
          }
        case PaczkaWPunkcie(:final punktId, :final kodPaczki) when punktId == zl.punktDocelowy:
          if (odbiorO[id]!.isAfter(t) || !otwartePunkty(z, t).containsKey(punktId)) break;
          final wynik = odbior(z, punktId: punktId, kod: kodPaczki, haslo: w.haslo[id]!) as WydajOdbiorcy;
          dodaj('dyzurny-$punktId', t, wynik.tresc, id);
          w.odebrano[id] = t;
          zapis(t, 'odebrane', id, {'p': punktId});
          log(t, '$kodPaczki odebrana na hasło w ${n(punktId)}');
        case PaczkaWPunkcie(:final punktId, :final kodPaczki, od: final dotarla):
          final c = kontrola[id];
          if (c != null && c.$1 == (liczba[id] ?? 0) && t.isBefore(c.$2)) break;
          for (var proba = 0; proba < 3; proba++) {
            final przydzial = glownyIRezerwowy(z, id, teraz: t, planer: planer);
            if (przydzial == null || przydzial.glowny == null) {
              if (w.bezTrasyKiedys.add(id)) zapis(t, 'beztrasy', id, {'p': punktId});
              kontrola[id] = (liczba[id] ?? 0, t.add(const Duration(hours: 1)));
              break;
            }
            final g = przydzial.glowny!;
            // Kurier, który nie przyjdzie, czasem uprzedza („Nie dam rady”) i trasa liczy się od nowa.
            final kluczG = (g.idKursu, g.dzien, id);
            if (!przyjdzie(g) && !rezygnowal.contains(kluczG) && los.nextBool()) {
              rezygnowal.add(kluczG);
              dodaj(g.rutyna.autor, t, TrescRezygnacja(idKursu: g.idKursu, dzien: g.dzien), id);
              w.nieDamRady++;
              zapis(t, 'niedamrady', id, {'p': punktId, 'kto': imie(g)});
              log(t, '${g.rutyna.nazwa.split(',').first}: „Nie dam rady” ($kodPaczki), trasa liczy się od nowa');
              continue;
            }
            for (final (o, zapas) in [(g, false), if (przydzial.rezerwowy != null) (przydzial.rezerwowy!, true)]) {
              if (o.odjazd.isAfter(t)) continue;
              final klucz = (o.idKursu, o.dzien, id);
              if (sprawdzone.contains(klucz)) continue;
              sprawdzone.add(klucz);
              // Bezpiecznik: kurier, który odjechał, zanim paczka dotarła, jej nie bierze
              // (aplikacja już takiego nie wskazuje, więc licznik powinien być zerem).
              if (o.odjazd.isBefore(dotarla)) {
                w.odjechalPrzedPaczka++;
                continue;
              }
              if (!przyjdzie(o)) {
                w.nieprzyszli++;
                zapis(o.odjazd, 'nieobecny', id, {'p': punktId, 'kto': imie(o)});
                log(o.odjazd, _szary('${o.rutyna.nazwa.split(',').first} nie przychodzi do ${n(punktId)}'));
                continue;
              }
              dodaj('dyzurny-$punktId', o.odjazd, TrescOdebrane(punktId: punktId, kodPaczki: kodPaczki, idKursu: o.idKursu), id);
              w.odcinki.update(id, (x) => x + 1, ifAbsent: () => 1);
              w.kursyKuriera.update(o.rutyna.autor, (x) => x + 1, ifAbsent: () => 1);
              w.ruchWPunkcie.update(punktId, (x) => x + 1, ifAbsent: () => 1);
              if (zapas) w.zapasowyPrzejal++;
              zapis(o.odjazd, 'odjazd', id,
                  {'p': punktId, 'do': o.doPunktu, 'przyjazd': o.przyjazd.difference(_dzien0).inMinutes, 'kto': imie(o), 'zapas': zapas});
              log(o.odjazd,
                  '$kodPaczki: ${n(punktId)} → ${n(o.doPunktu)} z ${o.rutyna.nazwa.split(',').first}${zapas ? _zolty(' (zapasowy)') : ''}');
              break;
            }
            // Nikt nie wziął: następna kontrola przy najbliższym odjeździe albo gdy główny przestanie być główny.
            final pozniej = [
              for (final o in [g, if (przydzial.rezerwowy != null) przydzial.rezerwowy!])
                if (o.odjazd.isAfter(t)) o.odjazd,
            ]..sort();
            kontrola[id] = (liczba[id] ?? 0, pozniej.firstOrNull ?? g.odjazd.add(tolerancjaSpoznienia + _krok));
            break;
          }
        case PaczkaNieNadana():
        case PaczkaDostarczona():
          break;
      }
    }
  }
  w.czasLiczenia = stoper.elapsed;
  return w;
}

String _dzienTyg(DateTime t) => const ['pon', 'wt', 'śr', 'czw', 'pt', 'sob', 'nd'][t.weekday - 1];

// ---------------------------------------------------------------------------
// Raport
// ---------------------------------------------------------------------------

Duration? _mediana(List<Duration> l) {
  if (l.isEmpty) return null;
  l.sort();
  return l[l.length ~/ 2];
}

void raport(Wynik w, Parametry p) {
  final m = w.miasto;
  final ids = w.zgloszono.keys.toList();
  final czasy = [for (final id in w.wPunkcieDocelowym.keys) w.wPunkcieDocelowym[id]!.difference(w.zgloszono[id]!)];
  final brakGotowosci = ids.where((id) => !w.gotowosc.containsKey(id)).toList();

  _naglowek('Podsumowanie');
  final wiersze = [
    ('Zgłoszeń', '${ids.length}'),
    ('Apteka zgłosiła gotowość', '${w.gotowosc.length}  (${_proc(w.gotowosc.length, ids.length)})'),
    ('Nadane w aptece', '${w.nadano.length}'),
    ('Dotarło do punktu przy domu', _zielony('${w.wPunkcieDocelowym.length}  (${_proc(w.wPunkcieDocelowym.length, ids.length)})')),
    ('Odebrane na hasło', '${w.odebrano.length}'),
    ('W drodze na koniec symulacji', '${w.nadano.length - w.wPunkcieDocelowym.length}'),
    ('Bez apteki (brak leku lub trasy)', _czerwony('${brakGotowosci.length}')),
    ('Czas do odbioru: mediana', czasy.isEmpty ? '–' : _godz(_mediana(czasy)!)),
    ('Czas do odbioru: najszybciej / najdłużej',
        czasy.isEmpty ? '–' : '${_godz(czasy.reduce((a, b) => a < b ? a : b))} / ${_godz(czasy.reduce((a, b) => a > b ? a : b))}'),
    ('Odcinków sztafety na paczkę (średnio)',
        w.odcinki.isEmpty ? '–' : (w.odcinki.values.reduce((a, b) => a + b) / w.odcinki.length).toStringAsFixed(1)),
    ('Kurier nie przyszedł bez słowa', '${w.nieprzyszli}'),
    ('…z tego paczkę od razu wziął zapasowy', '${w.zapasowyPrzejal}'),
    ('„Nie dam rady” (trasa liczona od nowa)', '${w.nieDamRady}'),
    ('Gotowości wycofane (nadała inna apteka)', '${w.wycofaniaAptek}'),
    ('Wskazany kurier odjechał przed paczką', '${w.odjechalPrzedPaczka}'),
    ('Sąsiadów, którzy coś przewieźli', '${w.kursyKuriera.length} z ${p.kurierzy}'),
    ('Najwięcej kursów jednej osoby', w.kursyKuriera.isEmpty ? '–' : '${w.kursyKuriera.values.reduce(max)}'),
    ('Zdarzeń w bazie (do synchronizacji)', '${w.zdarzenia.length}'),
  ];
  for (final (k, v) in wiersze) {
    stdout.writeln('  ${k.padRight(42)} $v');
  }

  if (czasy.isNotEmpty) {
    _naglowek('Ile czekano na lek (od zgłoszenia do punktu przy domu)');
    final przedzialy = [(0, 4), (4, 8), (8, 12), (12, 24), (24, 36), (36, 72)];
    final najw = przedzialy.map((pr) => czasy.where((c) => c.inHours >= pr.$1 && c.inHours < pr.$2).length).reduce(max);
    for (final (od, doH) in przedzialy) {
      final ile = czasy.where((c) => c.inHours >= od && c.inHours < doH).length;
      final pasek = '█' * (najw == 0 ? 0 : (ile * 40 / najw).round());
      stdout.writeln('  ${'$od–$doH h'.padLeft(7)}  ${_zielony(pasek)} $ile');
    }
  }

  if (brakGotowosci.isNotEmpty) {
    _naglowek('Bez apteki: dlaczego');
    final powody = <String, int>{};
    for (final id in brakGotowosci) {
      final zl = otwarteZgloszenia(w.zdarzenia)[id] ?? w.zdarzenia.firstWhere((e) => e.id == id).tresc as TrescZlecenie;
      final maLek = m.inwentarz.values.any((inw) => inw.any((x) => x.idLeku == zl.idLeku && x.dawka == zl.dawka));
      final powod = zl.punktDocelowy == _zamkniety
          ? 'punkt docelowy bez dyżurów (${m.punkty[_zamkniety]!.name})'
          : !maLek
              ? 'żadna apteka nie ma tego leku'
              : 'lek się skończył albo brak trasy z apteki';
      powody.update(powod, (x) => x + 1, ifAbsent: () => 1);
    }
    for (final MapEntry(key: k, value: v) in powody.entries) {
      stdout.writeln('  ${_czerwony('$v ×')} $k');
    }
    stdout.writeln(_szary('  Zgłaszający widzi wtedy po godzinie: „Nie czekaj: najbliższa apteka to …”.'));
  }

  _naglowek('Najbardziej ruchliwe punkty (wydania i przyjęcia)');
  final ruch = w.ruchWPunkcie.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  for (final e in ruch.take(6)) {
    stdout.writeln('  ${m.punkty[e.key]!.name.padRight(34)} ${'▪' * e.value} ${e.value}');
  }

  // Przykładowa oś czasu: zgłoszenie z najdłuższą sztafetą.
  if (w.odcinki.isNotEmpty) {
    final id = (w.odcinki.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
    final os = osCzasu(zdarzenia: w.zdarzenia, idZgloszenia: id, punkty: m.punkty, planer: const PlanerCsa(), teraz: _dzien0.add(const Duration(days: _dniSymulacji)));
    _naglowek('Oś czasu zgłaszającego: najdłuższa sztafeta (${w.odcinki[id]} odcinków)');
    for (final e in os.etapy) {
      stdout.writeln('  ${_dzienTyg(e.kiedy)} ${_hhmm(e.kiedy)}  ${e.opis}');
    }
  }
}

// ---------------------------------------------------------------------------
// Start
// ---------------------------------------------------------------------------

void main(List<String> args) {
  String? arg(String nazwa) {
    final i = args.indexOf('--$nazwa');
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final ziarna = int.tryParse(arg('ziarna') ?? '') ?? 1;
  if (args.contains('--skan') && arg('eksport') == null) {
    _skan(int.tryParse(arg('zgloszenia') ?? '') ?? 40, ziarna);
    return;
  }

  final p = Parametry(
    kurierzy: int.tryParse(arg('kurierzy') ?? '') ?? 60,
    zgloszenia: int.tryParse(arg('zgloszenia') ?? '') ?? 40,
    nieobecnosc: double.tryParse(arg('nieobecnosc') ?? '') ?? 0.2,
    ziarno: int.tryParse(arg('ziarno') ?? '') ?? 1,
  );
  final m = zbudujMiasto(p);
  stdout.writeln(_b('Symulacja miasta: pomoc sąsiedzka w hipotetycznym kryzysie'));
  stdout.writeln(_szary('Prawdziwa logika aplikacji (automat aptek, CSA, sztafeta, punkty), ludzie odgrywani losowo.'));
  _naglowek('Założenia');
  stdout.writeln('  ${m.punkty.length} punktów przekazania, w tym ${m.inwentarz.length} aptek; '
      '${m.punkty[_zamkniety]!.name} bez dyżurów');
  stdout.writeln('  ${p.kurierzy} sąsiadów z ${m.rutyn} rutynami (dom → praca → dom, czasem sprawunki), codziennie');
  stdout.writeln('  ${p.zgloszenia} zgłoszeń w poniedziałek 7:00–19:00, $_dniSymulacji dni symulacji, krok zegara ${_krok.inMinutes} min');
  stdout.writeln('  ${(p.nieobecnosc * 100).round()}% kursów: kurier się nie zjawia (połowa uprzedza „Nie dam rady”)');
  stdout.writeln('  Inwentarz: ${[for (final MapEntry(key: a, value: inw) in m.inwentarz.entries) '${m.punkty[a]!.name.split('– ').last} ${inw.length} leków'].join(', ')}');

  _naglowek('Dziennik (pierwsze godziny)');
  final w = symuluj(p, dziennik: int.tryParse(arg('dziennik') ?? '') ?? 40);
  raport(w, p);
  stdout.writeln();
  stdout.writeln(_szary('Policzone w ${w.czasLiczenia.inMilliseconds} ms. Inne miasto: --ziarno N; więcej ludzi: --kurierzy N; porównanie: --skan.'));

  if (arg('eksport') case final plik?) {
    final skan = args.contains('--skan') ? _skan(p.zgloszenia, ziarna) : const <Map<String, Object?>>[];
    _eksport(w, p, skan, plik);
  }
}

/// Zapisuje stronę z wizualizacją: szablon `tool/wizualizacja/szablon.html` z wklejonymi danymi.
void _eksport(Wynik w, Parametry p, List<Map<String, Object?>> skan, String plik) {
  final m = w.miasto;
  final czasy = [for (final id in w.wPunkcieDocelowym.keys) w.wPunkcieDocelowym[id]!.difference(w.zgloszono[id]!).inMinutes];
  final dane = {
    'parametry': {'kurierzy': p.kurierzy, 'zgloszenia': p.zgloszenia, 'nieobecnosc': p.nieobecnosc, 'dni': _dniSymulacji, 'rutyn': m.rutyn},
    'punkty': [
      for (final pk in m.punkty.values)
        {
          'id': pk.id,
          'nazwa': pk.name,
          'apteka': pk.category == 'apteka',
          'lat': pk.polozenie.latitude,
          'lng': pk.polozenie.longitude,
          'od': m.godziny[pk.id]?.$1,
          'do': m.godziny[pk.id]?.$2,
        },
    ],
    'ruchy': w.ruchy..sort((a, b) => (a['t'] as int).compareTo(b['t'] as int)),
    'podsumowanie': {
      'zgloszen': w.zgloszono.length,
      'gotowosc': w.gotowosc.length,
      'dotarlo': w.wPunkcieDocelowym.length,
      'odebrano': w.odebrano.length,
      'nieprzyszli': w.nieprzyszli,
      'zapasowy': w.zapasowyPrzejal,
      'nieDamRady': w.nieDamRady,
      'sasiadowWozilo': w.kursyKuriera.length,
      'odcinkowSrednio': w.odcinki.isEmpty ? 0 : w.odcinki.values.reduce((a, b) => a + b) / w.odcinki.length,
    },
    'czasy': czasy,
    'skan': skan,
  };
  final json = jsonEncode(dane);
  File('$plik.json').writeAsStringSync(json);
  final szablon = File.fromUri(Platform.script.resolve('wizualizacja/szablon.html'));
  if (szablon.existsSync()) {
    File(plik).writeAsStringSync(szablon.readAsStringSync().replaceFirst('/*DANE*/null', json));
    stdout.writeln(_zielony('Zapisano wizualizację: $plik'));
  }
}

List<Map<String, Object?>> _skan(int zgloszen, int ziarna) {
  stdout.writeln(_b('Porównanie: ilu sąsiadów z rutynami i ilu nie przychodzi'));
  stdout.writeln(_szary('$zgloszen zgłoszeń, $_dniSymulacji dni, średnia z $ziarna miast. W komórce: dotarło do punktu przy domu / mediana czasu.'));
  const nieobecnosci = [0.0, 0.2, 0.4];
  final wiersze = <Map<String, Object?>>[];
  stdout.writeln();
  stdout.writeln('  ${'sąsiadów'.padRight(10)}${[for (final n in nieobecnosci) 'nie przychodzi ${(n * 100).round()}%'.padRight(24)].join()}');
  for (final k in [15, 30, 60, 120]) {
    final komorki = <String>[];
    for (final n in nieobecnosci) {
      var dotarlo = 0.0;
      final mediany = <int>[];
      for (var ziarno = 1; ziarno <= ziarna; ziarno++) {
        final w = symuluj(Parametry(kurierzy: k, zgloszenia: zgloszen, nieobecnosc: n, ziarno: ziarno));
        dotarlo += w.wPunkcieDocelowym.length / w.zgloszono.length / ziarna;
        final med = _mediana([for (final id in w.wPunkcieDocelowym.keys) w.wPunkcieDocelowym[id]!.difference(w.zgloszono[id]!)]);
        if (med != null) mediany.add(med.inMinutes);
      }
      final med = mediany.isEmpty ? null : mediany.reduce((a, b) => a + b) ~/ mediany.length;
      wiersze.add({'kurierzy': k, 'nieobecnosc': n, 'dotarlo': dotarlo, 'mediana': med});
      komorki.add('${'${(dotarlo * 100).round()}%'.padLeft(4)} / ${med == null ? '–' : _godz(Duration(minutes: med))}'.padRight(24));
    }
    stdout.writeln('  ${'$k'.padRight(10)}${komorki.join()}');
  }
  stdout.writeln();
  stdout.writeln(_szary('Część zgłoszeń nie ma szans z definicji: lek, którego żadna apteka nie ma, albo punkt bez dyżurów.'));
  return wiersze;
}
