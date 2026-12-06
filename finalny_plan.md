# Finalny plan aplikacji

Ujednolicony plan po debacie z 2026-12-05 (`debata.md` na gałęzi `praca_nad_mapa`).
Zastępuje sprzeczne fragmenty w `ustalenia.md`, `README.md`, `docs/` i `map/README.md`.
Gdy coś się nie zgadza, **wygrywa ten plik**. Lista rzeczy do poprawienia w repo
jest na końcu.

**Zakres: tylko leki.** Inne produkty (woda, jedzenie, rzeczy dla dziecka) wrócą później
jako ta sama sztafeta z innym źródłem (magazyn pomocy zamiast apteki).

## 1. Pomysł w jednym akapicie

Pomoc sąsiedzka w kryzysie bez internetu i bez służb (powódź, blackout, zima stulecia).
**Leki w kryzysie są, brakuje ich rozwiezienia** (Walencja 2024). Apteki wydają leki,
a ludzie przewożą paczki przy okazji tras, które i tak robią (rutyny), sztafetą przez
stałe **punkty przekazania** z dyżurami. Dane rozchodzą się bez serwera: telefony
wymieniają się nimi przy spotkaniach, a ludzie z rutynami przenoszą je między
punktami (store-carry-forward, jak DakNet). Gdy wraca internet, serwer jest tylko
kolejnym partnerem wymiany.

Model zagrożenia: **klęski żywiołowe i blackouty, nie wojna**. System służy
potrzebom „na dziś i jutro”, to **godziny, czasem dni**, nie minuty. Nie zastępuje 112.

## 2. Leki

| | |
|---|---|
| Co obejmuje | leki na receptę i bez recepty, wyroby apteczne (np. paski do glukometru, opatrunki) |
| **Źródło** | **tylko apteka** (punkt przekazania kategorii `apteka`) |
| Kto wydaje | farmaceuta (dyżurny punktu-apteki) |
| Pola zgłoszenia | lek ze wspólnego słownika (nazwa, substancja, dawka, np. „Letrox 75”), liczba opakowań |
| Czego nie ma | leków kontrolowanych (opioidy, benzodiazepiny) na liście, prywatnych dawców |
| Pakowanie | apteka pakuje i opisuje paczkę (nazwa, dawka, data ważności, kod paczki) |

**Dlaczego tylko apteki:** obrót lekami w Polsce to sprawa aptek. Prywatni dawcy
otwierali pytania o podróbki, przechowywanie, dawki i odpowiedzialność (K5 w debacie),
a ludzie w kryzysie raczej chomikują leki, niż je oddają (K12).

**Recepty:** aplikacja nie przenosi PESEL-u ani kodów e-recept. Weryfikacja recepty
należy do farmaceuty, poza aplikacją. *Do sprawdzenia przed pitchem:* czy w nagłym
zagrożeniu zdrowia farmaceuta może sam wydać lek na receptę („recepta farmaceutyczna”)
i jak apteki działają przy awarii systemu e-recept.

**Słownik leków:** zgłoszenie wybiera lek ze wspólnego słownika wgranego w aplikację
(nazwa, substancja czynna, dawka, postać, flaga „kontrolowany”; źródło: Rejestr
Produktów Leczniczych). Wolny tekst nie dałby się porównać z inwentarzem aptek.

## 3. Role

| Rola | Kto | Co robi w aplikacji |
|---|---|---|
| **Zgłaszający** | chory albo ktoś w jego imieniu (sąsiad, dyżurny przepisujący kartkę) | wysyła zgłoszenie, patrzy na oś czasu, odbiera paczkę w punkcie docelowym |
| **Apteka** | farmaceuta, czyli dyżurny punktu-apteki | prowadzi inwentarz, na powiadomienie „Spakuj” pakuje lek i przyjmuje paczkę do swojego punktu |
| **Dyżurny punktu** | wolontariusz na zmianie | **jako jedyny zapisuje ruch paczek**: przyjmuje paczkę do punktu, wydaje ją kurierowi albo odbiorcy |
| **Kurier** | ktoś z rutyną | wpisuje rutynę, odpowiada „Biorę” / „Nie dam rady” na powiadomienie, przewozi paczkę |

