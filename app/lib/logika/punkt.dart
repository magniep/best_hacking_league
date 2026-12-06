// Logika dyżurnego punktu po stronie osoby A (zadanie A5; finalny_plan.md,
// rozdział 5: „W punkcie: przyjęcie paczki”, „Ostatni odcinek”):
//   „Przyjmij”: kod paczki -> PRZEKAZANE w tym punkcie,
//   „Odbiór”:   kod paczki i hasło -> DOSTARCZONE (wydanie zgłaszającemu).
// Zakładki „Do wydania” i „W punkcie” są po stronie osoby B. Bez Fluttera.

import '../dane/haslo_odbioru.dart';
import '../dane/zdarzenie.dart';
import 'sztafeta.dart';
import 'wybor_apteki.dart';

String _normalizujKod(String kod) => kod.trim().toUpperCase().replaceAll(' ', '');

/// Zgłoszenie, do którego należy paczka o tym kodzie (z PRZEKAZANE albo ODEBRANE),
/// albo null. Wielkość liter i spacje nie mają znaczenia.
String? zgloszeniePaczki(Iterable<Zdarzenie> zdarzenia, String kod) {
  final szukany = _normalizujKod(kod);
  if (szukany.isEmpty) return null;
  final lista = zdarzenia.toList();
  // Kod może się powtórzyć (stara, zamknięta paczka z tym samym kodem):
  // pierwszeństwo ma otwarte zgłoszenie, potem najświeższe.
  String? najlepsze;
  var najlepszeOtwarte = false;
  DateTime? najlepszeKiedy;
  for (final z in lista) {
    final k = switch (z.tresc) {
      TrescPrzekazane(:final kodPaczki) || TrescOdebrane(:final kodPaczki) => kodPaczki,
      _ => null,
    };
    final id = z.idZgloszenia;
    if (k == null || id == null || _normalizujKod(k) != szukany) continue;
    final otwarte = !zamkniete(lista, id);
    final lepsze = najlepsze == null ||
        (otwarte && !najlepszeOtwarte) ||
        (otwarte == najlepszeOtwarte && z.utworzono.isAfter(najlepszeKiedy!));
    if (lepsze) {
      najlepsze = id;
      najlepszeOtwarte = otwarte;
      najlepszeKiedy = z.utworzono;
    }
  }
  return najlepsze;
}

// --- Przyjęcie ---------------------------------------------------------------

sealed class WynikPrzyjecia {
  const WynikPrzyjecia();
}

/// Można przyjąć: zapisać `tresc` z `idZgloszenia`.
class PrzyjmijPaczke extends WynikPrzyjecia {
  final String idZgloszenia;
  final TrescPrzekazane tresc;

  /// To punkt docelowy: po zapisie zgłaszający widzi „Gotowe do odbioru”.
  final bool toPunktDocelowy;

  const PrzyjmijPaczke({required this.idZgloszenia, required this.tresc, required this.toPunktDocelowy});
}

class NieznanyKod extends WynikPrzyjecia {
  const NieznanyKod();
}

/// Paczka już leży w tym punkcie (podwójne kliknięcie, druga osoba na dyżurze).
class JuzWPunkcie extends WynikPrzyjecia {
  const JuzWPunkcie();
}

/// Zgłoszenie zamknięte: paczka zostaje w punkcie jako zapas.
class ZgloszenieZamkniete extends WynikPrzyjecia {
  const ZgloszenieZamkniete();
}

/// „Przyjmij”: dyżurny punktu `punktId` wpisuje kod z paczki, którą przyniósł kurier.
WynikPrzyjecia przyjmij(Iterable<Zdarzenie> zdarzenia, {required String punktId, required String kod}) {
  final lista = zdarzenia.toList();
  final idZgloszenia = zgloszeniePaczki(lista, kod);
  if (idZgloszenia == null) return const NieznanyKod();
  if (zamkniete(lista, idZgloszenia)) return const ZgloszenieZamkniete();
  final stan = stanPaczki(lista, idZgloszenia);
  if (stan is PaczkaWPunkcie && stan.punktId == punktId) return const JuzWPunkcie();
  final cel = (zlecenieO(lista, idZgloszenia)?.tresc as TrescZlecenie?)?.punktDocelowy;
  return PrzyjmijPaczke(
    idZgloszenia: idZgloszenia,
    tresc: TrescPrzekazane(punktId: punktId, kodPaczki: _normalizujKod(kod)),
    toPunktDocelowy: cel == punktId,
  );
}

// --- Odbiór na hasło ---------------------------------------------------------

/// Paczka czekająca w punkcie docelowym na zgłaszającego.
class PaczkaDoOdbioru {
  final Zdarzenie zlecenie;
  final String kodPaczki;
  final DateTime od;

  const PaczkaDoOdbioru({required this.zlecenie, required this.kodPaczki, required this.od});

  TrescZlecenie get tresc => zlecenie.tresc as TrescZlecenie;

  /// Dyżurny szuka kogoś z klatki zgłaszającego.
  bool get nieMozeWyjsc => tresc.nieMogeWyjsc;
}

/// Paczki leżące w punkcie `punktId`, dla których to punkt docelowy.
/// Najpierw te, których odbiorca nie może wyjść, potem od najdłużej czekającej.
List<PaczkaDoOdbioru> doOdbioru(Iterable<Zdarzenie> zdarzenia, String punktId) {
  final lista = zdarzenia.toList();
  final wynik = <PaczkaDoOdbioru>[];
  for (final z in lista) {
    final t = z.tresc;
    if (t is! TrescZlecenie || t.punktDocelowy != punktId || zamkniete(lista, z.id)) continue;
    final stan = stanPaczki(lista, z.id);
    if (stan is PaczkaWPunkcie && stan.punktId == punktId) {
      wynik.add(PaczkaDoOdbioru(zlecenie: z, kodPaczki: stan.kodPaczki, od: stan.od));
    }
  }
  return wynik
    ..sort((a, b) {
      if (a.nieMozeWyjsc != b.nieMozeWyjsc) return a.nieMozeWyjsc ? -1 : 1;
      return a.od.compareTo(b.od);
    });
}

sealed class WynikOdbioru {
  const WynikOdbioru();
}

/// Hasło się zgadza: wydać paczkę i zapisać DOSTARCZONE z `idZgloszenia`.
class WydajOdbiorcy extends WynikOdbioru {
  final String idZgloszenia;
  final TrescDostarczone tresc;
  const WydajOdbiorcy({required this.idZgloszenia, required this.tresc});
}

/// Tej paczki nie ma w punkcie do odbioru (zły kod, jeszcze nie dotarła,
/// już wydana albo to nie jest jej punkt docelowy).
class BrakPaczkiDoOdbioru extends WynikOdbioru {
  const BrakPaczkiDoOdbioru();
}

class ZleHaslo extends WynikOdbioru {
  const ZleHaslo();
}

/// „Odbiór”: zgłaszający podaje hasło, dyżurny wpisuje kod z paczki i hasło.
WynikOdbioru odbior(Iterable<Zdarzenie> zdarzenia, {required String punktId, required String kod, required String haslo}) {
  final szukany = _normalizujKod(kod);
  for (final p in doOdbioru(zdarzenia, punktId)) {
    if (_normalizujKod(p.kodPaczki) != szukany) continue;
    if (!hasloPasuje(haslo, p.tresc.skrotHasla)) return const ZleHaslo();
    return WydajOdbiorcy(idZgloszenia: p.zlecenie.id, tresc: TrescDostarczone(punktId: punktId));
  }
  return const BrakPaczkiDoOdbioru();
}
