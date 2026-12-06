# best_hacking_league

Repo na hackaton Best Hacking League.

Pomoc sąsiedzka w kryzysie, gdy nie działają służby ani internet: ludzie przewożą rzeczy przy okazji swoich codziennych tras. Założenia projektu: [`ustalenia.md`](ustalenia.md).

## Stan na 1:17 (niedziela)

**Co działa w interfejsie.** Ekran startowy z ramką „Moje zadanie" i cztery formularze: „Potrzebuję leku", „Mam lek", „Edytuj rutyny" (dodawanie, edycja, usuwanie) i „Dyżur w punkcie". Każdy zapisuje dane w pamięci aplikacji, więc znikają po jej zamknięciu; nie ma jeszcze listy zgłoszeń, ekranu kuriera ani osi czasu.

**Bluetooth.** Wymiana danych między laptopami jest napisana i przechodzi testy automatyczne po sieci lokalnej, ale nikt jeszcze nie sprawdził jej przez prawdziwy Bluetooth między dwoma laptopami. Kod wymiany nie jest jeszcze w repo: przed testem trzeba go scommitować i wypchnąć z laptopa Ani, a na drugim laptopie pobrać gałąź `UI_szkielet`.

**Jak przetestować Bluetooth.** Sparuj dwa laptopy z Linuksem w ustawieniach Bluetootha, na obu uruchom `cd app && flutter pub get && flutter run -d linux`, na jednym wypełnij „Potrzebuję leku" i kliknij napis „Bluetooth: …" na dole ekranu; na drugim powinno pojawić się „Ostatnio odebrane: Potrzebny lek: …". Jeśli na drugim laptopie nie ma Fluttera, zamiast aplikacji uruchom tam `python3 app/pomost/pomost_bluetooth.py --samodzielnie`.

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

- **Potrzebuję leku** (bordowy) – Potrzebuję, aby ktoś przywiózł mi LEK do domu
- **Mam lek** ♥ – Mam lek do oddania
- **Edytuj rutyny** ♥ – Trasy, którymi i tak jeżdżę i mogę coś przewieźć
- **Dyżur w punkcie** ♥ – Zgłaszam się do pilnowania punktu paczkowego jako wolontariusz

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

Nie ma też jeszcze osi czasu zamawiającego ani ekranu kuriera.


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


## Wymiana danych przez Bluetooth

Dwa laptopy z Linuksem wymieniają zdarzenia przez Bluetooth, bez internetu i bez Wi-Fi. Aplikacja robi to sama co ok. 10 sekund; kliknięcie napisu „Bluetooth: …" na dole ekranu startowego wymusza wymianę od razu.

### Jak to działa

