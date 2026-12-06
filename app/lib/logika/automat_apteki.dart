// Automat apteki (finalny_plan.md, rozdział 4): aplikacja sama wysyła GOTOWOŚĆ
// i sama się wycofuje. Farmaceuta widzi tylko „Spakuj” i „Nie wysyłaj”.
//
// Czysta funkcja: dostaje stan, zwraca zdarzenia do zapisania. Uruchamia ją
// `dane/automat_apteki_w_tle.dart` po każdej zmianie danych, inwentarza i zegara.

import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import 'planer.dart';
import 'rutyny.dart';
import 'sztafeta.dart';
import 'wybor_apteki.dart';

/// Zdarzenie do zapisania: treść i zgłoszenie, którego dotyczy.
typedef NoweZdarzenieApteki = ({Tresc tresc, String idZgloszenia});

/// Jeden krok automatu dla wszystkich aptek, w których imieniu działa to urządzenie
/// (`inwentarz`: ID apteki -> jej pozycje). `ja`: ID tego urządzenia (autor zdarzeń).
List<NoweZdarzenieApteki> krokApteki({
  required Iterable<Zdarzenie> zdarzenia,
  required String ja,
  required Map<String, List<PozycjaInwentarza>> inwentarz,
  required Map<String, PunktPrzekazania> punkty,
  required Planer planer,
  required DateTime teraz,
}) {
  if (inwentarz.isEmpty) return const [];
  final lista = zdarzenia.toList();
  // Te same dane wejściowe co w sztafecie: rozkład bez dubli po odnowieniu,
  // dyżury bez wycofanych i ucięte przez „Nikogo nie ma” (PUNKT_PUSTY).
  final rutyny = rozkladJazdy(lista);
  final dyzury = dyzuryOtwarte(lista);
  final wynik = <NoweZdarzenieApteki>[];

  // Wycofanie moich GOTOWOŚCI, gdy ktoś inny nadał albo zgłoszenie się zamknęło.
  for (final z in lista) {
    final t = z.tresc;
    if (t is! TrescOferta || z.autor != ja || !inwentarz.containsKey(t.punktId)) continue;
    final stan = stanGotowosci(gotowosc: z, zdarzenia: lista, punkty: punkty, teraz: teraz);
    if (stan is Wycofaj && !stan.juzWycofana) {
      wynik.add((tresc: TrescRezygnacja(idZdarzenia: z.id), idZgloszenia: z.idZgloszenia!));
    }
  }

  // Nowe GOTOWOŚCI. Każda rezerwuje lek, więc kolejne zgłoszenia w tym samym kroku
  // widzą ją już w rezerwacjach (dlatego dopisujemy ją do listy od razu).
  final zlecenia = [for (final z in lista) if (z.tresc is TrescZlecenie) z]
    ..sort((a, b) {
      // Pilne pierwsze, potem starsze.
      final pa = (a.tresc as TrescZlecenie).pilne ? 0 : 1;
      final pb = (b.tresc as TrescZlecenie).pilne ? 0 : 1;
      return pa != pb ? pa - pb : a.utworzono.compareTo(b.utworzono);
    });
  final apteki = inwentarz.keys.toList()..sort();
  for (final zlecenie in zlecenia) {
    for (final aptekaId in apteki) {
      final zglosic = czyZglosicGotowosc(
        zlecenie: zlecenie,
        aptekaId: aptekaId,
        inwentarz: inwentarz[aptekaId]!,
        zdarzenia: lista,
        punkty: punkty,
        rutyny: rutyny,
        dyzury: dyzury,
        planer: planer,
        teraz: teraz,
      );
      if (!zglosic) continue;
      final tresc = TrescOferta(ilosc: (zlecenie.tresc as TrescZlecenie).ilosc, punktId: aptekaId);
      wynik.add((tresc: tresc, idZgloszenia: zlecenie.id));
      lista.add(Zdarzenie.nowe(autor: ja, tresc: tresc, idZgloszenia: zlecenie.id, teraz: teraz));
    }
  }
  return wynik;
}
