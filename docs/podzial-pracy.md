# Podział pracy na 4 osoby

Podział według warstw z [`technologie.md`](technologie.md). Każda osoba ma swój
folder w kodzie, a styk z innymi to kilka interfejsów ustalonych z góry. Do czasu
integracji każdy pracuje na atrapach, więc nikt nie czeka na nikogo.

## Aktualnie: podział reszty pracy na 2 osoby

Obowiązuje zamiast podziału na 4 osoby niżej (ten zostaje jako tło). Zakres według
[`finalny_plan.md`](../finalny_plan.md). Podział idzie wzdłuż drogi paczki:
**osoba A** odpowiada za wszystko do nadania w aptece i za oś czasu zgłaszającego,
**osoba B** za sztafetę od pierwszego punktu do wydania na hasło. Każdy pracuje
głównie w swoich plikach, styk jest w kilku miejscach opisanych niżej.

**Zasada dla logiki:** wszystko w `app/lib/logika/` jako czyste funkcje bez importów
Fluttera (`package:flutter/...`, `BuildContext`, `ChangeNotifier`). Wejście to lista
zdarzeń i czas, wyjście to wynik. Takie pliki dają się testować samym Dartem, bez
instalacji Fluttera, a w aplikacji działają bez zmian. Przykłady: `logika/rutyny.dart`,
`logika/moje_zadanie.dart`.

### Krok 0: razem, ok. 45 min, przed rozdzieleniem

Punkty 2–4 są zrobione (sprawdzone samym Dartem), został punkt 1.

1. `flutter analyze && flutter test` na komputerze z Flutterem i naprawa tego, co nie
   przejdzie (ekrany z ostatnich zmian nie były kompilowane; logika przechodzi testy
   w samym Darcie).
2. **Zamrożenie formatu zdarzeń** w `zdarzenie.dart` (jedyny plik, który obie osoby
   zmieniałyby naraz): usunąć `WYBÓR_DAWCY` i `doKiedy`, dodać `TrescRezygnacja.idKursu`
   i `dzien`, ważność rutyny 7 dni. **Zrobione.** Dalsze zmiany kontraktu tylko po
   uzgodnieniu obu osób i tylko jako nowe pola opcjonalne.
3. **Zegar demo** (`Zegar` w providerze, przycisk „+15 min”) zamiast `DateTime.now()`.
   **Zrobione:** `lib/dane/zegar.dart`, pasek na dole ekranu startowego. Nowy kod bierze
   czas z `context.read<Zegar>().teraz()` (w `build`: `context.watch`), a logika
   dostaje `teraz` jako parametr.
4. Uzgodnienie nazw i parametrów funkcji z „Punktów styku”. **Zrobione:**
   `stanPaczki` jest już w `lib/logika/sztafeta.dart` (z testami), planer to
   istniejący interfejs `Planer` w `lib/logika/planer.dart`.

### Osoba A: apteka, zgłaszający, dane

| # | Zadanie | Pliki |
|---|---|---|
| A1 | Inwentarz demo P01 i P10 wczytywany przy starcie | `dane/inwentarz.dart`, `main.dart` |
| A2 | Wybór apteki: `czyZglosicGotowosc`, `terminApteki`, rezerwacje (stan − GOTOWOŚCI), wycofanie po cudzym PRZEKAZANE | nowy `logika/wybor_apteki.dart` + testy |
| A3 | Automatyczna GOTOWOŚĆ: aplikacja apteki sama wysyła `oferta` po nowym zgłoszeniu | `logika/`, podpięcie do magazynu / `Synchronizator` |
| A4 | Ekran farmaceuty: „Spakuj X dla zgłoszenia Y” → „Nadane” (PRZEKAZANE + kod `P10-K7B`) / „Nie mam” | nowy `ui/ekran_apteki.dart` (rozbudowa ekranu inwentarza) |
| A5 | Oś czasu zgłaszającego: od „Apteka potwierdziła” do „Odebrane”, „brak apteki”, „brak trasy” | nowy `ui/os_czasu.dart` |
| A6 | Sprawdzanie autorów zdarzeń: OFERTA tylko z apteki, ruch paczki tylko od dyżurnego | `logika/walidacja.dart` |
| A7 | Pomost: PRZEKAZANE wysyłane przed zwykłymi zdarzeniami | `pomost/pomost_bluetooth.py` |
| A8 | Dokumentacja: `ustalenia.md`, przeniesienie `debata.md` na `main` | docs |

