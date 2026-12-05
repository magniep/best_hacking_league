# Aplikacja (Flutter)

Szkielet wspólnej części: model zdarzenia, interfejsy między warstwami
i dane demo. Opis technologii: [`docs/technologie.md`](../docs/technologie.md),
podział pracy: [`docs/podzial-pracy.md`](../docs/podzial-pracy.md).

> **Ten szkielet nie był jeszcze kompilowany.** Powstał na komputerze bez
> Fluttera. Pierwsza osoba z Flutterem robi kroki niżej i poprawia ewentualne
> błędy, zanim reszta zacznie na nim budować.

## Pierwsze uruchomienie (jednorazowo)

W folderze `app/`:

```
flutter create --platforms=windows,android --project-name pomoc_sasiedzka .
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

`flutter create .` w istniejącym folderze tylko **dodaje brakujące pliki**
(foldery `windows/`, `android/` itd.) i nie nadpisuje naszego `lib/` ani
`pubspec.yaml`. Jeśli zapyta albo zmieni `lib/main.dart` lub
`test/widget_test.dart`, przywróćcie naszą wersję (`git checkout -- lib/main.dart`)
i usuńcie wygenerowany `test/widget_test.dart`.

Do budowania na Windows potrzebne jest **Visual Studio z obciążeniem C++**
(szczegóły w `docs/technologie.md`).

## Struktura i właściciele

| Folder            | Osoba | Co tam jest |
|-------------------|-------|-------------|
| `lib/dane/`       | 2     | `zdarzenie.dart` (model zdarzenia, **wspólny kontrakt**), `magazyn_zdarzen.dart` (interfejs + magazyn w pamięci), `model.dart` (punkt, rutyna, dyżur), `dane_demo.dart` |
| `lib/komunikacja/`| 1     | `transport.dart` (interfejs) |
| `lib/logika/`     | 2, 4  | `planer.dart` (interfejs planera tras, osoba 4) |
| `lib/ui/`         | 3     | Ekrany |
| `lib/mapa/`       | 4     | Mapa punktów |
| `test/`           | wszyscy | Testy wspólnej części |

## Zasady dla wspólnych plików

- `zdarzenie.dart`, `magazyn_zdarzen.dart`, `transport.dart`, `planer.dart`
  i `model.dart` to **kontrakty**. Zmiana w nich dotyka wszystkich: najpierw
  powiedzcie reszcie, potem zmieniajcie.
- Nowe pole w treści zdarzenia dopisujemy jako **opcjonalne**, żeby starsze
  zdarzenia dalej dało się wczytać.
- Dane demo mają **stałe ID** (`demo-...`). Każdy laptop wczytuje te same
  zdarzenia, więc po synchronizacji nie powstają duplikaty.