**Zasada: punkt jest jedynym świadkiem ruchu paczki.** Wszystkie zdarzenia o tym, gdzie
jest paczka (przyjęta, wydana, dostarczona), tworzy dyżurny punktu po wpisaniu kodu paczki.
Kurier niczego nie potwierdza przy przekazaniu. Dzięki temu:
- punkt wydaje paczkę dokładnie raz, więc dwóch kurierów nie może jej wziąć (K1),
- rozładowany telefon kuriera nie gubi informacji o paczce,
- w docelowym modelu bezpieczeństwa wystarczy certyfikat dyżurnego (rozdział 7).

Koszt: dyżurny wpisuje kod przy każdym przyjęciu i wydaniu.

## 4. Wybór apteki: inwentarz w aplikacji, wygrywa najbliższa

Zgłaszający **niczego nie wybiera**, a farmaceuta **nie odpowiada na każde zgłoszenie**.
Aplikacja apteki pamięta inwentarz i sama zgłasza gotowość. Farmaceuta dostaje
powiadomienie dopiero wtedy, gdy ma coś fizycznie spakować.

### Inwentarz

- Aplikacja apteki trzyma **lokalną listę leków**: lek ze słownika, ilość opakowań.
  Wprowadzana raz (przed kryzysem eksport z systemu aptecznego do pliku, w kryzysie
  ręcznie najważniejsze pozycje), potem aktualizowana.
- Inwentarz **nie krąży po sieci**. W danych pojawia się tylko GOTOWOŚĆ do konkretnego
  zgłoszenia, więc stany magazynowe aptek nie wyciekają.
- **Dostępna ilość = stan − rezerwacje.** Każda wysłana GOTOWOŚĆ rezerwuje opakowania,
  więc to samo pudełko nie zostanie obiecane dwóm osobom. Przyjęcie paczki do punktu
  zdejmuje je ze stanu, wycofanie zwalnia rezerwację.
- Inwentarz się starzeje, bo apteka sprzedaje też przy ladzie. Dlatego przy każdej
  pozycji jest przycisk „skończył się”, a powiadomienie „Spakuj” ma opcję „nie mam”
  (wtedy przejmuje następna apteka).
- Inwentarz pasuje do zgłoszenia po **substancji czynnej i dawce**, więc zamiennik też
  się liczy. O wydaniu zamiennika decyduje farmaceuta przy pakowaniu.

### Reguła

1. Zgłoszenie dociera do aplikacji apteki. Aplikacja **sama** sprawdza: apteka ma
   teraz dyżur, ma lek w dostępnej ilości i ma trasę do punktu docelowego (lokalny CSA).
   Jeśli tak, wysyła **GOTOWOŚĆ** i rezerwuje lek. Jeśli nie, nic nie robi.
2. **Pierwszeństwo ma apteka najbliżej punktu docelowego**, w linii prostej, ze
   współrzędnych z wgranej listy punktów. Remis rozstrzyga mniejsze ID punktu.
   Odległość w linii prostej jest deterministyczna, a najszybsza trasa zależałaby od
   tego, które rutyny zna dany telefon.
3. **Czas czekania zależy od odległości:** `min(1 h, 5 min × km do punktu docelowego)`,
   liczony od wysłania własnej GOTOWOŚCI, według własnego zegara (K9).
4. GOTOWOŚĆ bliższej apteki **nie wycofuje** dalszej, tylko przesuwa jej termin na
   „termin bliższej + 15 min”. Jeśli bliższa apteka nie nada, przejmuje następna.
5. Gdy czas minie, a nikt nie nadał, farmaceuta dostaje **„Spakuj”**: pakuje lek, pisze
   kod paczki i przyjmuje ją do swojego punktu (PRZEKAZANE). Od tej chwili wybór jest
   ostateczny, a paczka wchodzi do sztafety.
6. Apteka, która zobaczy PRZEKAZANE tego zgłoszenia w innej aptece, **wycofuje się
   automatycznie** i zwalnia rezerwację. Jeśli farmaceuta zdążył spakować lek, dostaje
   „Nie wysyłaj, odłóż na półkę”.

Przykład z demo (punkt docelowy P04, Żoliborz): Grochów (P10, 8,4 km) czeka 42 min,
Kabaty (P01, 16,3 km) 60 min. Grochów nadaje pierwszy, Kabaty mają 18 min, żeby się
o tym dowiedzieć i wycofać.

### Ograniczenia

