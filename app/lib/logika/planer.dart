// WSPÓLNY KONTRAKT (osoba B → osoba A).
//
// Planer wyznacza trasę paczki między punktami przekazania po rutynach ludzi
// (CSA: najwcześniejsze dotarcie z przesiadkami). Pełny plan służy do szacunku
// czasu dostawy; wiążący jest tylko najbliższy odcinek, a w każdym punkcie
// liczymy od nowa (finalny_plan.md, rozdział 5).

import '../dane/model.dart';

/// Czy kurs (rutyna danego dnia) ma być pominięty, np. kurier kliknął
/// „Nie dam rady” albo szukamy kursu rezerwowego bez kursu głównego.
typedef WykluczKurs = bool Function(Rutyna rutyna, DateTime dzien);

/// Wyznacza trasę paczki. Implementacje: `PlanerCsa` (z przesiadkami)
/// i atrapa `PlanerBezPrzesiadek`.
abstract class Planer {
  /// Null, gdy trasy nie ma (np. żadna rutyna nie prowadzi do celu)
  /// albo gdy `zPunktu == doPunktu`.
  ///
  /// `od`: najwcześniejszy odjazd pierwszego odcinka. Sztafeta podaje tu
  /// „teraz − 30 min” (tolerancja na spóźnienie kuriera).
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
    WykluczKurs? wyklucz,
  });
}

class OdcinekPlanu {
  final Rutyna rutyna;
  final DateTime odjazd;
  final DateTime przyjazd;

  const OdcinekPlanu({required this.rutyna, required this.odjazd, required this.przyjazd});

  String get zPunktu => rutyna.zPunktu;
  String get doPunktu => rutyna.doPunktu;

  /// ID kursu = ID rutyny; kurs to (ID rutyny, dzień).
  String get idKursu => rutyna.id;

  /// Dzień kursu: północ dnia odjazdu.
  DateTime get dzien => DateTime(odjazd.year, odjazd.month, odjazd.day);

  /// Ten sam kurs: ta sama rutyna tego samego dnia.
  bool tenSamKurs(String idRutyny, DateTime innyDzien) =>
      idRutyny == rutyna.id && _tenSamDzien(dzien, innyDzien);

  @override
  String toString() => 'Odcinek(${rutyna.id} $zPunktu→$doPunktu $odjazd)';
}

class PlanTrasy {
  /// Co najmniej jeden odcinek.
  final List<OdcinekPlanu> odcinki;

  PlanTrasy(this.odcinki) : assert(odcinki.isNotEmpty);

  /// Jedyny wiążący odcinek: kto teraz bierze paczkę.
  OdcinekPlanu get najblizszy => odcinki.first;
  DateTime get szacowanyPrzyjazd => odcinki.last.przyjazd;
  int get przesiadki => odcinki.length - 1;
}

