# best_hacking_league

Repo na hackaton Best Hacking League.

Pomoc sąsiedzka w kryzysie, gdy nie działają służby ani internet: ludzie przewożą rzeczy przy okazji swoich codziennych tras. Założenia projektu: [`ustalenia.md`](ustalenia.md).

## Jak uruchomić

```
cd app
flutter pub get
flutter run -d linux      # albo: -d windows
```

Pierwsze uruchomienie na nowym komputerze wymaga jednorazowych kroków z [`app/README.md`](app/README.md).

| Folder | Co tam jest |
|---|---|
| [`app/`](app/README.md) | aplikacja we Flutterze |
| [`docs/`](docs/) | [technologie](docs/technologie.md) i [podział pracy](docs/podzial-pracy.md) |
| [`map/`](map/README.md) | prototyp mapy w przeglądarce i dane przykładowych punktów |


## Przykłady kryzysów, w których działa nasza apka, na pitch.

### 1. Walencja, listopad 2024

Dwa tygodnie po powodzi w zalanych miasteczkach pod Walencją pracują pielęgniarki i lekarze, którzy przyjechali jako wolontariusze. Zajmują się głównie przewlekle chorymi: ludźmi na lekach przeciwzakrzepowych, z cukrzycą, z ranami. Leków przychodzi wystarczająco dużo, zwłaszcza insulin i heparyn, ALE brakuje organizacji, żeby je rozdać. Nie wiadomo, gdzie są potrzebujące osoby.