- **Jednoznaczność nie jest pełna.** Dane idą przez miasto 1–2 h, a marginesy między
  aptekami to minuty. Dwie apteki, które nie dowiedziały się o sobie na czas, nadadzą
  dwie paczki. Koszt: nadmiarowe opakowanie, które zostaje jako zapas w punkcie,
  a nie pacjent bez leku. Większy mnożnik (np. 10 min/km) zmniejsza ryzyko kosztem czasu.
- **Najbliższa w linii prostej nie musi być najszybsza** (np. za rzeką). Warunek
  „mam trasę” odcina apteki bez żadnej trasy.
- **Nikt nie ma leku albo trasy:** po 1 h bez GOTOWOŚCI zgłaszający dostaje szczery
  komunikat (K16): „Żadna apteka jeszcze nie potwierdziła. Nie czekaj: najbliższa apteka
  to X. W zagrożeniu życia dzwoń na 112.” Zgłoszenie żyje dalej, więc późniejsza
  GOTOWOŚĆ też je obsłuży.

## 5. Sztafeta

### Pojęcia

- **Rutyna** to stały przejazd kuriera: z punktu A do punktu B, w wybrane dni tygodnia,
  odjazd i przyjazd o stałej godzinie. Formularz rutyny wybiera punkty na mapie (K4).
- **Kurs** to jedno wystąpienie rutyny w konkretnym dniu, np. „Anna, P02 → P03,
  12:15–12:40, 7 grudnia”. Kursy są rozkładem jazdy dla CSA.
- **Odcinek** to przewóz paczki jednym kursem z punktu do punktu.
- **Stan paczki** wynika ze zdarzeń dyżurnych:
  - **w punkcie X**: ostatnie zdarzenie to PRZEKAZANE w X (w aptece = nadana),
  - **u kuriera**: ostatnie zdarzenie to ODEBRANE z X (wydana kurierowi danego kursu),
  - **dostarczona**: DOSTARCZONE w punkcie docelowym (wydana zgłaszającemu).

### Rutyny: ważność i odnawianie

- Rutyna ma **stałe ID kursu i numer wersji** nadawany przez autora. Stan bierze
  najwyższą wersję, nie najnowszą według zegara (K9, K15).
- **Rutyna jest ważna 7 dni.** Aplikacja aktywnego kuriera sama odnawia ją co 2 dni
  (nowa wersja z tym samym ID kursu), dopóki kurier jej nie wyłączy. Kto przestał
  używać aplikacji, po tygodniu znika z rozkładu jazdy i CSA przestaje go wybierać.
- Kurier może rutynę **wstrzymać** („w tym tygodniu nie jeżdżę”) albo usunąć:
  ANULOWANE z ID kursu.
- Gdy kurier dwa razy z rzędu nie zareaguje na powiadomienie, jego aplikacja pyta:
  „Czy dalej jeździsz tą trasą?”. „Nie” wstrzymuje rutynę.

### Kto ma wziąć paczkę: główny i rezerwowy

Nikt nie rozsyła zadań. **Każdy telefon liczy sam, z tych samych reguł**, za każdym razem,
gdy dostanie nowe zdarzenie:

1. Dla każdej paczki leżącej w punkcie X: CSA z X do punktu docelowego, od chwili
   „teraz − 30 min” (tolerancja na spóźnienie kuriera). Kurs jest dopuszczalny, gdy
   w chwili odjazdu X ma dyżur, a w chwili przyjazdu ma go punkt końcowy kursu.
2. Z najlepszej trasy liczy się tylko **pierwszy odcinek**. Jego kurs to **kurs główny**.
3. CSA jeszcze raz, z wykluczeniem kursu głównego. Pierwszy kurs tej trasy to
   **kurs rezerwowy**.
4. Wykluczone dla tej paczki są kursy, których kurier kliknął „Nie dam rady”
   (REZYGNACJA z ID kursu i dniem).
5. Remisy rozstrzyga kolejno: wcześniejszy przyjazd do celu, mniej przesiadek,
   wcześniejszy odjazd, mniejsze ID kursu. Telefony z tymi samymi zdarzeniami wskażą
   tych samych kurierów.

Pełna trasa służy tylko do szacowania czasu dostawy na osi czasu.
**Wiąże wyłącznie najbliższy odcinek**, a w każdym kolejnym punkcie liczymy od nowa
na świeższych danych.

### Powiadomienia

Telefon pokazuje powiadomienie tylko wtedy, gdy kurs główny albo rezerwowy jest
kursem jego właściciela. Inni wożą te same dane po cichu.

