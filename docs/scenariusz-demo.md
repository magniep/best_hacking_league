# Scenariusz demo: ściąga dla zespołu

Kto przy którym laptopie co klika i kiedy. Kolejność i oczekiwane ekrany są
sprawdzone na prawdziwej logice: `app/tool/symulator_demo.dart` przechodzi ten
sam scenariusz i wypisuje, co ma się pokazać (zapasowe demo, gdy zawiedzie sprzęt).

## Przed wejściem na scenę

**Trzy laptopy z Linuksem, łańcuch Bluetooth A – B – C** (A zna tylko B, C zna tylko B).

| Laptop | Kto przy nim | Kogo gra (ekran „Kim jestem”) | Start |
|---|---|---|---|
| **A** | sąsiad | nikogo („Nikogo nie gram”): zgłasza i patrzy na oś czasu | `POMOC_SASIEDZI=<MAC B> flutter run -d linux` |
| **B** | apteki i dyżurni | farmaceuta Grochowa, potem dyżurni P10, P02, P03, P04 | `POMOC_APTEKI=P01,P10 POMOC_SASIEDZI=<MAC A>,<MAC C> flutter run -d linux` |
| **C** | kurierzy | Zosia, Anna, Bartek, Marek | `POMOC_SASIEDZI=<MAC B> flutter run -d linux` |

Laptop B ma `POMOC_APTEKI`, więc wczytuje inwentarz (Letrox 75 w Kabatach i na
Grochowie) i działa na nim automat aptek. Automat co 30 s sam wysyła gotowość
i wycofania, bez klikania.

Checklista:
- [ ] Wszystkie trzy aplikacje świeżo uruchomione. Dane są w pamięci, więc **nie restartujemy w trakcie**.
- [ ] Na **każdym** laptopie kliknięte **„Od 8:30”** (pasek zegara na dole ekranu startowego).
  Każdy laptop ma własny zegar, więc „+15 min” klikamy zawsze na wszystkich trzech naraz.
- [ ] Stan wymiany pokazuje połączenie A–B i B–C.
- [ ] Na kartce: hasło odbioru (zapiszemy je w kroku 1) i kod paczki **P10-K7B**.

## Zegar w skrócie

| Zegar | Co się dzieje |
|---|---|
| 8:30 | zgłoszenie, automat zgłasza Kabaty i Grochów |
| 9:15 (3 × „+15 min”) | Grochów dostaje „Spakuj”, nadaje, Zosia bierze paczkę |
| 10:15 (4 × „+15 min”) | Zosia dojechała (10:10), paczka w Wierzbnie, Anna „Biorę”, Bartek zapasowy, Marek zapowiedź; Anna nie przychodzi, paczkę bierze Bartek |
| 13:00 (11 × „+15 min”) | paczka na Placu Zbawiciela, Marek bierze, Plac Wilsona, odbiór |

Dlaczego tak: dyżurny wybiera kurs z listy kursów od 30 min wstecz do 3 h
naprzód. O 10:15 na liście w Wierzbnie są już Anna (12:15) i Bartek (12:30),
a kurs Marka o 16:00 z Placu Zbawiciela pojawia się dopiero od 13:00.
Na scenie mówimy „jest 12:30”, choć zegar pokazuje 10:15.

## Krok po kroku

### 1. Zgłoszenie (8:30)
**Laptop A**, sąsiad:
1. „Potrzebuję leku”.
2. Lek: **lewotyroksyna**, dawka **75 µg**, **1** opakowanie.
3. Punkt: **Biblioteka – Plac Wilsona** (P04).
4. Dla kogo: **„W czyimś imieniu”**.
5. „Wyślij zgłoszenie”.
6. Okno „Zgłoszenie wysłane”: **przeczytaj hasło na głos, zapisz na kartce**, kliknij „Zapisałem”.

Narrator: *„Pani z Żoliborza nie ma internetu ani leku. Sąsiad zgłasza za nią z laptopa.”*