### Osoba B: sztafeta i punkty

| # | Zadanie | Pliki |
|---|---|---|
| B1 | Planer CSA z dyżurami, startem od „teraz − 30 min”, wykluczeniami (REZYGNACJA kurs + dzień) i ustalonymi remisami, zamiast `PlanerBezPrzesiadek` | `logika/planer.dart` + testy |
| B2 | `stanPaczki`, `glownyIRezerwowy`, `zapowiedzi`, `doWydania` | nowy `logika/sztafeta.dart` + testy |
| B3 | Odnawianie rutyn co 2 dni (nowa RUTYNA + REZYGNACJA starej, ten sam kurs), pytanie „czy dalej jeździsz?” | `logika/rutyny.dart` |
| B4 | Ekran kuriera: powiadomienie główne z „Biorę” / „Nie dam rady”, zapasowe, zapowiedzi, „Nikogo nie ma” | nowy `ui/ekran_kuriera.dart`, `ui/moje_zadanie.dart` |
| B5 | Ekran dyżurnego: „Do wydania” (kod + kurs → ODEBRANE z `idKursu`), „Przyjmij” (PRZEKAZANE), „W punkcie”, wydanie na hasło (DOSTARCZONE) | nowy `ui/ekran_dyzurnego.dart`, rozbudowa `ui/pomoc_w_punkcie_formularz.dart` |
| B6 | Mapa offline: punkty, zaznaczenie domu, wybór punktów rutyny. Tylko jeśli B1–B5 są gotowe; pierwsza do wycięcia | `map/`, `ui/components/point_picker.dart` |
| B7 | Ustawienie łańcucha A–B–C na 3 laptopach (`POMOC_SASIEDZI`) i próba demo | README |

Logika jest cięższa u B (CSA), dlatego A ma dokumentację, walidację i pomost.

### Punkty styku

- **A potrzebuje od B:** `stanPaczki(zdarzenia, idZgloszenia)` (w punkcie X / u kuriera /
  dostarczona) do osi czasu i `planer.zaplanuj(...)` do szacowanego czasu dostawy.
  Do czasu gotowości A używa atrapy z tymi samymi parametrami.
- **B potrzebuje od A:** nic na start. Paczka „pojawia się” w punkcie przez zdarzenie
  PRZEKAZANE, które B wpisuje sobie w danych testowych.
- **Wspólne pliki:** `ui/ekran_startowy.dart` (każdy dodaje tylko swój przycisk)
  i `main.dart` (każdy dodaje swój provider). Konflikty będą małe.
- **Gałęzie:** `apteka` i `sztafeta`, scalanie do `main` co 2–3 h, po testach.

### Kolejność i punkty kontrolne

1. Po ok. 3 h: A ma A1–A3, B ma B1–B2 (logika z testami).
2. Po ok. 6 h: ekrany A4–A5 i B4–B5 są scalone.
3. Integracja: wspólna próba scenariusza z rozdziału 9 planu. Poprawia osoba, do
   której należy dany krok demo.
4. Przy braku czasu tniemy kolejno: B6 (mapa), A6 (walidacja), B3 (odnawianie),
   zapowiedzi.

## Wspólna część: gotowa w `app/`

Bez niej praca równoległa rozjechałaby się przy łączeniu. Jest już napisana,
**ale nie była kompilowana** (powstała na komputerze bez Fluttera). Pierwsza
osoba z Flutterem robi kroki z [`app/README.md`](../app/README.md)
(`flutter create .`, `flutter analyze`, `flutter test`) i poprawia ewentualne
błędy, zanim reszta zacznie na niej budować.

1. **Szkielet projektu Flutter** z folderami `lib/komunikacja`, `lib/dane`,
   `lib/logika`, `lib/ui`, `lib/mapa`. Stan: `provider`.