- **Główny:** „Jutro o 12:15 jedziesz z P02 do P03. Zabierzesz paczkę P10-K7B?”
  - **Biorę**: zdarzenie BIORĘ (z ID kursu). To tylko zapowiedź: oś czasu pokazuje
    „Kurier potwierdził”, a rezerwowy wie, że jest zapasowy.
  - **Nie dam rady**: REZYGNACJA. Kurs wypada, wszyscy liczą od nowa i jest nowy główny.
- **Rezerwowy:** „Zapasowo: jeśli o 12:30 w P02 będzie leżeć paczka P10-K7B, weź ją
  do P03.” Rezerwowy nie musi niczego klikać, po prostu przychodzi do punktu, jeśli
  i tak tam będzie.

### Zapowiedź dla dalszych odcinków

Wiąże tylko najbliższy odcinek, ale kurier dalszego odcinka musi wiedzieć, że ma
**zajrzeć do punktu**, który na co dzień może tylko mijać. Inaczej przejdzie obok,
a paczka poczeka na następny kurs, czasem do jutra.

- Każdy telefon i tak liczy pełną trasę dla osi czasu. Jeśli kurs właściciela telefonu
  jest na tej trasie (poza pierwszym odcinkiem) i odjeżdża w ciągu **24 h**, telefon
  pokazuje cichą zapowiedź: „Prawdopodobnie w czwartek o 16:00 w P03 będzie paczka na
  Twoją trasę. Zajrzyj do punktu.”
- Zapowiedź **niczego nie wiąże** i nie wymaga reakcji. Wiążące jest dopiero zwykłe
  powiadomienie, gdy paczka dotrze do punktu, albo lista „Do wydania” u dyżurnego.
- Liczona lokalnie z tych samych danych, więc **nie potrzebuje nowego typu zdarzenia**.
  Gdy trasa się zmieni, zapowiedź po prostu znika z listy kuriera.
- Koszt: czasem fałszywy alarm (kurier zajrzy, a paczki nie ma).

### Gdy kurier wypada

- **Kurier dalszego odcinka** (paczka jeszcze do niego nie dotarła): nic się nie dzieje.
  Jego kurs był tylko w szacunku. Gdy paczka dotrze do jego punktu, trasa liczy się od
  nowa. Jeśli kurier przestał jeździć na stałe, jego rutyna wygaśnie w ciągu tygodnia
  (odnawianie wyżej).
- **Kurier bieżącego odcinka** (główny nie przyszedł): rezerwowy już wie, że może wziąć
  paczkę, a punkt wyda ją temu, kto pierwszy się zgłosi. Gdy minie „odjazd + 30 min”
  bez odbioru, kurs znika z obliczeń, bo CSA patrzy tylko na przyszłe kursy, i wszystkie
  telefony same wyznaczają nowego głównego i rezerwowego. Osobny licznik wygasania
  „Biorę” nie jest potrzebny.

### W punkcie: wydanie kurierowi

1. Kurier przychodzi do punktu X. Jego telefon synchronizuje się z urządzeniem
   dyżurnego (punkt ma stały nasłuch i zasilanie).
2. Ekran dyżurnego **„Do wydania”** pokazuje paczki z punktu, a przy każdej kursy, które
   ją dalej zabiorą: główny, rezerwowy i ewentualne inne pasujące.
3. Dyżurny wpisuje kod paczki i wybiera kurs kuriera z listy kursów odjeżdżających
   teraz z X. Powstaje **ODEBRANE** (autor: dyżurny, z ID kursu).
4. Punkt wydaje paczkę raz. Drugi kurier, który przyjdzie później, dostaje od dyżurnego
   „już wydana”, a jego telefon po synchronizacji pokazuje „nie jedź”.

### W punkcie: przyjęcie paczki

1. Kurier dojeżdża do punktu Y. Dyżurny wpisuje kod paczki i powstaje **PRZEKAZANE**
   (autor: dyżurny). Paczka jest „w punkcie Y” i wszystko liczy się od nowa.
2. **W Y nikogo nie ma:** kurier klika „Nikogo nie ma”, co tworzy PUNKT_PUSTY. To jedyne
   zdarzenie kuriera poza „Biorę” i dotyczy punktu, nie paczki. Telefon kuriera pokazuje
   najbliższy otwarty punkt. Jeśli kurier tam nie dojdzie, zabiera paczkę i zostawia ją
   przy następnym przejeździe, a do tego czasu paczka ma stan „u kuriera”.
