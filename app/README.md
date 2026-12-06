# Aplikacja (Flutter)

Szkielet wspólnej części: model zdarzenia, interfejsy między warstwami
i dane demo. Opis technologii: [`docs/technologie.md`](../docs/technologie.md),
podział pracy: [`docs/podzial-pracy.md`](../docs/podzial-pracy.md).

Szkielet został skompilowany i uruchomiony na Linuksie (Flutter 3.47):
`flutter analyze` nie zgłasza błędów, a `flutter test` przechodzi. Na Windows
i Androidzie jeszcze nie był budowany.

## Pierwsze uruchomienie (jednorazowo)

W folderze `app/`:

```
flutter create --platforms=linux,windows,android --project-name pomoc_sasiedzka .
flutter pub get
flutter analyze
flutter test
flutter run -d linux      # albo: -d windows
```

`flutter create .` w istniejącym folderze tylko **dodaje brakujące pliki**
(foldery `windows/`, `android/` itd.) i nie nadpisuje naszego `lib/` ani
`pubspec.yaml`. Jeśli zapyta albo zmieni `lib/main.dart` lub
`test/widget_test.dart`, przywróćcie naszą wersję (`git checkout -- lib/main.dart`)
i usuńcie wygenerowany `test/widget_test.dart`.

`flutter create` dopisuje też do `analysis_options.yaml` blok `analyzer: exclude`
z folderami platform. Jest nieszkodliwy; można go zostawić albo cofnąć.

Do budowania na Windows potrzebne jest **Visual Studio z obciążeniem C++**
(szczegóły w `docs/technologie.md`).

## Symulator demo (bez UI)

`tool/symulator_demo.dart` przechodzi cały scenariusz demo (finalny_plan.md,
rozdział 9) na prawdziwej logice aplikacji i wypisuje w konsoli, co w każdym
kroku widzi każdy laptop: automat i farmaceuta apteki, Zosia, Anna, Bartek,
Marek, dyżurni punktów i oś czasu zgłaszającego. Obejmuje też kuriera
zapasowego, odbiór na hasło i zgłoszenie bez trasy. Przydaje się jako zapas na
prezentację, gdyby zawiodły laptopy albo Bluetooth.

```
cd app
dart run tool/symulator_demo.dart
```

Do tego wystarczy Flutter (zawiera Darta). Bez Fluttera `dart pub get`
w `app/` się nie uda, bo pubspec wymaga SDK Flutter. Wtedy trzeba skopiować
`lib/dane`, `lib/logika` i `tool/` (bez plików, które importują `flutter`)
do osobnego pakietu Dart o nazwie `pomoc_sasiedzka`, z zależnościami `uuid`,
`crypto` i `latlong2`.

## Symulacja miasta (hipotetyczny kryzys, większe dane)

`tool/symulacja_miasta.dart` generuje Warszawę z 24 punktami (w tym 5 aptek),
kilkudziesięcioma sąsiadami z rutynami (dom → praca → dom, czasem sprawunki),
dyżurami i zgłoszeniami w ciągu dnia. Potem przez 3 doby, co 5 minut zegara, odgrywa
ludzi na prawdziwej logice aplikacji:
- automat aptek wysyła gotowość, farmaceuta nadaje po „Spakuj”,
- dyżurny wydaje paczkę głównemu albo zapasowemu kurierowi,
- część kurierów nie przychodzi, z „Nie dam rady” albo bez,
- paczka dociera o godzinie z rutyny, odbiorca przychodzi z hasłem.

Na końcu raport: ile zgłoszeń dotarło, ile czekano (histogram), ilu sąsiadów coś
przewiozło, dlaczego część zgłoszeń nie dostała apteki, najbardziej ruchliwe punkty
i przykładowa oś czasu. Jeden scenariusz liczy się około 30 s.

```
dart run tool/symulacja_miasta.dart
dart run tool/symulacja_miasta.dart --kurierzy 120 --nieobecnosc 0.3 --zgloszenia 60 --ziarno 7
dart run tool/symulacja_miasta.dart --skan
```