2. **Model zdarzenia** ([`lib/dane/zdarzenie.dart`](../app/lib/dane/zdarzenie.dart)):
   12 typów z dokładnymi polami treści (tabela w
   [`technologie.md`](technologie.md#typy-zdarzeń)). To najważniejszy kontrakt.
3. **Interfejsy między warstwami** z atrapami, żeby nikt nie czekał:

   | Interfejs        | Plik                              | Kto dostarcza → kto używa | Atrapa |
   |------------------|-----------------------------------|---------------------------|--------|
   | `MagazynZdarzen` | `lib/dane/magazyn_zdarzen.dart`   | osoba 2 → wszyscy         | `MagazynWPamieci` |
   | `Transport`      | `lib/komunikacja/transport.dart`  | osoba 1 → osoba 2         | (`FakeTransport` pisze osoba 1) |
   | `Planer`         | `lib/logika/planer.dart`          | osoba 4 → osoba 2         | `PlanerBezPrzesiadek` |
   | `PunktPrzekazania`, `Rutyna`, `Dyzur` | `lib/dane/model.dart` | wspólne | – |

4. **Wspólne dane demo** ([`lib/dane/dane_demo.dart`](../app/lib/dane/dane_demo.dart)):
   10 punktów (te same co w `map/data/przyklad.geojson`), 8 rutyn i dyżury.
   Stałe ID, wszystkie rutyny codziennie (demo jest w niedzielę). Scenariusz:
   Letrox 75 (lewotyroksyna 75 µg) z apteki na Grochowie (P10) sztafetą
   Zosia → Anna → Marek, a Bartek jeździ tą samą trasą co Anna 15 min później
   (rezerwowy).

---

## Osoba 1: Komunikacja i serwery

Foldery: `lib/komunikacja`, `server/`.

- **Protokół wymiany:** skrót bazy → listy ID → brakujące zdarzenia,
  zamknięcia (DOSTARCZONE, ANULOWANE) najpierw.
- **`LanTransport`:** wykrywanie laptopów w sieci lokalnej (UDP) i wymiana (TCP),
  plus przycisk **„laptopy są blisko”**, który udaje spotkanie.
- **`FakeTransport`:** dwa magazyny w jednym procesie, żeby reszta mogła
  testować bez sieci.
- **Serwer w Dart:** czysty magazyn zdarzeń, ta sama wymiana, synchronizacja
  serwer–serwer, przycisk „internet wrócił”.
- **Na atrapie:** prosty magazyn w pamięci zamiast SQLite od osoby 2.
- **Gotowe, gdy:** dwa laptopy po kliknięciu „są blisko” mają identyczne bazy,
  a po wyłączeniu jednego serwera drugi dalej działa.
- **Ryzyko na 1. godzinę:** zapora Windows i hotspot (czy UDP przechodzi).

## Osoba 2: Dane i reguły

Foldery: `lib/dane`, `lib/logika`. Serce aplikacji.

- **SQLite:** tabela zdarzeń (`drift` albo `sqflite_common_ffi`), usuwanie
  przeterminowanych zdarzeń.
- **Stan liczony ze zdarzeń:**
  - status zgłoszenia: Otwarte → Przyjęte → W punkcie X → Kurier wziął → Gotowe,
  - etapy osi czasu z godziną („stan na 14:05”),
  - **otwarty / zamknięty punkt** z grafiku dyżurów i zgłoszeń „nikogo nie ma”.
- **Reguły bez serwera:** kolejka chętnych z oknem czasowym, reguła zwycięzcy
  (wcześniejszy odbiór, potem mniejsze ID), wygasanie BIORĘ, wybór dawcy po 30 min.
- **Kogo powiadomić:** tylko osobę wskazaną na najbliższy odcinek.
- **Na atrapie:** `Planer`, który zwraca prostą trasę bez przesiadek.
- **Gotowe, gdy:** testy jednostkowe pokazują, że dwa urządzenia z tymi samymi
  zdarzeniami liczą ten sam stan, a konflikt dwóch BIORĘ rozstrzyga się tak samo
  na obu.

## Osoba 3: Ekrany

Folder: `lib/ui`.

- **Zgłoszenie w 3 krokach:** duże przyciski kategorii, nazwa, **dom
  zamawiającego zaznaczony na mapie** (tu wpinamy mapę osoby 4 w trybie
  `zaznaczDom`), ważność 48 h.
- **Oferta dawcy:** ilość, punkt „zaniosę tutaj” (mapa osoby 4 w trybie
  `wybierzPunkt` albo lista najbliższych), do kiedy; przycisk „nie dam rady”.
- **Oś czasu zamawiającego:** etapy z godzinami, szacowany czas dostawy.
- **Ekran kuriera:** „Twój odcinek: weź K7-B2 z punktu X”, przyciski **Biorę**,
  **Zostawiłem w punkcie Y**, **Nikogo nie ma**, oraz „nie jedź” dla przegranego
  konfliktu.
- **Moja rutyna i mój dyżur:** formularze zapisu.
- **Pasek synchronizacji:** „Synchronizuj teraz”, „laptopy są blisko”, liczba
  zdarzeń, czas ostatniej synchronizacji.
- **Wygląd pod kryterium jury:** wysoki kontrast, duże elementy, minimum kliknięć.
- **Na atrapie:** stan z ręcznie wpisanych zdarzeń.
- **Gotowe, gdy:** cały przepływ da się przeklikać na atrapie, od zgłoszenia do
  „Gotowe do odbioru”.

## Osoba 4: Mapa i trasy

Foldery: `lib/mapa`, `lib/logika/planer`. Wszystko, co geograficzne.

- **Widget `MapaPunktow`:** zielone i szare punkty, **zaznaczanie domu**
  zamawiającego (krok 3 zgłoszenia), panel **„Zaniosę tutaj”** dla dawcy, lista
  najbliższych punktów, ręczne „Jestem tutaj”. Szczegóły:
  [`map/README.md`](../map/README.md).
- **Podkład offline:** PMTiles, a jako plan B własny podkład z OSM.
- **Planer CSA:** najwcześniejsze dotarcie z przesiadkami w punktach, tylko gdy
  punkt jest otwarty, z preferencją mniejszej liczby przesiadek. Czysta funkcja
  bez interfejsu, łatwa do testowania.
- **Prawdziwa lista punktów** w Warszawie.
- **Gotowe, gdy:** mapa działa bez internetu, a CSA dla danych demo znajduje
  trasę z przesiadką.

---

## Harmonogram

| Kiedy                | Co |
|----------------------|----|
| Na start             | Pierwsza osoba z Flutterem uruchamia szkielet z `app/` i poprawia błędy kompilacji |
| Do ok. 6:00          | Każdy kończy swoją część na atrapach. Częste commity, każdy na swojej gałęzi |
| 6:00–9:00            | **Integracja:** podmiana atrap na prawdziwe części, łączenie gałęzi do `main` |
| 9:00–11:00           | **Próba scenariusza demo** na 2–3 laptopach, poprawki, **nagranie demo jako plan B** |
| Do 11:45 (niedziela) | Prezentacja **wysłana mailem** (wymóg regulaminu), dokumentacja w `docs/` |

**Prezentację i dokumentację** bierze osoba, która pierwsza skończy swoją część,
najpewniej osoba 4, bo jej część najmniej zależy od innych. Każdy dopisuje 2–3
zdania o swojej części do `docs/`.

## Scenariusz demo, czyli cel integracji

Aktualny scenariusz jest w [`finalny_plan.md`](../finalny_plan.md), rozdział 9.
Poniżej wersja pierwotna, poprawiona o zmiany z planu:

1. Laptop A: zgłoszenie „Letrox 75” do punktu przy domu na Żoliborzu (P04),
   z hasłem odbioru.
2. Wymiana przez Bluetooth (pomost RFCOMM, Linux): laptop B dostaje zgłoszenie
   i powiadomienie „to jest na Twojej trasie”.
3. Dyżurny wydaje paczkę kurierowi głównemu; rezerwowy widzi „nie jedź”.
4. Dyżurny: „Przyjęte do punktu” → oś czasu na laptopie A się aktualizuje.
5. „Internet wrócił” → 2 serwery, jeden wyłączony na żywo, a wszystko dalej działa.
