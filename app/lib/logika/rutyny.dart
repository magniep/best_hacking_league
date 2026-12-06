// Które rutyny są aktualne.
//
// Zdarzeń się nie usuwa, więc rutynę „kasuje” zdarzenie REZYGNACJA tego samego
// autora, wskazujące na ID rutyny. Edycja to rezygnacja ze starej i nowa RUTYNA.

import '../dane/zdarzenie.dart';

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