3. Poza dyżurem paczki leżą w zamykanym miejscu właściciela punktu. Ekran dyżurnego
   **„W punkcie”** pokazuje, co powinno w nim leżeć (K10).

### Ostatni odcinek

1. PRZEKAZANE w punkcie docelowym oznacza dla zgłaszającego **„Gotowe do odbioru w P04”**.
2. Po paczkę przychodzi zgłaszający (sąsiad albo sam chory) i podaje **4-cyfrowe hasło
   odbioru**, które dostał przy zgłoszeniu (w zgłoszeniu jest tylko skrót hasła). Dyżurny
   wpisuje kod paczki i hasło, powstaje **DOSTARCZONE**.
3. Flaga **„nie mogę wyjść”**: dyżurny widzi ją na ekranie i szuka kogoś z klatki
   zgłaszającego. To najsłabsza ścieżka i mówimy o tym wprost.

### Oś czasu zgłaszającego

**Apteka potwierdziła → Nadane w aptece X → Kurier potwierdził → W drodze (X → Y) →
W punkcie Y → … → Gotowe do odbioru w P04 → Odebrane.** Każdy etap ma godzinę
(„stan na 14:05”). Szacowany czas dostawy pochodzi z pełnej trasy CSA. Gdy CSA nie
znajduje trasy albo dostawa przekracza szacunek, oś czasu mówi to wprost (K16).

### Pozostałe reguły

- **Wygasanie** (K9, K15): zdarzenie wygasa po „lokalny czas odebrania zdarzenia +
  (`wazne_do` − `utworzono`)”, więc cudzy zły zegar niczego nie usunie od razu.
  Zgłoszenie z paczką w drodze nie wygasa przed DOSTARCZONE albo ANULOWANE.
- **Kod paczki** (K10): kod apteki plus 3 losowe znaki (np. `P10-K7B`), nadawany przez
  aplikację apteki i pisany markerem na paczce.

## 6. Przepływ zgłoszenia w skrócie

1. Zgłaszający: lek ze słownika i liczba opakowań, dom na mapie (do poziomu budynku).
   Aplikacja wyznacza **punkt docelowy** (najbliższy punkt przy domu) i zapisuje go na
   stałe w zgłoszeniu (K6). Zgłaszający dostaje hasło odbioru.
2. Aplikacje aptek ustalają, która nadaje (rozdział 4).
3. Farmaceuta pakuje lek i przyjmuje paczkę do swojego punktu.
4. Sztafeta: główny lub rezerwowy kurier, wydanie i przyjęcie przez dyżurnych, od nowa
   w każdym punkcie (rozdział 5).
5. Odbiór w punkcie docelowym na hasło.

## 7. Dane i prywatność

- Jedna tabela niezmiennych zdarzeń w SQLite. Połączenie baz to suma zbiorów.
- Wymiana: skrót bazy, potem listy ID, potem brakujące zdarzenia (najpierw zamknięcia
  i PRZEKAZANE, żeby dalsze apteki szybko się wycofały). W MVP pełne listy ID.
- **Minimalizacja** (K2, K11, K14): bez nazwisk, dom zaokrąglony do budynku, rutyna
  podpisana pseudonimem, hasło odbioru tylko jako skrót, krótka ważność danych.
- **Uczciwie:** prototyp nie ma zabezpieczeń przed złośliwym użytkownikiem. Na slajdzie
  jest projekt docelowy: koordynator punktu podpisuje dyżurnemu certyfikat na zmianę.
  Ponieważ ruch paczek zapisują tylko dyżurni, certyfikat wystarczy do zabezpieczenia
  PRZEKAZANE, ODEBRANE, DOSTARCZONE, DYŻUR, PUNKT_PUSTY i GOTOWOŚCI aptek. Do tego
  szyfrowanie adresu, RODO (art. 9, DPIA, serwery w UE) i ryzyko śledzenia rutyn.

### Typy zdarzeń