### 2. Wybór apteki (8:30 → 9:15)
- Zaczekaj, aż zgłoszenie dojdzie do B (do 30 s plus czas synchronizacji).
- **Nikt nic nie klika.** Automat na B sam wysyła **gotowość Kabat i Grochowa**.
- **Laptop A**: oś czasu pokazuje „Apteka potwierdziła”.

Narrator: *„Dwie apteki mają lek. Bliższa celu (Grochów, 8,4 km) dostanie zadanie pierwsza, Kabaty (16,3 km) czekają.”*

- **Wszystkie laptopy**: 3 × „+15 min” → **9:15**.
- **Laptop B**:
  1. „Kim jestem” → **„Farmaceuta: Apteka – Grochów”**.
  2. Na ekranie farmaceuty (**osoba A, ekran jeszcze nie istnieje**) pojawia się **„Spakuj lewotyroksyna 75 µg × 1”**.
  3. Wpisz kod **P10-K7B**, kliknij „Nadane”.
- Najpóźniej po 30 s automat **sam wycofuje Kabaty**: ich farmaceuta nic nie widzi.

### 3. Sztafeta: kto bierze paczkę (9:15)
**Laptop C**: „Kim jestem” → **Zosia**. Na ekranie startowym ramka *„Paczka na Twojej trasie: dziś o 09:30, Apteka – Grochów → Parafia – Wierzbno”*.

**Laptop B**:
1. „Kim jestem” → **„Farmaceuta: Apteka – Grochów”** (ten sam dyżur), potem „Dyżurny punktu”, zakładka **„Do wydania”**.
2. Karta P10-K7B: *„główny Zosia, zapasowy …”*.
3. „Wydaj kurierowi”, przepisz kod **P10-K7B**, wybierz **kurs Zosi**, „Wydaj”.

**Laptop A**: oś czasu pokazuje *„W drodze (Apteka – Grochów → Parafia – Wierzbno)”*.

- **Wszystkie laptopy**: 4 × „+15 min” → **10:15** (Zosia dojeżdża o 10:10).
- **Laptop B**:
  1. „Kim jestem” → **„Dyżurny: Parafia – Wierzbno”**.
  2. „Dyżurny punktu”, zakładka **„Przyjmij”** (**osoba A, ekran jeszcze nie istnieje**).
  3. Kod **P10-K7B**, „Przyjmij”.

**Laptop C**, po kolei przez „Kim jestem”:
1. **Anna** → „Moje kursy”: *„Twój kurs: paczka na Twojej trasie”, dziś o 12:15, Wierzbno → Plac Zbawiciela*. Kliknij **„Biorę”**.
2. **Bartek** → „Moje kursy”: *„Zapasowo: jeśli dziś o 12:30 w punkcie Parafia – Wierzbno będzie leżeć paczka P10-K7B, weź ją…”*. Nic nie klika.
3. **Marek** → „Moje kursy”: *„Zapowiedź: prawdopodobnie dziś o 16:00 w punkcie Plac Zbawiciela będzie paczka na Twoją trasę.”*

**Laptop A**: oś czasu pokazuje *„Kurier potwierdził”* i **szacowany odbiór dziś o 16:40**.

Narrator: *„Nikt nie jedzie specjalnie. Anna i tak jedzie na zajęcia, Bartek na zakupy, Marek do domu.”*

### 4. Anna nie przychodzi („jest 12:30”)
**Laptop B** (dyżurny Wierzbna):
1. Zakładka „Do wydania”: *„główny Anna 12:15, zapasowy Bartek 12:30”*.
2. „Wydaj kurierowi”, kod **P10-K7B**, kurs **Bartka**, „Wydaj”.

**Laptop C**: „Kim jestem” → **Anna**. Po synchronizacji ramka na ekranie startowym jest **czerwona**: *„Nie jedź: paczkę wziął inny kurier”*.

Narrator: *„Anna zachorowała i nawet nie musiała nic klikać. Zapasowy kurier był gotowy z wyprzedzeniem.”*

