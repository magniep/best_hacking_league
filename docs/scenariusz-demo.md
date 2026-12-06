# Scenariusz demo: ściąga dla zespołu

Kto przy którym laptopie co klika i kiedy. Kolejność i oczekiwane ekrany są
sprawdzone na prawdziwej logice: `app/tool/symulator_demo.dart` przechodzi ten
sam scenariusz i wypisuje, co ma się pokazać (zapasowe demo, gdy zawiedzie sprzęt).
Nazwy przycisków są wzięte z kodu ekranów. UI nie było jeszcze kompilowane, więc
przed demo trzeba je potwierdzić na próbie.

## Przed wejściem na scenę

**Trzy laptopy z Linuksem, łańcuch Bluetooth A – B – C** (A zna tylko B, C zna tylko B).

| Laptop | Kto przy nim | Kogo gra (ekran „Kim jestem”) | Start |
|---|---|---|---|
| **A** | sąsiad | **nikogo**: zgłoszenia są przypisane do ID laptopa, więc „Moje zgłoszenia” działa tylko bez przełączania | `POMOC_SASIEDZI=<MAC B> flutter run -d linux` |
| **B** | apteki i dyżurni | ekran „Apteka” działa bez „Kim jestem”; potem dyżurni Grochowa, Wierzbna, Placu Zbawiciela, Placu Wilsona | `POMOC_APTEKI=P01,P10 POMOC_SASIEDZI=<MAC A>,<MAC C> flutter run -d linux` |
| **C** | kurierzy | Zosia, Anna, Bartek, Marek | `POMOC_SASIEDZI=<MAC B> flutter run -d linux` |

Laptop B ma `POMOC_APTEKI`, więc wczytuje inwentarz (Letrox 75 w Kabatach i na
Grochowie) i działa na nim automat aptek. Automat co 30 s sam wysyła gotowość
i wycofania, bez klikania.

Checklista:
- [ ] Wszystkie trzy aplikacje świeżo uruchomione. Dane są w pamięci, więc **nie restartujemy w trakcie**.
- [ ] Na **każdym** laptopie kliknięte **„Od 8:30”** (pasek zegara na dole ekranu startowego).
  Każdy laptop ma własny zegar, więc „+15 min” klikamy zawsze na wszystkich trzech naraz.
- [ ] Stan wymiany pokazuje połączenie A–B i B–C.
- [ ] Kartka i marker. Zapiszemy na niej **hasło odbioru** (krok 1) i **kod paczki** (krok 2).
  Kod jest losowy i zaczyna się od litery kategorii (L = lek), np. `L-P10-K7B`; niżej zapisany jako **KOD**.

## Zegar w skrócie

| Zegar | Co się dzieje |
|---|---|
| 8:30 | zgłoszenie, automat zgłasza Kabaty i Grochów |
| 9:15 (3 × „+15 min”) | Grochów dostaje „Spakuj”, nadaje, dyżurny wydaje paczkę Zosi |
| 10:15 (4 × „+15 min”) | Zosia dojechała (10:10), paczka w Wierzbnie, Anna „Biorę”, Bartek zapasowy, Marek zapowiedź; Anna nie przychodzi, paczkę bierze Bartek |
| 13:00 (11 × „+15 min”) | paczka na Placu Zbawiciela, Marek bierze, Plac Wilsona, odbiór |

Dlaczego tak: dyżurny wybiera kurs z listy kursów od 30 min wstecz do 3 h
naprzód. O 10:15 na liście w Wierzbnie są już Anna (12:15) i Bartek (12:30),
a kurs Marka o 16:00 z Placu Zbawiciela pojawia się dopiero od 13:00.
Na scenie mówimy „jest 12:30”, choć zegar pokazuje 10:15.

## Krok po kroku

### 1. Zgłoszenie (8:30)
**Laptop A**, sąsiad:
1. „Potrzebuję pomocy”, kategoria **„Leki”**.
2. Lek: **lewotyroksyna**, dawka **75 µg**, **1** opakowanie.
3. Punkt: **Biblioteka – Plac Wilsona** (P04).
4. Dla kogo: **„W czyimś imieniu”**.
5. „Wyślij zgłoszenie”.
6. Okno „Zgłoszenie wysłane”: **przeczytaj hasło na głos, zapisz na kartce**, kliknij „Zapisałem”.
7. Na ekranie startowym **„Moje zgłoszenia”**: tu jest oś czasu, na którą będziemy wracać.

Narrator: *„Pani z Żoliborza nie ma internetu ani leku. Sąsiad zgłasza za nią z laptopa.”*