| Typ w kodzie | Kto tworzy | Znaczenie |
|---|---|---|
| RUTYNA | kurier | rutyna (nowa wersja przy każdym odnowieniu) |
| DYŻUR | dyżurny | zmiana w punkcie |
| ZLECENIE | zgłaszający | zgłoszenie leku |
| OFERTA | aplikacja apteki | **GOTOWOŚĆ** apteki do nadania |
| BIORĘ | kurier | zapowiedź „zabiorę tym kursem” |
| REZYGNACJA | kurier / aplikacja apteki | „Nie dam rady” na dany kurs / wycofanie GOTOWOŚCI |
| ODEBRANE | **dyżurny** | paczka wydana kurierowi danego kursu |
| PRZEKAZANE | **dyżurny** (w aptece farmaceuta) | paczka przyjęta do punktu; w aptece = nadana |
| DOSTARCZONE | **dyżurny** punktu docelowego | paczka wydana zgłaszającemu na hasło; zamyka zgłoszenie |
| ANULOWANE | zgłaszający / kurier | anulowanie zgłoszenia albo usunięcie rutyny (ID kursu) |
| PUNKT_PUSTY | kurier | „nikogo nie ma w punkcie” |

**Usunąć z kontraktu:** WYBÓR_DAWCY i pole `doKiedy` w OFERCIE (nieużywane).

Zmiany w kontrakcie (nowe pola **opcjonalne**, zgodnie z zasadą z `app/README.md`):

| Gdzie | Pole | Po co |
|---|---|---|
| `TrescZlecenie` | `punktDocelowy` | punkt przy domu, zapisany na stałe (K6) |
| `TrescZlecenie` | `idLeku`, `ilosc` | lek ze słownika |
| `TrescZlecenie` | `nieMogeWyjsc`, `wImieniu` | flagi dla dyżurnego |
| `TrescZlecenie` | `skrotHasla` | odbiór na hasło |
| `TrescRutyna` | `idKursu`, `wersja` | odnawianie i usuwanie rutyn |
| `TrescBiore` | `idRutyny` → znaczenie: ID kursu | zapowiedź dotyczy kursu |
| `TrescOdebrane` | `idKursu` | któremu kursowi wydano paczkę |
| `TrescRezygnacja` | `idKursu`, `dzien` | „Nie dam rady” bez wcześniejszego BIORĘ |
| `domyslnaWaznosc` | RUTYNA: 30 dni → **7 dni** | martwe rutyny znikają po tygodniu |
| walidacja | OFERTA tylko z punktu `apteka`; ODEBRANE / PRZEKAZANE / DOSTARCZONE tylko od kogoś z DYŻUREM w tym punkcie | leki tylko z aptek, punkt jedynym świadkiem |

Poza zdarzeniami (tylko lokalnie, **nie** synchronizowane):
- **inwentarz** apteki: `idLeku`, `ilosc`; rezerwacje liczone ze zdarzeń GOTOWOŚĆ,
- **słownik leków** wgrany razem z listą punktów. Na demo kilkanaście pozycji.

Logika osoby 2 (czyste funkcje, łatwe do testu):
- `czyZglosicGotowosc(zgloszenie, inwentarz, dyzury, planer)`,
- `terminApteki(mojaGotowosc, gotowosciInnych, punkty)`,
- `stanPaczki(zdarzenia)`: w punkcie / u kuriera / dostarczona,
- `glownyIRezerwowy(paczka, zdarzenia, teraz, planer)`,
- `zapowiedzi(mojeKursy, paczki, zdarzenia, teraz, planer)`: kursy na dalszych odcinkach w ciągu 24 h,
- `doWydania(punkt, zdarzenia, teraz, planer)` dla ekranu dyżurnego.

`Kategoria` w kodzie zostaje, ale UI w MVP ma tylko leki.

## 8. Zakres na hackathon

**W kodzie (zamrożone):**
1. Dziennik zdarzeń (SQLite) i wymiana przez `LanTransport`, demo w łańcuchu A–B–C.
   Reguły wygasania.
2. Stan ze zdarzeń: wybór apteki, stan paczki, główny i rezerwowy kurier.
3. CSA na kursach z dyżurami, komunikat „brak trasy / brak apteki”.
4. Ekrany:
   - zgłoszenie leku (także w imieniu) i oś czasu,
   - kurier: rutyna, powiadomienie z „Biorę” / „Nie dam rady”, zapowiedzi, „Nikogo nie ma”,
   - apteka: inwentarz („skończył się”), „Spakuj” z „nadane” / „nie mam”, „Nie wysyłaj”,
   - dyżurny: „Do wydania” (kod + kurs), „Przyjmij” (kod), „W punkcie”, wydanie na hasło.