`--skan` porównuje 15/30/60/120 sąsiadów przy 0/20/40% nieobecności (kilka minut).
`--dziennik N` wypisuje pierwszych N wpisów dziennika zdarzeń.

**Wizualizacja na prezentację:** `tool/wizualizacja/symulacja.html` to gotowa strona
(otwórz w przeglądarce, bez internetu). Jest na niej animowana mapa z paczkami,
liczniki, dziennik zdarzeń, wykres skuteczności i histogram czasu czekania.
Wygenerowana tak (około 35 min, w tym porównanie z 3 miast):

```
dart run tool/symulacja_miasta.dart --kurierzy 120 --zgloszenia 50 --dziennik 0 --skan --ziarna 3 --eksport tool/wizualizacja/symulacja.html
```

Szablon strony: `tool/wizualizacja/szablon.html` (dane wstawiane w miejsce `/*DANE*/null`).

## Struktura i właściciele

| Folder            | Osoba | Co tam jest |
|-------------------|-------|-------------|
| `lib/dane/`       | 2     | `zdarzenie.dart` (model zdarzenia, **wspólny kontrakt**), `magazyn_zdarzen.dart` (interfejs + magazyn w pamięci), `model.dart` (punkt, rutyna, dyżur), `dane_demo.dart`, `urzadzenie.dart` (losowe ID urządzenia = `autor` zdarzeń), `inwentarz.dart` (lokalny stan apteki, poza zdarzeniami), `haslo_odbioru.dart` (4 cyfry i ich skrót) |
| `lib/komunikacja/`| 1     | `transport.dart` (interfejs), `bluetooth_transport.dart` (wymiana przez Bluetooth na Linuksie), `synchronizator.dart` (wymiana co 10 s i jej stan dla ekranu) |
| `pomost/`         | 1     | `pomost_bluetooth.py`: skrypt w Pythonie, który prowadzi wymianę przez Bluetooth; aplikacja uruchamia go sama. Opis: „Wymiana danych przez Bluetooth” w [głównym README](../README.md) |
| `lib/logika/`     | 2, 4  | `planer.dart` (interfejs planera i `PlanerCsa`), `rutyny.dart` (`aktywneRutyny`, rozkład jazdy, odnawianie), `sztafeta.dart` (stan paczki, główny i rezerwowy kurier, zapowiedzi, „Do wydania”), `walidacja.dart`, `moje_zadanie.dart`. Czysta logika bez Fluttera |
| `lib/ui/`         | 3     | Ekran startowy, cztery formularze, `components/` (własne przyciski i pola). Spis: [`lib/ui/README.md`](lib/ui/README.md) |
| `lib/mapa/`       | 4     | Mapa punktów |
| `test/`           | wszyscy | Testy wspólnej części |

## Zasady dla wspólnych plików

- `zdarzenie.dart`, `magazyn_zdarzen.dart`, `transport.dart`, `planer.dart`
  i `model.dart` to **kontrakty**. Zmiana w nich dotyka wszystkich: najpierw
  powiedzcie reszcie, potem zmieniajcie.
- Nowe pole w treści zdarzenia dopisujemy jako **opcjonalne**, żeby starsze
  zdarzenia dalej dało się wczytać.
- Zmiany w kontrakcie po szkielecie: nowy typ zdarzenia `mamNadmiar`
  (`TrescMamNadmiar`: nazwa, ilość; punkt i termin opcjonalne) dla przycisku „Posiadam”
  oraz opcjonalne pole `adres` w `TrescZlecenie`.
- `TrescRezygnacja` wskazująca na ID rutyny oznacza jej usunięcie przez autora
  (wcześniej opisana tylko dla BIORĘ i OFERTY). Planer powinien brać rutyny
  przez `aktywneRutyny` z `lib/logika/rutyny.dart`.
- Dane trzymamy na demo w pamięci (`MagazynWPamieci`), bez SQLite. Opis:
  „Trzymanie danych” w [głównym README](../README.md).
- Dane demo mają **stałe ID** (`demo-...`). Każdy laptop wczytuje te same
  zdarzenia, więc po synchronizacji nie powstają duplikaty.