### 2. Wybór apteki (8:30 → 9:15)
- Zaczekaj, aż zgłoszenie dojdzie do B (do 30 s plus czas synchronizacji).
- **Nikt nic nie klika.** Automat na B sam wysyła **gotowość Kabat i Grochowa**.
- **Laptop B**: na ekranie startowym **„Apteka”**. Tytuł to *„Apteka: Apteka – Kabaty, Apteka – Grochów”*.
  Widać dwie karty *„Gotowość zgłoszona”*: Grochów dostanie „Spakuj” wcześniej, Kabaty później.
- **Laptop A**, „Moje zgłoszenia”: *„Apteka potwierdziła”*.

Narrator: *„Dwie apteki mają lek. Bliższa celu (Grochów, 8,4 km) dostanie zadanie pierwsza, Kabaty (16,3 km) czekają. Farmaceuta niczego nie klikał.”*

- **Wszystkie laptopy**: 3 × „+15 min” → **9:15**.
- **Laptop B**, ekran „Apteka”:
  1. Karta **„Spakuj (Apteka – Grochów)”**, lewotyroksyna 75 µg × 1, z poleceniem *„Napisz na paczce markerem: KOD”*.
  2. **Przepisz KOD na kartkę** (to „paczka”) i przeczytaj na głos.
  3. Kliknij **„Nadane”**. Potwierdzenie: *„Nadane: paczka KOD w punkcie Apteka – Grochów.”*
- Najpóźniej po 30 s automat **sam wycofuje Kabaty**. Ich karta znika, farmaceuta z Kabat nic nie musi robić.
  („Nie mam” na karcie „Spakuj” oddaje zgłoszenie następnej aptece; na demo go nie klikamy.)

### 3. Sztafeta: kto bierze paczkę (9:15)
**Laptop C**: „Kim jestem” → **Zosia**. Na ekranie startowym ramka *„Paczka na Twojej trasie: dziś o 09:30, Apteka – Grochów → Parafia – Wierzbno”*.

**Laptop B**:
1. „Kim jestem” → **„Farmaceuta: Apteka – Grochów”** (dyżurny punktu w aptece).
2. „Dyżurny punktu”: tytuł *„Dyżurny: Apteka – Grochów”*, otwiera się zakładka **„Do wydania”**.
3. Karta **„Paczka KOD”**: główny Zosia, 9:30.
4. **„Wydaj kurierowi”**. W oknie „Wydaj paczkę KOD”: *„Przepisz kod z paczki”* → KOD, *„Który kurier ją bierze?”* → **Zosia**, **„Wydaj”**.

**Laptop A**, „Moje zgłoszenia”: *„W drodze (Apteka – Grochów → Parafia – Wierzbno)”*.

- **Wszystkie laptopy**: 4 × „+15 min” → **10:15** (Zosia dojeżdża o 10:10).
- **Laptop B**:
  1. „Kim jestem” → **„Dyżurny: Parafia – Wierzbno”**, potem „Dyżurny punktu”.
  2. Zakładka **„Przyjmij”**: *„Kurier przyniósł paczkę? Przepisz kod z paczki.”* → KOD.
  3. **„Przyjmij do punktu”**. Komunikat: *„Przyjęta KOD. Pojedzie dalej: zobaczysz ją w „Do wydania”.”*

**Laptop C**, po kolei przez „Kim jestem”:
1. **Anna** → „Moje kursy”: *„Twój kurs: paczka na Twojej trasie”, dziś o 12:15, Wierzbno → Plac Zbawiciela*. Kliknij **„Biorę”**.
2. **Bartek** → „Moje kursy”: *„Zapasowo: jeśli dziś o 12:30 w punkcie Parafia – Wierzbno będzie leżeć paczka KOD, weź ją…”*. Nic nie klika.
3. **Marek** → „Moje kursy”: *„Zapowiedź: prawdopodobnie dziś o 16:00 w punkcie Plac Zbawiciela będzie paczka na Twoją trasę.”*

**Laptop A**, „Moje zgłoszenia”: *„Kurier potwierdził”* i *„Do odbioru ok. dziś o 16:40”*.

Narrator: *„Nikt nie jedzie specjalnie. Anna i tak jedzie na zajęcia, Bartek na zakupy, Marek do domu.”*

### 4. Anna nie przychodzi („jest 12:30”)
**Laptop B** (dyżurny Wierzbna):
1. Zakładka „Do wydania”: karta „Paczka KOD”, główna Anna 12:15, zapasowy Bartek 12:30.
2. **„Wydaj kurierowi”** → KOD, kurier **Bartek**, **„Wydaj”**.

**Laptop C**: „Kim jestem” → **Anna**. Po synchronizacji ramka na ekranie startowym jest **czerwona**: *„Nie jedź: paczkę wziął inny kurier”*.

Narrator: *„Anna zachorowała i nawet nie musiała nic klikać. Zapasowy kurier był gotowy z wyprzedzeniem.”*