bool _tenSamDzien(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Kursy (wystąpienia rutyn) w oknie `dni` od dnia `od`, z odjazdem nie
/// wcześniej niż `od`. Przyjazd przed odjazdem = przyjazd następnego dnia.
List<OdcinekPlanu> kursyOd(List<Rutyna> rutyny, DateTime od, {int dni = 7}) {
  final kursy = <OdcinekPlanu>[];
  for (var d = 0; d <= dni; d++) {
    final dzien = DateTime(od.year, od.month, od.day + d);
    for (final r in rutyny) {
      if (r.zPunktu == r.doPunktu || !r.jezdziW(dzien)) continue;
      final odjazd = r.odjazdW(dzien);
      if (odjazd.isBefore(od)) continue;
      var przyjazd = r.przyjazdW(dzien);
      if (przyjazd.isBefore(odjazd)) przyjazd = przyjazd.add(const Duration(days: 1));
      kursy.add(OdcinekPlanu(rutyna: r, odjazd: odjazd, przyjazd: przyjazd));
    }
  }
  return kursy;
}

/// Planer CSA (Connection Scan Algorithm) na kursach z rutyn.
///
/// Reguły (finalny_plan.md, rozdział 5):
/// - kurs jest dopuszczalny, gdy w chwili odjazdu jego punkt startowy ma dyżur,
///   a w chwili przyjazdu ma go punkt końcowy (paczkę wydaje i przyjmuje dyżurny),
/// - przesiadka w punkcie: następny kurs odjeżdża nie wcześniej niż przyjechał
///   poprzedni (między dyżurami paczka leży w zamykanym miejscu punktu),
/// - kolejność tras: wcześniejszy przyjazd do celu, mniej przesiadek,
///   wcześniejszy odjazd, mniejsze ID kursu. Telefony z tymi samymi zdarzeniami
///   wybiorą tę samą trasę.
///
/// Liczy od tyłu: dla każdego kursu najlepsza trasa do celu zaczynająca się
/// od niego. Kursów jest mało (rutyny × 8 dni), więc O(n²) wystarcza.
class PlanerCsa implements Planer {
  const PlanerCsa({this.dni = 7});

  /// Ile dni do przodu szukać.
  final int dni;

  @override
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
    WykluczKurs? wyklucz,
  }) {
    if (zPunktu == doPunktu) return null;

    bool otwarty(String punkt, DateTime t) => dyzury.any((d) => d.punktId == punkt && d.trwaW(t));

    final kursy = [
      for (final k in kursyOd(rutyny, od, dni: dni))
        if (!(wyklucz?.call(k.rutyna, k.dzien) ?? false) &&
            k.zPunktu != doPunktu &&
            otwarty(k.zPunktu, k.odjazd) &&
            otwarty(k.doPunktu, k.przyjazd))
          k,
    ]
      // Od najpóźniejszego odjazdu: ogon trasy jest policzony, zanim będzie potrzebny.
      ..sort((a, b) {
        final c = b.odjazd.compareTo(a.odjazd);
        return c != 0 ? c : _kluczKursu(a).compareTo(_kluczKursu(b));
      });

    // Najlepsza trasa zaczynająca się od danego kursu (indeks w `kursy`).
    final najlepsza = List<_Trasa?>.filled(kursy.length, null);
    for (var i = 0; i < kursy.length; i++) {
      final k = kursy[i];
      if (k.doPunktu == doPunktu) {
        najlepsza[i] = _Trasa(przyjazd: k.przyjazd, odcinki: 1, nastepny: null);
        continue;
      }
      _Trasa? wynik;
      int? zNastepnym;
      // Kandydaci na następny odcinek odjeżdżają później, więc mają mniejsze indeksy.
      for (var j = 0; j < i; j++) {
        final n = kursy[j];
        final ogon = najlepsza[j];
        if (ogon == null || n.zPunktu != k.doPunktu || n.odjazd.isBefore(k.przyjazd)) continue;
        if (zNastepnym == null || _lepsza(ogon, n, najlepsza[zNastepnym]!, kursy[zNastepnym])) {
          zNastepnym = j;
          wynik = _Trasa(przyjazd: ogon.przyjazd, odcinki: ogon.odcinki + 1, nastepny: j);
        }
      }
      najlepsza[i] = wynik;
    }

    int? start;
    for (var i = 0; i < kursy.length; i++) {
      if (kursy[i].zPunktu != zPunktu || najlepsza[i] == null) continue;
      if (start == null || _lepsza(najlepsza[i]!, kursy[i], najlepsza[start]!, kursy[start])) start = i;
    }
    if (start == null) return null;

    final odcinki = <OdcinekPlanu>[];
    int? i = start;
    while (i != null) {
      odcinki.add(kursy[i]);
      i = najlepsza[i]!.nastepny;
    }
    return PlanTrasy(odcinki);
  }
}

class _Trasa {
  final DateTime przyjazd;
  final int odcinki;
  final int? nastepny;

  const _Trasa({required this.przyjazd, required this.odcinki, required this.nastepny});
}

String _kluczKursu(OdcinekPlanu k) => '${k.rutyna.id}@${k.odjazd.toIso8601String()}';

/// Czy trasa `a` zaczynająca się kursem `ka` jest lepsza niż `b` z kursem `kb`.
bool _lepsza(_Trasa a, OdcinekPlanu ka, _Trasa b, OdcinekPlanu kb) {
  var c = a.przyjazd.compareTo(b.przyjazd);
  if (c != 0) return c < 0;
  c = a.odcinki.compareTo(b.odcinki);
  if (c != 0) return c < 0;
  c = ka.odjazd.compareTo(kb.odjazd);
  if (c != 0) return c < 0;
  return _kluczKursu(ka).compareTo(_kluczKursu(kb)) < 0;
}

/// Atrapa z pierwszych godzin: szuka jednej rutyny prosto z A do B,
/// najbliższej w czasie, w ciągu 7 dni. Bez przesiadek i bez sprawdzania dyżurów.
/// Zostaje jako plan awaryjny, gdyby CSA zawiódł na demo.
class PlanerBezPrzesiadek implements Planer {
  const PlanerBezPrzesiadek();

  @override
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
    WykluczKurs? wyklucz,
  }) {
    final pasujace = rutyny.where((r) => r.zPunktu == zPunktu && r.doPunktu == doPunktu);
    for (var d = 0; d < 7; d++) {
      final dzien = DateTime(od.year, od.month, od.day + d);
      OdcinekPlanu? najlepszy;
      for (final r in pasujace) {
        if (!r.jezdziW(dzien)) continue;
        if (wyklucz?.call(r, dzien) ?? false) continue;
        final odjazd = r.odjazdW(dzien);
        if (odjazd.isBefore(od)) continue;
        final przyjazd = r.przyjazdW(dzien);
        if (najlepszy == null || przyjazd.isBefore(najlepszy.przyjazd)) {
          najlepszy = OdcinekPlanu(rutyna: r, odjazd: odjazd, przyjazd: przyjazd);
        }
      }
      if (najlepszy != null) return PlanTrasy([najlepszy]);
    }
    return null;
  }
}
