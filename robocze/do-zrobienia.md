# Do zrobienia przed 11:45

Stan na gałęzi `sztafeta`: logika gotowa i przetestowana w samym Darcie (wszystkie testy
przechodzą), symulator demo przechodzi cały scenariusz, ekrany obu osób napisane.
Brakuje uruchomienia UI.

## Krytyczne: bez tego nie ma demo na żywo

1. **Skompilować aplikację z Flutterem na Linuksie** (gałąź `sztafeta`, `flutter run -d linux`)
   i poprawić błędy. Wszystkie ekrany, osoby A i osoby B, są napisane bez Fluttera i nikt ich jeszcze
   nie uruchomił. Niesprawdzony jest też nowy `main.dart` (zegar przekazany magazynowi
   i synchronizatorowi, sprzątanie przeterminowanych co 10 s). To największe ryzyko, więc trzeba
   zacząć od tego.
2. **Próba generalna na 3 laptopach** według [scenariusz-demo.md](scenariusz-demo.md):
   - łańcuch Bluetooth A–B–C, adresy MAC wpisane w `POMOC_SASIEDZI`,
   - laptop B uruchomiony z `POMOC_APTEKI=P01,P10`,
   - sprawdzić, czy napisy i przyciski zgadzają się ze ściągą,
   - zegar demo przesuwać tylko w obrębie dnia („Od 8:30”, „+15 min”). Sprzątanie liczy terminy
     ważności od zegara aplikacji, więc przesunięcie o kilka dni usunęłoby dyżury i rutyny demo.
3. **Nagrać zapasowe demo** (ekran plus komentarz), gdyby zawiódł sprzęt.

## Prezentacja

4. **Slajdy:**
   - problem i pomysł (leki z apteki, sztafeta na trasach, którymi ludzie i tak jeżdżą),
   - wybór apteki i kurier zapasowy,
   - wymiana danych bez internetu (Bluetooth),
   - demo,
   - wyniki symulacji: tabela 15/30/60/120 sąsiadów i zrzut mapy z
     [symulacja.html](../app/tool/wizualizacja/symulacja.html),
   - ograniczenia: dostawa trwa około doby, pasuje do leków stałych, w zagrożeniu życia 112,
   - co dalej.
5. **Wysłać prezentację mailem do 11:45.**

## Po próbie

6. **Scalić `sztafeta` → `main`**, gdy UI się zbuduje i próba przejdzie.

## Opcjonalne (jeśli zostanie czas)

- Przycisk **„+1 h”** w zegarze demo: w kroku 5 zamiast 11 kliknięć na każdym laptopie byłoby jedno.
- **Prywatny link** do wizualizacji, żeby pokazać ją na prezentacji albo dołączyć do maila.

## Na slajd „Co dalej” (po hackathonie)

- Paczka może poczekać w punkcie na lepszy kurs zamiast krążyć.
- Wpięcie walidacji zdarzeń (`zdarzeniaWazne`), w tym: ANULOWANE tylko od autora zgłoszenia
  (dziś może je wysłać każdy).
- Szybsza sztafeta: więcej rutyn dziennie i priorytet dla pilnych zgłoszeń.