### 5. Do celu (13:00)
- **Wszystkie laptopy**: 11 × „+15 min” → **13:00**.
- **Laptop B**: „Kim jestem” → **„Dyżurny: Dom kultury – Plac Zbawiciela”**, „Dyżurny punktu”, zakładka **„Przyjmij”** → KOD → **„Przyjmij do punktu”**.
- **Laptop C**: „Kim jestem” → **Marek**. „Moje kursy” pokazuje „Twój kurs”, dziś o 16:00, Plac Zbawiciela → Plac Wilsona. Kliknij **„Biorę”**.
- **Laptop B** (dalej Plac Zbawiciela):
  1. Zakładka „Do wydania” → **„Wydaj kurierowi”** → KOD, kurier **Marek**, **„Wydaj”**.
  2. „Kim jestem” → **„Dyżurny: Biblioteka – Plac Wilsona”**, „Dyżurny punktu”, zakładka **„Przyjmij”** → KOD → **„Przyjmij do punktu”**.
     Komunikat: *„Przyjęta KOD. To jej punkt docelowy: odłóż do „Odbiór”, odbiorca przyjdzie z hasłem.”*
- **Laptop A**, „Moje zgłoszenia”: cały przejazd z godzinami, na końcu *„Gotowe do odbioru w Biblioteka – Plac Wilsona”*.

### 6. Odbiór na hasło
**Laptop B** (dyżurny Placu Wilsona), zakładka **„Odbiór”**:
1. Karta *„Paczka KOD, czeka od …”* z dopiskiem *„Zgłoszone w czyimś imieniu: hasło zna osoba, która zgłaszała.”*
2. **„Wydaj na hasło”**. W oknie *„Hasło odbioru (4 cyfry) od odbiorcy”* wpisz najpierw złe **1111** → **„Wydaj”**:
   *„Złe hasło. Nie wydawaj paczki.”*
3. Sąsiad podaje hasło z kartki, wpisz je → **„Wydaj”**: *„Wydana: KOD. Zgłoszenie zamknięte.”*

**Laptop A**, „Moje zgłoszenia”: oś czasu kończy się na *„Odebrane”*.

### 7. Brak trasy (zgłoszenie z Bielan)
**Laptop A**:
1. „Potrzebuję pomocy” → „Leki”: lewotyroksyna 75 µg, punkt **Parafia – Marymont** (P09, nikt nie ma tam dyżuru), „Wyślij zgłoszenie”.
2. Automat na B **nic nie wysyła**, bo nie ma trasy.
3. 4 × „+15 min” (tylko na laptopie A, to ostatni krok), potem „Moje zgłoszenia”. Karta nowego zgłoszenia jest obramowana i ma komunikat
   *„Żadna apteka jeszcze nie potwierdziła. Nie czekaj: najbliższa apteka to … W zagrożeniu życia dzwoń na 112.”*

Komunikat pojawia się dopiero **1 h po zgłoszeniu** bez potwierdzenia (`czasNaApteke`), stąd te 4 kliknięcia.

## Gdy coś pójdzie nie tak

| Problem | Co robimy |
|---|---|
| Dane nie dochodzą przez Bluetooth | Odczekać chwilę. Jeśli dalej nic, przejść na TCP (`POMOC_BEZ_BLUETOOTH=1`, `POMOC_SASIEDZI=tcp:<IP>:<port>`). |
| „Przyjmij”: *„Nie znamy tego kodu”* | Dane jeszcze nie doszły. Zaczekać na wymianę i kliknąć jeszcze raz. Sprawdzić KOD na kartce. |
| „Moje zgłoszenia” na A jest puste | Ktoś przełączył „Kim jestem” na laptopie A. Wrócić do „Nikogo nie gram (to urządzenie)”. |
| Ekran „Apteka” na B pusty | Aplikacja uruchomiona bez `POMOC_APTEKI=P01,P10`. Wpisać stan ręcznie przez „Stan magazynu” albo uruchomić ponownie **przed** demo. |
| Ktoś zrestartował aplikację w trakcie | Dane przepadły. Pokazujemy dalej na symulatorze. |
| Na liście kursów brak kuriera | Sprawdzić zegar: na każdym laptopie ma być ta sama godzina (patrz „Zegar w skrócie”). |
| Cokolwiek innego | `dart run tool/symulator_demo.dart` w `app/`. Przechodzi całe demo w terminalu, krok po kroku. |

## Czego jeszcze brakuje, żeby to zagrać

- **Kompilacja UI z Flutterem na Linuksie.** Wszystkie ekrany (osoby A i B) są napisane bez Fluttera i niesprawdzone.
- **Próba generalna** na trzech laptopach. Godziny i napisy z tej ściągi trzeba potwierdzić na prawdziwym UI.
- **Przycisk „+1 h” w zegarze demo** oszczędziłby 11 kliknięć na każdym laptopie w kroku 5.