### 5. Do celu (13:00)
- **Wszystkie laptopy**: 11 × „+15 min” → **13:00**.
- **Laptop B**: „Kim jestem” → **„Dyżurny: Dom kultury – Plac Zbawiciela”**, zakładka „Przyjmij”, kod **P10-K7B**.
- **Laptop C**: „Kim jestem” → **Marek**. „Moje kursy” pokazuje „Twój kurs”, dziś o 16:00, Plac Zbawiciela → Plac Wilsona. Kliknij **„Biorę”**.
- **Laptop B** (dalej Plac Zbawiciela):
  1. Zakładka „Do wydania”.
  2. „Wydaj kurierowi”, kod **P10-K7B**, kurs **Marka**, „Wydaj”.
  3. „Kim jestem” → **„Dyżurny: Biblioteka – Plac Wilsona”**, zakładka „Przyjmij”, kod **P10-K7B**.
- **Laptop A**: oś czasu pokazuje cały przejazd z godzinami i na końcu *„Gotowe do odbioru w Biblioteka – Plac Wilsona”*.

### 6. Odbiór na hasło
**Laptop B** (dyżurny Placu Wilsona), zakładka **„Odbiór”** (**osoba A, ekran jeszcze nie istnieje**):
1. Paczka P10-K7B *czeka na odbiorcę*.
2. Najpierw wpisz złe hasło **1111**: komunikat o złym haśle, paczka **nie** zostaje wydana.
3. Potem hasło z kartki: **paczka wydana**.

**Laptop A**: oś czasu kończy się na *„Odebrane”*, zgłoszenie zamknięte.

### 7. Brak trasy (zgłoszenie z Bielan)
**Laptop A**:
1. Nowe zgłoszenie: lewotyroksyna 75 µg, punkt **Parafia – Marymont** (P09, nikt nie ma tam dyżuru).
2. Automat na B **nic nie wysyła**, bo nie ma trasy.
3. Po chwili oś czasu pokazuje szczery komunikat: *„Żadna apteka jeszcze nie potwierdziła. Nie czekaj: najbliższa apteka to … W zagrożeniu życia dzwoń na 112.”*

Uwaga: komunikat pojawia się dopiero **1 h po zgłoszeniu** bez potwierdzenia (`czasNaApteke`).
Po wysłaniu zgłoszenia kliknij na laptopie A 4 × „+15 min”. Inne laptopy nie muszą,
bo to już ostatni krok.

## Gdy coś pójdzie nie tak

| Problem | Co robimy |
|---|---|
| Dane nie dochodzą przez Bluetooth | Odczekać chwilę. Jeśli dalej nic, przejść na TCP (`POMOC_BEZ_BLUETOOTH=1`, `POMOC_SASIEDZI=tcp:<IP>:<port>`). |
| Ktoś zrestartował aplikację | Dane przepadły. Pokazujemy dalej na symulatorze. |
| Na liście kursów brak kuriera | Sprawdzić zegar: na każdym laptopie ma być ta sama godzina (patrz „Zegar w skrócie”). |
| Cokolwiek innego | `dart run tool/symulator_demo.dart` w `app/`. Przechodzi całe demo w terminalu, krok po kroku. |

## Czego jeszcze brakuje, żeby to zagrać

- **Osoba A:** ekran farmaceuty („Spakuj” / „Nadane”), zakładki dyżurnego **Przyjmij** i **Odbiór**,
  oś czasu zgłaszającego na laptopie A. Logika jest gotowa i przetestowana (`logika/apteka.dart`, `punkt.dart`, `os_czasu.dart`).
  Bez „Przyjmij” paczka nie trafia do punktu i kursy dalej się nie pokażą.
- **Przycisk „+1 h” w zegarze demo** oszczędziłby 11 kliknięć na każdym laptopie w kroku 5.
- **Próba generalna** na trzech laptopach. Godziny i napisy z tej ściągi trzeba potwierdzić na prawdziwym UI.
