// Kategorie pomocy: leki, żywność, higiena. Czyste funkcje bez Fluttera.
//
// Kategorie nie mieszają się nigdzie po drodze: jedno zgłoszenie to jedna
// kategoria, leki wydaje tylko apteka, a żywność i higienę tylko pozostałe
// punkty. Listy na ekranach są dzielone na sekcje w kolejności `kategoriePomocy`.

import '../dane/model.dart';
import '../dane/zdarzenie.dart';

/// Kategorie do wyboru w zgłoszeniu, w kolejności pokazywania: leki zawsze pierwsze.
const kategoriePomocy = [Kategoria.leki, Kategoria.jedzenie, Kategoria.higiena];

/// Sekcja, do której trafia zgłoszenie. Stare wartości enuma (woda, dziecko, inne)
/// nie mają własnych sekcji.
Kategoria sekcjaKategorii(Kategoria k) => switch (k) {
      Kategoria.leki => Kategoria.leki,
      Kategoria.woda || Kategoria.jedzenie => Kategoria.jedzenie,
      Kategoria.higiena || Kategoria.dziecko || Kategoria.inne => Kategoria.higiena,
    };

String nazwaKategorii(Kategoria k) => switch (sekcjaKategorii(k)) {
      Kategoria.leki => 'Leki',
      Kategoria.jedzenie => 'Żywność',
      _ => 'Higiena',
    };

/// „paczka z lekiem”, „paczka z żywnością”, „paczka ze środkami higieny”.
String zCzym(Kategoria k) => switch (sekcjaKategorii(k)) {
      Kategoria.leki => 'z lekiem',
      Kategoria.jedzenie => 'z żywnością',
      _ => 'ze środkami higieny',
    };

/// Pierwsza litera kodu paczki (L, Z, H): kategorię widać na paczce bez aplikacji.
String literaKategorii(Kategoria k) => switch (sekcjaKategorii(k)) {
      Kategoria.leki => 'L',
      Kategoria.jedzenie => 'Z',
      _ => 'H',
    };

/// Czy punkt może wydawać rzeczy z tej kategorii: leki tylko apteka,
/// żywność i higienę tylko punkty, które apteką nie są.
bool mozeWydawac(PunktPrzekazania punkt, Kategoria k) =>
    (punkt.category == 'apteka') == (sekcjaKategorii(k) == Kategoria.leki);

/// Elementy w kolejności sekcji (leki, żywność, higiena); w sekcji kolejność bez zmian.
List<(Kategoria, List<T>)> wSekcjach<T>(Iterable<T> elementy, Kategoria Function(T) kategoria) => [
      for (final sekcja in kategoriePomocy)
        if (elementy.where((e) => sekcjaKategorii(kategoria(e)) == sekcja).toList() case final lista
            when lista.isNotEmpty)
          (sekcja, lista),
    ];