5. Mapa offline (`flutter_map`): punkty, zaznaczenie domu, wybór punktów rutyny.
6. **Zegar demo** (przycisk „+15 min”), żeby na scenie minęły czasy czekania i odjazdy.
7. Jeden serwer jako partner wymiany, **tylko jeśli 1–6 działają do 6:00**.

**Na slajdzie:** inne produkty, certyfikaty i podpisy, szyfrowanie adresu, Nearby
Connections na telefonach i iPhone, synchronizacja serwer–serwer, RODO. Liczby (czas
rozchodzenia się danych) tylko z kodu, inaczej bez liczb.

**Kolejność cięć przy opóźnieniu o 6:00:** serwer, potem ekran „W punkcie”, potem flaga
„nie mogę wyjść”, potem pytanie „czy dalej jeździsz?”, potem zapowiedzi, potem import inwentarza z pliku
(zostaje ręczne wpisanie), potem czas czekania zależny od odległości (zostaje stała 1 h).
**Nie ciąć:** wymiana A–B–C, wybór apteki, główny i rezerwowy, wydawanie przez dyżurnego,
CSA z przesiadką, oś czasu, „brak trasy”.

## 9. Scenariusz demo

Zmiany w danych demo: **Letrox 75 zamiast insuliny**, dyżur w Aptece – Grochów (P10)
i rutyna z P10 do P02, żeby dwie apteki mogły się zgłosić. Inwentarz demo: P01 i P10
mają Letrox 75. Trzy laptopy w łańcuchu A–B–C, role przełączane w aplikacji.

1. **Zgłoszenie.** Laptop A (sąsiad pani z Żoliborza): „Letrox 75, 1 opakowanie”, dom
   przy P04. Na ekranie hasło odbioru.
2. **Wybór apteki.** Apteki P01 (Kabaty, 16,3 km) i P10 (Grochów, 8,4 km) same zgłaszają
   gotowość. Zegar demo +45 min: P10 dostaje „Spakuj” i nadaje. P01 dowiaduje się
   o tym i wycofuje się sama, jej farmaceuta nic nie widzi.
3. **Główny i rezerwowy.** Paczka jedzie do P02. Na odcinek P02 → P03 Anna (12:15) dostaje
   powiadomienie główne i klika „Biorę”, a Bartek (12:30) zapasowe. Marek (P03 → P04)
   od razu widzi zapowiedź „dziś o 16:00 zajrzyj do P03”.
4. **Kurier wypada.** Anna nie przychodzi. Bartek zjawia się w P02 o 12:30, dyżurny wydaje
   mu paczkę. Gdy laptop Anny się zsynchronizuje, pokazuje „nie jedź, paczkę wziął inny
   kurier”.
5. **Do celu.** Marek P03 → P04. Oś czasu na laptopie A pokazuje każdy etap z godziną.
6. **Odbiór.** Sąsiad podaje hasło, dyżurny P04 wydaje paczkę i zgłoszenie się zamyka.
7. **Brak trasy.** Drugie zgłoszenie z domem przy P09 (Bielany, bez dyżuru) dostaje
   szczery komunikat „brak trasy”.
8. Opcjonalnie: „internet wrócił”, czyli serwer jako partner wymiany.

## 10. Pitch

- **Otwarcie:** Walencja 2024: leki są, brakuje rozwiezienia, nie wiadomo, gdzie są
  potrzebujący. Uzupełnienia: Helene (pukanie do drzwi), kijowskie sztafety na kartkach.
  **Usunąć Mariupol, Ałmaty i Chartum** (strefy wojny, K11).
- **Dwie przewagi nad kartką w punkcie** (K13), obie pokazane w demo:
  1. trasa z przesiadkami: lek z apteki po drugiej stronie miasta dociera rękami
     ludzi, którzy i tak tam jeżdżą,
  2. brak dublowania: aplikacje aptek same ustalają, która nadaje, a punkt wydaje paczkę raz.
- **Odporność:** gdy kurier nie przyjdzie, paczkę bierze rezerwowy, bez telefonów
  i dyspozytora (krok 4 demo).
- **Leki tylko z aptek:** „Nie rozdajemy leków, tylko je rozwozimy. Wydaje apteka.”
- **Kto ma aplikację:** apteki, kurierzy i dyżurni; instalacja na miejscu w punkcie po
  lokalnym Wi-Fi. Zgłaszający może zgłosić za kogoś. Partnera wdrożeniowego jeszcze nie mamy.
