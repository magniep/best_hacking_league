# Podział pracy na 4 osoby

Podział według warstw z [`technologie.md`](../docs/technologie.md). Każda osoba ma swój
folder w kodzie, a styk z innymi to kilka interfejsów ustalonych z góry. Do czasu
integracji każdy pracuje na atrapach, więc nikt nie czeka na nikogo.

## Aktualnie: podział reszty pracy na 2 osoby

Obowiązuje zamiast podziału na 4 osoby niżej (ten zostaje jako tło). Zakres według
[`finalny_plan.md`](finalny_plan.md). Podział idzie wzdłuż drogi paczki:
**osoba A** odpowiada za aptekę, zgłaszającego, punkt docelowy (przyjęcie i odbiór
na hasło) i prezentację, **osoba B** za sztafetę i kurierów. Każdy pracuje głównie
w swoich plikach, styk jest w kilku miejscach opisanych niżej. Szacunek: ok. 13–15 h
pracy na osobę.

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

### Osoba A: apteka, zgłaszający, punkt docelowy, prezentacja

| # | Zadanie | Pliki |
|---|---|---|
| A1 | **Zrobione.** Inwentarz demo P01 i P10 wczytywany przy starcie (`POMOC_APTEKI=P01,P10`) | `dane/inwentarz.dart`, `main.dart` |
| A2 | **Zrobione.** Wybór apteki: `czyZglosicGotowosc`, `terminyAptek`, `rezerwacje`, `stanGotowosci` (czekaj / „Spakuj” / nadane / wycofaj, z „odłóż na półkę”) | `logika/wybor_apteki.dart` + testy |
| A3 | **Zrobione.** Automatyczna GOTOWOŚĆ i wycofanie (`krokApteki`, w tle `AutomatAptekiWTle`). Po scaleniu z B1 (CSA) obie apteki demo widzą trasę do P04 i wysyłają GOTOWOŚĆ (test `demo_calosc_test.dart`) | `logika/automat_apteki.dart`, `dane/automat_apteki_w_tle.dart` |
| A4 | **Logika zrobiona** (`logika/apteka.dart`: `zadaniaFarmaceuty`, `nowyKodPaczki`, `nadaj`, `nieMam`); **ekran napisany, niesprawdzony Flutterem** (`ui/ekran_apteki.dart`, przycisk „Apteka”). Ekran farmaceuty: „Spakuj”, potem „Nadane” (PRZEKAZANE i kod `P10-K7B`) albo „Nie mam”; „Nie wysyłaj” | `ui/ekran_apteki.dart` |
| A5 | **Logika zrobiona** (`logika/punkt.dart`: `przyjmij`, `doOdbioru`, `odbior`); **zakładki napisane, niesprawdzone Flutterem**. Dyżurny (przeniesione od B): „Przyjmij” (kod → PRZEKAZANE) i wydanie na hasło (kod i hasło → DOSTARCZONE) | `ui/dyzurny_przyjmij.dart`, `ui/dyzurny_odbior.dart` (zakładki) |
| A6 | **Logika zrobiona** (`logika/os_czasu.dart`: `osCzasu` z etapami, komunikatami i szacunkiem); **ekran napisany, niesprawdzony Flutterem** (`ui/os_czasu.dart`, przycisk „Moje zgłoszenia”). Oś czasu zgłaszającego, „brak apteki”, „brak trasy” | `ui/os_czasu.dart` |
| A7 | **Zrobione:** PRZEKAZANE przed zwykłymi zdarzeniami (priorytet w Darcie i w pomoście). Nie zrobione: tryb TCP na Windowsie, jeśli demo go wymaga (wtedy też `main.dart`, który dziś uruchamia pomost tylko na Linuksie, i zmiana „tylko Linux” w planie) | `pomost/pomost_bluetooth.py` |
| A8 | Prezentacja (od ok. 8:00). Dokumentacja **zrobiona** (`ustalenia.md`, `technologie.md`, `debata.md` na `main`) | docs, slajdy |

### Osoba B: sztafeta i kurierzy

| # | Zadanie | Pliki |
|---|---|---|
| B1 | Planer CSA: dyżury, start od „teraz − 30 min”, wykluczenia (REZYGNACJA z kursem i dniem), ustalone remisy | `logika/planer.dart` + testy |
| B2 | `glownyIRezerwowy`, `zapowiedzi`, `doWydania` (`stanPaczki` już jest) | `logika/sztafeta.dart` + testy |
| B3 | Ekran kuriera: powiadomienie główne z „Biorę” / „Nie dam rady”, zapasowe, zapowiedzi, „Nikogo nie ma” | `ui/ekran_kuriera.dart`, `ui/moje_zadanie.dart` |
| B4 | Dyżurny: zakładki „Do wydania” (kod i kurs → ODEBRANE z `idKursu`) i „W punkcie” | `ui/dyzurny_do_wydania.dart`, `ui/dyzurny_w_punkcie.dart` (zakładki) |
| B5 | Walidacja autorów (przeniesione od A): OFERTA tylko z apteki, ruch paczki tylko od dyżurnego | `logika/walidacja.dart` + testy |
| B6 | Odnawianie rutyn co 2 dni, pytanie „czy dalej jeździsz?” | `logika/rutyny.dart` |
| B7 | Łańcuch A–B–C na 3 laptopach, próba demo i **nagranie zapasowe** (9:00–11:00) | README |
| B8 | Mapa offline, tylko jeśli wszystko inne działa | `map/`, `ui/components/point_picker.dart` |

**Stan osoby B (6.12, ok. 5:00).** Logika sprawdzona samym Dartem (`dart analyze`
bez uwag). Ekrany napisane, **jeszcze niekompilowane Flutterem**.

