// Kto może tworzyć które zdarzenia (finalny_plan.md, rozdział 7, „walidacja”).
//
// - OFERTA (GOTOWOŚĆ) na lek tylko z punktu kategorii `apteka`: leki wydaje tylko
//   apteka. Na żywność i higienę tylko z pozostałych punktów.
// - ODEBRANE, PRZEKAZANE, DOSTARCZONE tylko od kogoś, kto ma DYŻUR w tym punkcie
//   w chwili zdarzenia: punkt jest jedynym świadkiem ruchu paczki.
//
// Bez podpisów to tylko ochrona przed pomyłką, nie przed złośliwym użytkownikiem
// (na slajdzie: certyfikat dyżurnego). Czysta funkcja bez Fluttera.

import '../dane/dane_demo.dart';
import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import 'kategorie.dart';

/// Zegary urządzeń mogą się rozjeżdżać, a dyżurny może przyjąć paczkę chwilę
/// przed zmianą albo po niej.
const tolerancjaDyzuru = Duration(minutes: 15);

/// Powód odrzucenia zdarzenia albo null, gdy zdarzenie jest w porządku.
///
/// `kategoria`: kategoria zgłoszenia, którego dotyczy GOTOWOŚĆ (nieznana = lek).
String? powodOdrzucenia(
  Zdarzenie z,
  List<Dyzur> dyzury, {
  List<PunktPrzekazania> punkty = const [],
  Kategoria kategoria = Kategoria.leki,
}) {
  final listaPunktow = punkty.isEmpty ? punktyDemo : punkty;
  switch (z.tresc) {
    case TrescOferta(:final punktId):
      final punkt = listaPunktow.where((p) => p.id == punktId).firstOrNull;
      if (punkt == null) return 'gotowość z nieznanego punktu ($punktId)';
      if (!mozeWydawac(punkt, kategoria)) {
        return punkt.category == 'apteka' ? 'apteka wydaje tylko leki ($punktId)' : 'gotowość spoza apteki ($punktId)';
      }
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
  final dyzury = [
    for (final z in lista)
      if (z.typ == TypZdarzenia.dyzur) Dyzur.zZdarzenia(z)
  ];
  final kategorie = {
    for (final z in lista)
      if (z.tresc case TrescZlecenie(:final kategoria)) z.id: kategoria
  };
  return [
    for (final z in lista)
      if (powodOdrzucenia(z, dyzury, punkty: punkty, kategoria: kategorie[z.idZgloszenia] ?? Kategoria.leki) == null) z,
  ];
}
