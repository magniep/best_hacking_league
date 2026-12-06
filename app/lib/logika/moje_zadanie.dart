// Treść ramki „Moje zadanie” liczona ze zdarzeń. Czysta funkcja bez Fluttera,
// żeby dało się ją testować samym Dartem; ekran jest w ui/moje_zadanie.dart.

import '../dane/dane_demo.dart';
import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import 'kategorie.dart';

String _nazwaPunktu(String id) =>
    punktyDemo.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? id;

String _hhmm(DateTime t) => godzinaZMinut(t.hour * 60 + t.minute);

String _zaIle(Duration d) {
  final minuty = d.inMinutes;
  if (minuty < 1) return 'za chwilę';
  if (minuty < 60) return 'za $minuty min';
  final godziny = d.inHours;
  if (godziny < 24) return 'za $godziny h';
  return 'za ${d.inDays} dni';
}

/// Najbliższe zadanie autora jako (tytuł, opis) albo null, gdy nic nie czeka.
/// Kolejność: trwający dyżur, potem to, co zaczyna się najwcześniej
/// (przewóz, na który kliknięto „Biorę”, albo nadchodzący dyżur).
(String, String)? najblizszeZadanie(
  List<Zdarzenie> zdarzenia, {
  required String autor,
  required DateTime teraz,
}) {
  final moje = zdarzenia.where((z) => z.autor == autor).toList();
  final wycofane = {
    for (final z in moje)
      if (z.tresc case TrescRezygnacja(:final idZdarzenia?)) idZdarzenia,
  };
  // Zgłoszenia zamknięte (dostarczone albo anulowane).
  final zamkniete = {
    for (final z in zdarzenia)
      if (z.idZgloszenia != null && (z.typ == TypZdarzenia.dostarczone || z.typ == TypZdarzenia.anulowane))
        z.idZgloszenia!,
  };

  // Ruch paczek zapisuje tylko dyżurny punktu (finalny_plan.md, rozdział 3), więc
  // o tym, co się stało z paczką, mówią zdarzenia dyżurnych, a nie kuriera:
  // (zgłoszenie, punkt) -> ID kursu, któremu dyżurny wydał paczkę z tego punktu.
  final wydane = <(String, String), String?>{
    for (final z in zdarzenia)
      if (z.idZgloszenia != null && z.tresc is TrescOdebrane)
        (z.idZgloszenia!, (z.tresc as TrescOdebrane).punktId): (z.tresc as TrescOdebrane).idKursu,
  };
  // (zgłoszenie, punkt), do których dyżurny przyjął paczkę.
  final przyjete = <(String, String)>{
    for (final z in zdarzenia)
      if (z.idZgloszenia != null && z.tresc is TrescPrzekazane)
        (z.idZgloszenia!, (z.tresc as TrescPrzekazane).punktId),
  };

  // Co jest w paczce zgłoszenia: „z lekiem”, „z żywnością”… (nieznane zgłoszenie: nic).
  final kategorie = {
    for (final z in zdarzenia)
      if (z.tresc case TrescZlecenie(:final kategoria)) z.id: kategoria
  };
  String zCzymPaczka(String zgloszenie) => switch (kategorie[zgloszenie]) {
        final k? => ' ${zCzym(k)}',
        null => '',
      };

  final kandydaci = <(DateTime, String, String)>[];

  for (final z in moje) {
    if (wycofane.contains(z.id)) continue;
    switch (z.tresc) {
      case TrescDyzur(:final punktId, :final poczatek, :final koniec):
        if (!teraz.isBefore(koniec)) continue;
        final godziny = '${_hhmm(poczatek)}–${_hhmm(koniec)}';
        if (!teraz.isBefore(poczatek)) {
          return ('Trwa Twój dyżur', '${_nazwaPunktu(punktId)}, do ${_hhmm(koniec)}');
        }
        kandydaci.add((poczatek, 'Masz dyżur ${_zaIle(poczatek.difference(teraz))}', '${_nazwaPunktu(punktId)}, $godziny'));
      case TrescBiore(:final zPunktu, :final doPunktu, :final odbior, :final idRutyny):
        final zgloszenie = z.idZgloszenia;
        if (zgloszenie == null || zamkniete.contains(zgloszenie)) continue;
        // Paczka już dotarła do punktu, do którego miałem ją zawieźć.
        if (przyjete.contains((zgloszenie, doPunktu))) continue;
        final klucz = (zgloszenie, zPunktu);
        if (wydane.containsKey(klucz)) {
          final komu = wydane[klucz];
          // Wydana mnie (albo nie wiadomo komu): nic nie pokazujemy, przewóz trwa.
          if (komu == null || komu == idRutyny) continue;
          // Wydana innemu kurierowi: nie ma po co jechać.
          kandydaci.add((
            odbior,
            'Nie jedź: paczkę wziął inny kurier',
            '${_nazwaPunktu(zPunktu)} → ${_nazwaPunktu(doPunktu)}, ${_hhmm(odbior)}',
          ));
          continue;
        }
        kandydaci.add((
          odbior,
          'Przewieź paczkę${zCzymPaczka(zgloszenie)}: ${_nazwaPunktu(zPunktu)} → ${_nazwaPunktu(doPunktu)}',
          'Odbiór o ${_hhmm(odbior)}',
        ));
      default:
        break;
    }
  }

  if (kandydaci.isEmpty) return null;
  kandydaci.sort((a, b) => a.$1.compareTo(b.$1));
  return (kandydaci.first.$2, kandydaci.first.$3);
}