**Po scaleniu `apteka` + `sztafeta`:** 125 testów logiki obu osób przechodzi, w tym
`test/demo_calosc_test.dart`: cały scenariusz demo (kroki 1–7) na kodzie A i B
z prawdziwym CSA. Atrapy planera w testach A dostały parametr `wyklucz`.
Automat apteki podpisuje GOTOWOŚCI stałym `urzadzenie.wlasneId` (nie osobą
z „Kim jestem”), więc ekran farmaceuty też filtruje po `wlasneId`.

| # | Stan |
|---|---|
| B1 | Zrobione: `PlanerCsa` w `logika/planer.dart`, w `main.dart` zamiast atrapy. Interfejs `Planer` ma nowy opcjonalny parametr `wyklucz` |
| B2 | Zrobione w `logika/sztafeta.dart`: `glownyIRezerwowy`, `wszystkiePrzydzialy`, `powiadomieniaKuriera`, `zapowiedzi`, `doWydania`, `kursyZPunktu`, `paczkiWPunkcie`, `mojPunkt`, `otwartePunkty`, `dyzuryOtwarte` (PUNKT_PUSTY zamyka dyżur) |
| B3 | Zrobione: `ui/ekran_kuriera.dart` („Moje kursy”), ramka „Moje zadanie” pokazuje kurs główny czekający na „Biorę” i otwiera „Moje kursy” |
| B4 | Zrobione: `ui/dyzurny_do_wydania.dart`, `ui/dyzurny_w_punkcie.dart` i **szkielet `ui/ekran_dyzurnego.dart`** (zrobiony przez B, bo A jeszcze nie zaczęła). Zakładki „Przyjmij” i „Odbiór” to zaślepki: A podmienia je na swoje widgety (komentarz w pliku) |
| B5 | Zrobione: `logika/walidacja.dart` (`zdarzeniaWazne`). **Nigdzie jeszcze nie włączone**: dyżurny musi mieć DYŻUR pod swoim ID, więc włączamy dopiero po próbie demo |
| B6 | Odnawianie zrobione (`rutynyDoOdnowienia`, wywoływane z ramki „Moje zadanie” co 30 s). Pytanie „czy dalej jeździsz?” nie |
| B7, B8 | Nie zaczęte |

Dodatkowo (potrzebne obu osobom, brakowało w kroku 0):
- **„Kim jestem”** (`ui/kim_jestem.dart`): laptop gra osobę z danych demo (Anna,
  dyżurny P02, farmaceuta P10…). `Urzadzenie` jest teraz `ChangeNotifier`, więc
  w `build` czytajcie je przez `context.watch<Urzadzenie>()`.
- **Dane demo:** dyżury na 7 dni (planer liczy też jutrzejsze kursy), Tomek jedzie
  8:15–8:45 (o 7:30 apteka P01 była zamknięta i Kabaty nie miałyby trasy).
- **Zegar:** przycisk „Od 8:30” ustawia poranek scenariusza na każdym laptopie.
- **Reguła rezerwowego:** inna rutyna niż kurs główny i odjazd tego samego dnia
  (wcześniej wychodziło „ten sam kurier jutro”).

### Punkty styku

- **A potrzebuje od B:** `planer.zaplanuj(...)` do szacowanego czasu na osi czasu
  i do „mam trasę” w A3. Do czasu B1 A używa atrapy `PlanerBezPrzesiadek` (ten sam
  interfejs). `stanPaczki(zdarzenia, idZgloszenia)` jest już gotowe
  (`logika/sztafeta.dart`).
- **B potrzebuje od A:** nic na start. B wpisuje sobie PRZEKAZANE w danych testowych.
- **Ekran dyżurnego:** `ui/ekran_dyzurnego.dart` to tylko szkielet zakładek, robi go A
  na początku. Każda zakładka jest w osobnym pliku (wyżej), więc przy scalaniu nie ma
  konfliktów.
- **Wspólne pliki** `ui/ekran_startowy.dart` i `main.dart`: każdy dopisuje tylko swój
  przycisk albo provider.
- **Gałęzie:** `apteka` i `sztafeta`, scalanie do `main` co 2–3 h, zawsze po testach.

### Punkty kontrolne

1. Ok. 3 h: A ma A1–A3, B ma B1–B2, z testami.
2. Ok. 6 h: A ma A4–A6, B ma B3–B5. Wszystko scalone.
3. 6:00–9:00: integracja i scenariusz demo z rozdziału 9 planu. Każdy krok poprawia
   jego właściciel.
4. 9:00–11:00: B robi próbę demo i nagranie zapasowe, A kończy prezentację.
5. 11:45: prezentacja wysłana mailem.

**Kolejność cięć przy opóźnieniu:** B8 (mapa), potem B5 (walidacja), potem B6
(odnawianie), potem zapowiedzi z B2.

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
   [`technologie.md`](../docs/technologie.md#typy-zdarzeń)). To najważniejszy kontrakt.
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

Aktualny scenariusz jest w [`finalny_plan.md`](finalny_plan.md), rozdział 9.
Poniżej wersja pierwotna, poprawiona o zmiany z planu:

1. Laptop A: zgłoszenie „Letrox 75” do punktu przy domu na Żoliborzu (P04),
   z hasłem odbioru.
2. Wymiana przez Bluetooth (pomost RFCOMM, Linux): laptop B dostaje zgłoszenie
   i powiadomienie „to jest na Twojej trasie”.
3. Dyżurny wydaje paczkę kurierowi głównemu; rezerwowy widzi „nie jedź”.
4. Dyżurny: „Przyjęte do punktu” → oś czasu na laptopie A się aktualizuje.
5. „Internet wrócił” → 2 serwery, jeden wyłączony na żywo, a wszystko dalej działa.