Źródło: [EFE / Infobae](https://www.infobae.com/espana/agencias/2024/11/10/asistencia-sanitaria-sobre-el-terreno-lo-siguiente-que-hace-mucha-falta-son-psicologos/)

### 2. Mariupol, marzec 2022

Miasto jest oblężone czwarty tydzień. Aleksandra stoi przed blokiem, który spłonął razem z jej mieszkaniem. Jej mąż chorował na cukrzycę. W czwartek do ich dzielnicy pierwszy raz dojechała pomoc humanitarna. Kobieta mówi, że gdyby dożył tego dnia, toby żył. Zapadł w śpiączkę i zmarł. Leży w klombie. Jego krewni w Rosji jeszcze nie wiedzą. Tygodniami nikt nie mógł ani wezwać pomocy, ani zapytać sąsiadów o insulinę.

Źródło: [Reuters / Euronews](https://www.euronews.com/2022/03/25/uk-ukraine-crisis-mariupol-aid)

### 3. Karolina Północna, październik 2024

Po huraganie Helene zdrowi wychodzą z gór pieszo albo wycinają sobie drogę piłami. Chorzy i starsi zostają: nie mają jak chłodzić insuliny ani naładować aparatów tlenowych. W Asheville wolontariusze spotykają się codziennie na parkingu przed siłownią, ładują wiadra i beczkowozy, po czym objeżdżają osiedla, sprawdzając, kto tam jeszcze jest. Tak wygląda system informacji w kryzysie: ktoś musi osobiście zapukać do każdych drzwi, nie wiadomo gdzie czekają potrzebujący. Pomoc sprawdza wszystkie miejsca i nie dochodzi na czas.

Źródło: [WUNC / NC Health News](https://www.wunc.org/2024-10-13/helene-disabled-seniors-vulnerable-water-western-nc)






## Zakres: tylko leki ratujące i podtrzymujące życie

Ograniczamy się do leków ratujących i podtrzymujących życie. W formularzach „Potrzebuję" i „Posiadam" da się zaznaczyć wyłącznie pozycje z listy poniżej: nie ma kategorii, podkategorii ani wpisywania własnej nazwy. Wody, jedzenia i innych rzeczy aplikacja nie obsługuje.

Lista (85 pozycji), w kodzie w `app/lib/ui/lista_lekow.dart`:

insulina, salbutamol, lewetyracetam, kwas walproinowy, karbamazepina, lamotrygina, hydrokortyzon, prednizon, takrolimus, cyklosporyna, mykofenolan mofetylu, warfaryna, acenokumarol, rywaroksaban, apiksaban, dabigatran, klopidogrel, kwas acetylosalicylowy, furosemid, torasemid, metoprolol, bisoprolol, lewotyroksyna, glukagon, glukoza, metformina, gliklazyd, glimepiryd, empagliflozyna, dapagliflozyna, nitrogliceryna, amiodaron, digoksyna, ramipryl, peryndopryl, enalapryl, losartan, walsartan, amlodypina, spironolakton, eplerenon, enoksaparyna, budezonid, flutykazon, formoterol, salmeterol, ipratropium, tiotropium, lewodopa + karbidopa, lewodopa + benserazyd, pirydostygmina, diazepam, midazolam, desmopresyna, tiamazol, kwetiapina, olanzapina, rysperydon, arypiprazol, lit, klozapina, sertralina, escitalopram, wenlafaksyna, amoksycylina, amoksycylina + kwas klawulanowy, doksycyklina, cefuroksym, tenofowir, lamiwudyna, dolutegrawir, ryfampicyna, izoniazyd, doustne płyny nawadniające (ORS), adrenalina, paracetamol, ibuprofen, omeprazol, pantoprazol, latanoprost, tymolol, atorwastatyna, rozuwastatyna, metadon, morfina.


## Ekrany

### Ekran startowy

Czarne tło (`app/lib/ui/ekran_startowy.dart`). Na górze ramka **Moje zadanie**, pod nią cztery przyciski, z których każdy otwiera osobną stronę.

Ramka pokazuje najbliższe zadanie tej osoby, liczone ze zdarzeń:

- „Trwa Twój dyżur" albo „Masz dyżur za 2 h", gdy zapisała dyżur,
- „Przewieź paczkę: A → B", gdy kliknęła „Biorę" (tego przycisku jeszcze nie ma, więc na razie się nie pojawia),
- „Brak zadań teraz" w pozostałych przypadkach.

Przyciski:

- **Potrzebuję leku** (bordowy) – Proszę, aby ktoś przywiózł mi go do domu
- **Mam lek** ♥ – Oddam nadmiar komuś, kto go potrzebuje
- **Edytuj rutyny** ♥ – Trasy, którymi i tak jeżdżę i mogę coś przewieźć
- **Dyżur w punkcie** ♥ – Wydaję i przyjmuję paczki w wybranych godzinach

### Formularze

Każdy formularz zapisuje jedno zdarzenie (patrz „Trzymanie danych" niżej) i wraca na ekran startowy.

| Przycisk | Plik w `app/lib/ui/` | Co się wpisuje albo wybiera | Zapisywane zdarzenie |
|---|---|---|---|
| Potrzebuję leku | `potrzebuje_formularz.dart` | lek (lista z wyszukiwaniem), adres domu, pilność, ważność 24/48/72 h | `TrescZlecenie` |
| Mam lek | `posiadam_formularz.dart` | lek (lista z wyszukiwaniem), ilość | `TrescMamNadmiar` |
| Edytuj rutyny | `edytuj_rutyny_formularz.dart` (lista) i `dodaje_rutyne_formularz.dart` (jedna rutyna) | lista moich rutyn z „Edytuj" i „Usuń" oraz „Dodaj rutynę"; w formularzu: nazwa, dni tygodnia, skąd, dokąd, odjazd, przyjazd | `TrescRutyna`; usunięcie to `TrescRezygnacja`, a edycja to rezygnacja ze starej i nowa rutyna |
| Dyżur w punkcie | `pomoc_w_punkcie_formularz.dart` | punkt, dzień, godziny od–do | `TrescDyzur` |

Uwagi do stanu obecnego:

- Lek wybiera się z jednej listy (`lista_lekow.dart`, patrz „Zakres" wyżej). Lista zawiera nazwy substancji bez dawek, więc formularz nie pyta jeszcze o dawkę.
- Każde zlecenie zapisuje się z kategorią „leki"; pozostałe kategorie z modelu zdarzenia nie są używane.
- „Potrzebuję leku" nie pyta o ilość ani o punkt: cel dostawy to adres wpisany tekstem. Model zlecenia wymaga współrzędnych domu, więc do czasu wyboru na mapie zapisuje się w nich środek Warszawy.
- „Mam lek" nie pyta o punkt ani termin; te pola w `TrescMamNadmiar` są opcjonalne i zostają puste.
- „Moje rutyny" to rutyny zapisane na tym urządzeniu od uruchomienia aplikacji; rutyn z danych demo (Anna, Tomek…) tam nie ma, bo mają innych autorów.
- Zapisanych zgłoszeń, nadmiarów i dyżurów nie da się jeszcze nigdzie obejrzeć ani usunąć.

Wygląd budujemy z własnych komponentów w `app/lib/ui/components/` (duży przycisk wyboru, przycisk opcji, pole tekstowe, wybór jednokrotny z wyszukiwaniem, szablon strony formularza). Spis: [`app/lib/ui/README.md`](app/lib/ui/README.md).

### Jeszcze niezaimplementowane

**Powiadomienie do dawcy:**
Czy masz dalej X (np. Letrox 75) i możesz zanieść je do punktu [PUNKT] do [GODZINA]?

- TAK → zanoszę i klikam „Zostawiłem w punkcie"
- NIE → pytanie idzie do następnego dawcy

**Powiadomienie do kuriera z rutyną:**
Czy możesz w czwartek w swojej rutynie zabrać paczkę [KOD] z punktu [A] do punktu [B]?

- TAK → zabieram
- NIE → pytanie idzie do następnej osoby

Jeśli po drodze okaże się, że paczka jest nadmiarowa, bo ktoś już to dostarczył, zostaje w punkcie, w którym jest, jako zapas dla następnej osoby.

Dostawa jest zawsze do domu odbiorcy (chory albo boi się wyjść). Ostatni odcinek prowadzi z punktu najbliżej odbiorcy do jego domu, a adres widzi tylko kurier tego odcinka.

**Potwierdzenie odbioru:**
Tak, dostałem to do domu.

Nie ma też jeszcze osi czasu zamawiającego, ekranu kuriera ani paska synchronizacji.


## Trzymanie danych

**Na potrzeby demo trzymanie danych zostaje tak, jak jest teraz: w pamięci programu, bez bazy SQLite.**

### Jak to działa

- **Wszystko jest zdarzeniem.** Aplikacja nie ma tabel z rutynami czy zgłoszeniami, tylko jedną listę małych, niezmiennych zdarzeń. Zdarzenia się nie edytuje ani nie kasuje; zmiana to nowe zdarzenie.
- **Format** jest w `app/lib/dane/zdarzenie.dart`. Każde `Zdarzenie` ma: `id`, `typ`, `autor`, `idZgloszenia`, `tresc`, `utworzono`, `wazneDo`, `priorytet`. Pole `tresc` zależy od typu (`TrescRutyna`, `TrescDyzur`, `TrescZlecenie`, `TrescMamNadmiar` i inne), a każda treść umie się zapisać do JSON i z niego wczytać.
- **Miejsce zapisu** to `MagazynZdarzen` z `app/lib/dane/magazyn_zdarzen.dart`. Działa jedna implementacja, `MagazynWPamieci`: zwykły słownik „ID → zdarzenie" w pamięci programu. Cała aplikacja dostaje go przez `provider` (ustawiane w `app/lib/main.dart`).
- **Dane startowe.** Przy uruchomieniu `main.dart` wczytuje dane demo z `app/lib/dane/dane_demo.dart`: 10 punktów przekazania, 7 rutyn i 8 dyżurów. Mają stałe ID (`demo-...`), więc na każdym laptopie są identyczne.
- **Zapis z formularza** idzie przez `zapiszIWroc` w `app/lib/ui/zapis.dart`, które tworzy `Zdarzenie.nowe(...)` i woła `magazyn.dodaj(...)`. Dodanie zdarzenia o ID, które już jest, nic nie zmienia.
- **Autor zdarzenia** to losowe ID tego urządzenia (`app/lib/dane/urzadzenie.dart`), nadawane przy każdym uruchomieniu.
- **Skrót bazy** do synchronizacji to SHA-256 z posortowanych ID zdarzeń (`skrotZbioru`). Dwa urządzenia z tymi samymi zdarzeniami mają ten sam skrót.

### Dlaczego to wystarczy na demo

Ekrany, logika i synchronizacja korzystają tylko z interfejsu `MagazynZdarzen`. Bazę SQLite można dołożyć później jako drugą implementację tego interfejsu, bez zmian w reszcie aplikacji.

### O czym pamiętać na demo

- **Zamknięcie aplikacji kasuje dane.** Laptop odzyska je od drugiego przy synchronizacji, poza własnymi zdarzeniami, których nie zdążył nikomu przekazać.
- **Po ponownym uruchomieniu laptop ma nowe ID**, więc swoje wcześniejsze zdarzenia traktuje jak cudze. W trakcie demo nie restartujemy aplikacji.
- **„Moje nadmiary z ilością" i „zadania, które zadeklarowałem"** nie mają własnych tabel. Wylicza się je ze zdarzeń: z moich `TrescMamNadmiar` oraz z moich `TrescBiore`, które nie zostały jeszcze zamknięte.


## Stack technologiczny

Pełny opis i uzasadnienia: [`docs/technologie.md`](docs/technologie.md). Podział pracy: [`docs/podzial-pracy.md`](docs/podzial-pracy.md). Poniżej stan na dziś.

| Warstwa | Stan |
|---|---|
| Aplikacja | Flutter (język Dart). Demo na laptopach (Linux, Windows), docelowo ten sam kod na Androidzie. iPhone poza zakresem (ograniczenia Bluetootha w tle). |
| Dane | lista zdarzeń w pamięci (`MagazynWPamieci`); SQLite dopiero po demo |
| Stan aplikacji | pakiet `provider` |
| Komunikacja | jest tylko interfejs `Transport` (`app/lib/komunikacja/transport.dart`). Plan na demo: sieć lokalna bez internetu i przycisk „laptopy są blisko", który udaje spotkanie dwóch urządzeń. Na telefonach docelowo Google Nearby Connections (Bluetooth i Wi-Fi Direct). |
| Trasy A→B | jest interfejs `Planer` i atrapa bez przesiadek (`app/lib/logika/planer.dart`). Docelowo algorytm CSA (Connection Scan Algorithm, wyszukiwanie połączeń z przesiadkami). |
| Mapa | jeszcze nie ma we Flutterze. Plan: pakiet `flutter_map` z mapą offline z danych OpenStreetMap; szczegóły w [`map/README.md`](map/README.md). |
| Inne pakiety | `uuid` (ID zdarzeń i urządzenia), `crypto` (skrót bazy), `latlong2` (współrzędne) |
