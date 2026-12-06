// Kto może tworzyć które zdarzenia (finalny_plan.md, rozdział 7, „walidacja”).
//
// - OFERTA (GOTOWOŚĆ) tylko z punktu kategorii `apteka`: leki wydaje tylko apteka.
// - ODEBRANE, PRZEKAZANE, DOSTARCZONE tylko od kogoś, kto ma DYŻUR w tym punkcie
//   w chwili zdarzenia: punkt jest jedynym świadkiem ruchu paczki.
//
// Bez podpisów to tylko ochrona przed pomyłką, nie przed złośliwym użytkownikiem
// (na slajdzie: certyfikat dyżurnego). Czysta funkcja bez Fluttera.

import '../dane/dane_demo.dart';
import '../dane/model.dart';
import '../dane/zdarzenie.dart';

/// Zegary urządzeń mogą się rozjeżdżać, a dyżurny może przyjąć paczkę chwilę
/// przed zmianą albo po niej.
const tolerancjaDyzuru = Duration(minutes: 15);

/// Powód odrzucenia zdarzenia albo null, gdy zdarzenie jest w porządku.
String? powodOdrzucenia(Zdarzenie z, List<Dyzur> dyzury, {List<PunktPrzekazania> punkty = const []}) {
  final listaPunktow = punkty.isEmpty ? punktyDemo : punkty;
  switch (z.tresc) {
    case TrescOferta(:final punktId):
      final punkt = listaPunktow.where((p) => p.id == punktId).firstOrNull;
      if (punkt == null || punkt.category != 'apteka') return 'gotowość spoza apteki ($punktId)';
      return null;
    case TrescOdebrane(:final punktId) || TrescPrzekazane(:final punktId) || TrescDostarczone(:final punktId):
      final maDyzur = dyzury.any((d) =>
          d.autor == z.autor &&
          d.punktId == punktId &&
          !z.utworzono.isBefore(d.poczatek.subtract(tolerancjaDyzuru)) &&
          z.utworzono.isBefore(d.koniec.add(tolerancjaDyzuru)));
      return maDyzur ? null : 'ruch paczki w $punktId od kogoś bez dyżuru';
    default:
      return null;
  }
}

/// Zdarzenia bez odrzuconych. Dyżury bierzemy z tej samej listy.
List<Zdarzenie> zdarzeniaWazne(Iterable<Zdarzenie> zdarzenia, {List<PunktPrzekazania> punkty = const []}) {
  final lista = zdarzenia.toList();
  final dyzury = [for (final z in lista) if (z.typ == TypZdarzenia.dyzur) Dyzur.zZdarzenia(z)];
  return [for (final z in lista) if (powodOdrzucenia(z, dyzury, punkty: punkty) == null) z];
}
