// Które rutyny są aktualne.
//
// Zdarzeń się nie usuwa, więc rutynę „kasuje” zdarzenie REZYGNACJA tego samego
// autora, wskazujące na ID rutyny. Edycja to rezygnacja ze starej i nowa RUTYNA.

import '../dane/model.dart';
import '../dane/zdarzenie.dart';

/// Rutyna i jej odnowienie (ten sam autor, te same punkty, dni i godziny) to dla
/// wszystkich obliczeń ten sam kurs (finalny_plan.md, rozdział 5). Ten podpis
/// je łączy: BIORĘ i „Nie dam rady” złożone przed odnowieniem dalej obowiązują.
String podpisRutyny(Rutyna r) =>
    '${r.autor}|${r.zPunktu}|${r.doPunktu}|${([...r.dni]..sort()).join(',')}|${r.odjazd}|${r.przyjazd}';

/// Wszystkie znane rutyny (także wycofane) po ID: do odczytania, czego dotyczy
/// stare BIORĘ albo REZYGNACJA.
Map<String, Rutyna> rutynyPoId(Iterable<Zdarzenie> zdarzenia) => {
      for (final z in zdarzenia)
        if (z.typ == TypZdarzenia.rutyna) z.id: Rutyna.zZdarzenia(z),
    };

/// Rozkład jazdy dla planera: aktywne rutyny, a z kilku o tym samym podpisie
/// (odnowienie w trakcie synchronizacji) tylko jedna, najstarsza.
List<Rutyna> rozkladJazdy(Iterable<Zdarzenie> zdarzenia) {
  final aktywne = aktywneRutyny(zdarzenia)
    ..sort((a, b) {
      final c = a.utworzono.compareTo(b.utworzono);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final widziane = <String>{};
  return [
    for (final z in aktywne)
      if (widziane.add(podpisRutyny(Rutyna.zZdarzenia(z)))) Rutyna.zZdarzenia(z),
  ];
}

/// Odnawianie rutyn (finalny_plan.md, rozdział 5): rutyna ważna 7 dni, a aktywna
/// aplikacja co 2 dni wysyła nową RUTYNĘ o tej samej treści i REZYGNACJĘ starej.
/// Zwraca treści do zapisania (para: nowa rutyna, rezygnacja ze starej)
/// dla rutyn [autor] starszych niż [co].
List<(TrescRutyna, TrescRezygnacja)> rutynyDoOdnowienia(
  Iterable<Zdarzenie> zdarzenia, {
  required String autor,
  required DateTime teraz,
  Duration co = const Duration(days: 2),
}) =>
    [
      for (final z in aktywneRutyny(zdarzenia, autor: autor))
        if (!teraz.isBefore(z.utworzono.add(co))) (z.tresc as TrescRutyna, TrescRezygnacja(idZdarzenia: z.id)),
    ];

/// Rutyny, z których autor nie zrezygnował. Z [autor] tylko rutyny tej osoby.
List<Zdarzenie> aktywneRutyny(Iterable<Zdarzenie> zdarzenia, {String? autor}) {
  final wycofane = <(String, String)>{
    for (final z in zdarzenia)
      if (z.tresc case TrescRezygnacja(:final idZdarzenia?)) (z.autor, idZdarzenia),
  };
  return [
    for (final z in zdarzenia)
      if (z.typ == TypZdarzenia.rutyna &&
          (autor == null || z.autor == autor) &&
          !wycofane.contains((z.autor, z.id)))
        z,
  ]..sort((a, b) => (a.tresc as TrescRutyna).odjazd.compareTo((b.tresc as TrescRutyna).odjazd));
}
