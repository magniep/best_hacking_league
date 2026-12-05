// WSPÓLNY KONTRAKT (osoba 4 → osoba 2).
//
// Planer wyznacza trasę paczki między punktami przekazania po rutynach ludzi
// (CSA: najwcześniejsze dotarcie z przesiadkami). Przesiadka jest możliwa tylko
// w punkcie, w którym trwa dyżur. Pełny plan służy do szacunku czasu dostawy;
// wiążący jest tylko najbliższy odcinek, a w każdym punkcie liczymy od nowa.

import '../dane/model.dart';

abstract class Planer {
  /// Null, gdy trasy nie ma (np. żadna rutyna nie prowadzi do celu).
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
  });
}

class OdcinekPlanu {
  final Rutyna rutyna;
  final DateTime odjazd;
  final DateTime przyjazd;

  const OdcinekPlanu({required this.rutyna, required this.odjazd, required this.przyjazd});

  String get zPunktu => rutyna.zPunktu;
  String get doPunktu => rutyna.doPunktu;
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

/// Atrapa do czasu prawdziwego CSA: szuka jednej rutyny prosto z A do B,
/// najbliższej w czasie, w ciągu 7 dni. Bez przesiadek i bez sprawdzania dyżurów.
class PlanerBezPrzesiadek implements Planer {
  const PlanerBezPrzesiadek();

  @override
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
  }) {
    final pasujace = rutyny.where((r) => r.zPunktu == zPunktu && r.doPunktu == doPunktu);
    for (var d = 0; d < 7; d++) {
      final dzien = DateTime(od.year, od.month, od.day + d);
      OdcinekPlanu? najlepszy;
      for (final r in pasujace) {
        if (!r.jezdziW(dzien)) continue;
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
