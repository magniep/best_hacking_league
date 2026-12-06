// Logika ekranu farmaceuty (zadanie A4; finalny_plan.md, rozdział 4).
// Ekran tylko wyświetla `zadaniaFarmaceuty` i zapisuje zdarzenia z `nadaj`
// albo `nieMam`. Czyste funkcje, bez Fluttera.

import 'dart:math';

import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import 'kategorie.dart';
import 'wybor_apteki.dart';

/// Znaki kodu paczki bez łatwych do pomylenia (0/O, 1/I/L).
const _znakiKodu = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/// Kod paczki: ID apteki i 3 losowe znaki, np. „P10-K7B”. Pisany markerem na paczce.
String nowyKodPaczki(String aptekaId, [Random? losowanie]) {
  final r = losowanie ?? Random.secure();
  final znaki = List.generate(3, (_) => _znakiKodu[r.nextInt(_znakiKodu.length)]).join();
  return '$aptekaId-$znaki';
}

/// Kod paczki z literą kategorii na początku, np. „L-P10-K7B” (lek),
/// „Z-P06-K7B” (żywność), „H-P06-K7B” (higiena).
String nowyKodPaczkiKategorii(Kategoria kategoria, String punktId, [Random? losowanie]) =>
    '${literaKategorii(kategoria)}-${nowyKodPaczki(punktId, losowanie)}';

/// Jedna pozycja na ekranie farmaceuty.
class ZadanieFarmaceuty {
  final Zdarzenie gotowosc;
  final Zdarzenie zlecenie;
  final StanGotowosci stan;

  const ZadanieFarmaceuty({required this.gotowosc, required this.zlecenie, required this.stan});

  String get aptekaId => (gotowosc.tresc as TrescOferta).punktId;
  TrescZlecenie get tresc => zlecenie.tresc as TrescZlecenie;
}

/// `ja`: `Urzadzenie.wlasneId`, a nie `Urzadzenie.id`. Automat apteki podpisuje
/// GOTOWOŚCI własnym ID laptopa, także gdy laptop „gra” kogoś z danych demo.
///
/// GOTOWOŚCI aptek tego urządzenia, które farmaceuta ma zobaczyć: „Spakuj”,
/// „Nie wysyłaj, odłóż na półkę” i (na dole) czekające. Bez nadanych
/// i bez wycofanych, przy których nic nie trzeba robić.
/// Kolejność: „Nie wysyłaj”, potem „Spakuj” (pilne pierwsze), potem czekające wg terminu.
List<ZadanieFarmaceuty> zadaniaFarmaceuty({
  required Iterable<Zdarzenie> zdarzenia,
  required String ja,
  required Set<String> apteki,
  required Map<String, PunktPrzekazania> punkty,
  required DateTime teraz,
}) {
  final lista = zdarzenia.toList();
  final wynik = <ZadanieFarmaceuty>[];
  for (final g in lista) {
    final t = g.tresc;
    if (t is! TrescOferta || g.autor != ja || !apteki.contains(t.punktId) || g.idZgloszenia == null) continue;
    final zlecenie = zlecenieO(lista, g.idZgloszenia!);
    if (zlecenie == null) continue;
    final stan = stanGotowosci(gotowosc: g, zdarzenia: lista, punkty: punkty, teraz: teraz);
    final widoczne = switch (stan) {
      Spakuj() || CzekajDo() => true,
      Wycofaj(:final odlozNaPolke) => odlozNaPolke,
      Nadane() => false,
    };
    if (widoczne) wynik.add(ZadanieFarmaceuty(gotowosc: g, zlecenie: zlecenie, stan: stan));
  }

  int ranga(ZadanieFarmaceuty z) => switch (z.stan) {
        Wycofaj() => 0,
        Spakuj() => z.tresc.pilne ? 1 : 2,
        _ => 3,
      };
  DateTime termin(ZadanieFarmaceuty z) => switch (z.stan) {
        CzekajDo(:final termin) => termin,
        _ => z.zlecenie.utworzono,
      };
  return wynik
    ..sort((a, b) {
      final r = ranga(a).compareTo(ranga(b));
      return r != 0 ? r : termin(a).compareTo(termin(b));
    });
}

/// „Nadane”: farmaceuta spakował lek, opisał paczkę kodem i przyjął ją do swojego
/// punktu. Zwraca treść PRZEKAZANE (zapisać z `idZgloszenia` zgłoszenia).
/// Lek trzeba też zdjąć ze stanu inwentarza (`Inwentarz.zdejmij`).
TrescPrzekazane nadaj(ZadanieFarmaceuty zadanie, String kodPaczki) =>
    TrescPrzekazane(punktId: zadanie.aptekaId, kodPaczki: kodPaczki);

/// „Nie mam”: wycofanie GOTOWOŚCI, przejmuje następna apteka.
TrescRezygnacja nieMam(ZadanieFarmaceuty zadanie) => TrescRezygnacja(idZdarzenia: zadanie.gotowosc.id);