- **Motywacja:** kurier nie zbacza z trasy. Problemem w katastrofach jest koordynacja,
  nie brak chętnych (powódź 2024 w Polsce, pomoc uchodźcom w 2022, Walencja).
- **Architektura** (CAP): przy zerwanej sieci wybieramy dostępność. Błąd kosztuje pusty
  przejazd albo nadmiarową paczkę, nigdy brak paczki.
- Pytania jury i gotowe odpowiedzi: `debata.md`, sekcja „Pytania jury i krótkie odpowiedzi”.
  Zmiany i nowe pytania:
  - 9. „Leki od obcych?”: „Nie. Leki wydaje tylko apteka, my je rozwozimy.”
  - „Co, jeśli dwie apteki nadadzą ten sam lek?”: „Bliższa czeka krócej, więc zwykle
    dalsza zdąży zobaczyć, że już nadano. Gdy nie zdąży, mamy zapasową paczkę w punkcie,
    a nie pacjenta bez leku.”
  - „Skąd aplikacja wie, co jest w aptece?”: „Apteka raz wprowadza inwentarz, aplikacja
    zdejmuje ze stanu to, co nadała. Gdy stan się rozjedzie, farmaceuta klika »nie mam«
    i przejmuje następna apteka. Inwentarz nie wychodzi poza aptekę.”
  - „A jeśli kurier nie przyjdzie?”: „Każdy odcinek ma kuriera rezerwowego, a punkt wyda
    paczkę temu, kto pierwszy przyjdzie. Kto przestał jeździć, po tygodniu znika
    z rozkładu.”

## 11. Zespół

| Osoba | Zakres |
|---|---|
| 1 | Komunikacja (`LanTransport`, `FakeTransport`), serwer warunkowo, **prezentacja** |
| 2 | Dane i reguły: SQLite, stan ze zdarzeń, wybór apteki, inwentarz i rezerwacje, słownik leków, **stan paczki, główny i rezerwowy, zapowiedzi**, wygasanie i odnawianie rutyn |
| 3 | Ekrany: zgłoszenie i oś czasu, kurier, apteka, **dyżurny (do wydania, przyjmij, w punkcie, hasło)**, zegar demo |
| 4 | Mapa offline, formularz rutyny z punktami, CSA z dyżurami i wykluczeniami, „brak trasy” |

Harmonogram bez zmian (`docs/podzial-pracy.md`): atrapy do ok. 6:00, integracja 6–9,
próba demo i nagranie zapasowe 9–11, prezentacja mailem do 11:45.

## 12. Co poprawić w repo, żeby dokumenty się zgadzały

- [ ] `ustalenia.md`: tylko leki z aptek, wybór apteki przez GOTOWOŚĆ (zamiast
      „Chcę od kogokolwiek: wybór dawcy”), dyżurny jedynym świadkiem ruchu paczki,
      główny i rezerwowy kurier zamiast kolejki chętnych, odbiór w punkcie docelowym
      na hasło, technologia: Flutter (bez „Flutter albo Python”).
- [ ] `README.md`: POTRZEBUJĘ = lek ze słownika; POSIADAM zamienić na inwentarz apteki
      i powiadomienie „Spakuj”; usunąć przykład z Mariupola.
- [ ] `docs/technologie.md`: tabela typów zdarzeń z rozdziału 7 (autorzy, bez WYBÓR_DAWCY).
- [ ] `docs/podzial-pracy.md`: scenariusz demo z rozdziału 9 i podział z rozdziału 11.
- [ ] `map/README.md`: trzy tryby mapy (punkty, dom, wybór punktów rutyny).
- [ ] `app/lib/dane/zdarzenie.dart`: zmiany z rozdziału 7 (nowe pola, usunięcie
      WYBÓR_DAWCY i `doKiedy`, ważność rutyny 7 dni).
- [ ] `app/lib/dane/dane_demo.dart` i `app/test/wspolne_test.dart`: Letrox zamiast
      insuliny, dyżur w P10 i rutyna P10 → P02, inwentarz demo P01 i P10.
- [ ] Nowe pliki: słownik leków demo (kilkanaście pozycji) i lokalny inwentarz apteki.
- [ ] `debata.md`: przenieść z `praca_nad_mapa` na `main`, żeby pytania jury były pod ręką.