- Dart nie ma gniazd Bluetooth, więc aplikacja uruchamia w tle mały skrypt w Pythonie, `app/pomost/pomost_bluetooth.py` („pomost"), i rozmawia z nim liniami JSON. Skrypt używa tylko biblioteki standardowej.
- Pomost otwiera serwer Bluetooth (RFCOMM, kanał 4) i co wymianę łączy się ze sparowanymi komputerami i telefonami. Myszki, klawiatury i słuchawki pomija.
- Jedna wymiana: skrót bazy → jeśli różny, listy ID → brakujące zdarzenia w obie strony, zamknięcia (dostarczone, anulowane) pierwsze. Gdy skróty są równe, nic nie jest przesyłane.
- Po stronie aplikacji: `app/lib/komunikacja/bluetooth_transport.dart` (implementacja interfejsu `Transport`) i `synchronizator.dart` (zegar i stan dla ekranu).

### Uruchomienie na dwóch laptopach

1. Sparuj laptopy w ustawieniach Bluetootha (raz). Nie muszą być „połączone", wystarczy sparowanie.
2. Na obu: `cd app && flutter pub get && flutter run -d linux`.
3. Na dole ekranu startowego powinno być „Bluetooth: szukam drugiego laptopa…", a po chwili nazwa drugiego laptopa i godzina ostatniej wymiany.
4. Na jednym laptopie wypełnij „Potrzebuję leku". W ciągu ok. 10 s na drugim rośnie liczba zdarzeń i pojawia się „Ostatnio odebrane: Potrzebny lek: …".

Dowód, że to Bluetooth: wyłącz Wi-Fi na obu laptopach, wymiana działa dalej. Wyłącz Bluetooth na jednym, wymiana staje; po włączeniu zaległe zdarzenia dochodzą same.

### Laptop bez Fluttera (tryb awaryjny)

Wystarczy Python i sparowany Bluetooth. Skopiuj sam plik `app/pomost/pomost_bluetooth.py` i uruchom:

```
python3 pomost_bluetooth.py --samodzielnie
```

W terminalu można wtedy wpisywać:

```
potrzebuje insulina | ul. Mickiewicza 27 m. 3
mam salbutamol 2
lista
wymiana
```

Zdarzenia mają ten sam format co w aplikacji, więc laptop z aplikacją widzi je normalnie.

### Opcje (zmienne środowiskowe aplikacji)

| Zmienna | Do czego |
|---|---|
| `POMOC_SASIEDZI=CC:15:31:06:D6:1D` | wymieniaj się tylko z podanymi adresami (po przecinku), zamiast ze wszystkimi sparowanymi |
| `POMOC_TCP_PORT=4000` | dodatkowo serwer w sieci lokalnej; sąsiad podaje wtedy adres `tcp:IP:4000` |
| `POMOC_BEZ_BLUETOOTH=1` | tylko sieć lokalna, bez Bluetootha |

Dwie kopie aplikacji na jednym laptopie (do prób bez drugiego komputera):

```
POMOC_BEZ_BLUETOOTH=1 POMOC_TCP_PORT=4001 POMOC_SASIEDZI=tcp:127.0.0.1:4002 flutter run -d linux
POMOC_BEZ_BLUETOOTH=1 POMOC_TCP_PORT=4002 POMOC_SASIEDZI=tcp:127.0.0.1:4001 flutter run -d linux
```

### Ograniczenia

- Działa tylko na Linuksie (gniazda Bluetooth w Pythonie); na Windows aplikacja uruchamia się bez wymiany.
- Laptopy muszą być wcześniej sparowane. Automatycznego wykrywania nieznanych urządzeń nie ma; na telefonach tę rolę ma pełnić Google Nearby Connections.
- Odebrane dane widać na razie tylko w napisie stanu i w liczbie zdarzeń; nie ma ekranu z listą cudzych zgłoszeń.
- Sprawdzone testami automatycznymi po sieci lokalnej (ten sam pomost i protokół, bez radia). Samo połączenie Bluetooth między dwoma laptopami z aplikacją trzeba potwierdzić ręcznie.


## Stack technologiczny

Pełny opis i uzasadnienia: [`docs/technologie.md`](docs/technologie.md). Podział pracy: [`docs/podzial-pracy.md`](docs/podzial-pracy.md). Poniżej stan na dziś.

| Warstwa | Stan |
|---|---|
| Aplikacja | Flutter (język Dart). Demo na laptopach (Linux, Windows), docelowo ten sam kod na Androidzie. iPhone poza zakresem (ograniczenia Bluetootha w tle). |
| Dane | lista zdarzeń w pamięci (`MagazynWPamieci`); SQLite dopiero po demo |
| Stan aplikacji | pakiet `provider` |
| Komunikacja | Bluetooth między laptopami z Linuksem: `BluetoothTransport` + pomost w Pythonie (patrz „Wymiana danych przez Bluetooth"). Ten sam pomost umie sieć lokalną (TCP) jako plan B. Na telefonach docelowo Google Nearby Connections (Bluetooth i Wi-Fi Direct). |
| Trasy A→B | jest interfejs `Planer` i atrapa bez przesiadek (`app/lib/logika/planer.dart`). Docelowo algorytm CSA (Connection Scan Algorithm, wyszukiwanie połączeń z przesiadkami). |
| Mapa | jeszcze nie ma we Flutterze. Plan: pakiet `flutter_map` z mapą offline z danych OpenStreetMap; szczegóły w [`map/README.md`](map/README.md). |
| Inne pakiety | `uuid` (ID zdarzeń i urządzenia), `crypto` (skrót bazy), `latlong2` (współrzędne) |
