# Scenariusz filmu: lek bez internetu

Trzy laptopy, Wi-Fi wyłączone, wymiana tylko przez Bluetooth (łańcuch A – B – C).
Przy każdym kroku: **co robimy** i **napis na film** (krótki, do wklejenia).

| Laptop | Kto | Start |
|---|---|---|
| A | sąsiad, który zgłasza | `flutter run -d linux` |
| B | apteki i dyżurni punktów | `POMOC_APTEKI=P01,P10 flutter run -d linux` |
| C | kurierzy | `flutter run -d linux` |

Przed nagraniem: na wszystkich trzech „Od 8:30”. „+15 min” zawsze na wszystkich naraz.

---

### 0. Plansza
**Napis:** *Powódź. Nie ma internetu. Pani z Żoliborza kończy się lek na tarczycę.*

### 1. Zgłoszenie (8:30)
**A:** „Potrzebuję pomocy” → Leki → lewotyroksyna 75 µg × 1 → punkt Biblioteka – Plac Wilsona → „W czyimś imieniu” → „Wyślij”. Hasło na kartkę.
**Napis:** *Sąsiad zgłasza lek w jej imieniu. Dostaje 4-cyfrowe hasło odbioru.*

### 2. Apteki same się zgłaszają
**B**, ekran „Apteka”: dwie karty „Gotowość zgłoszona”, Kabaty i Grochów.
**Napis:** *Zgłoszenie doszło przez Bluetooth. Dwie apteki mają lek i zgłaszają się same, farmaceuta nic nie klika.*

**A**, „Zgłoszenia”: „Apteka potwierdziła”.
**Napis:** *Sąsiad widzi, że apteka potwierdziła.*

### 3. Nadaje bliższa apteka (9:15)
Wszyscy 3 × „+15 min”.
**B:** karta „Spakuj (Apteka – Grochów)” → kod na kartkę → „Nadane”. Po chwili karta Kabat znika.
**Napis:** *Wygrywa apteka bliżej celu. Druga wycofuje się sama: nie ma podwójnych dostaw.*

### 4. Pierwszy kurier
**C:** „Kim jestem” → Zosia: „Paczka na Twojej trasie 09:30”.
**Napis:** *Zosia i tak jedzie rano do pracy. Aplikacja sama ją wskazała.*

**B:** „Farmaceuta: Apteka – Grochów” → „Dyżur” → „Do wydania” → wydaj Zosi.
**A:** „W drodze”.
**Napis:** *Farmaceuta wydaje paczkę Zosi. Sąsiad widzi: w drodze.*

### 5. Przesiadka w Wierzbnie (10:15)
Wszyscy 4 × „+15 min”.
**B:** „Dyżurny: Parafia – Wierzbno” → „Przyjmij” → kod.
**Napis:** *Zosia zostawia paczkę w parafii. Dyżurny wolontariusz ją przyjmuje.*

**C:** Anna → „Kursy” → „Biorę”. Bartek: „Zapasowo…”. Marek: „Zapowiedź… 16:00”.
**Napis:** *Dalej jedzie Anna. Bartek jest kurierem zapasowym. Marek wie, że później zabierze paczkę.*

### 6. Anna nie przychodzi
**B** (Wierzbno): „Do wydania” → wydaj **Bartkowi**.
**C:** Anna: czerwona ramka „Nie jedź”.
**Napis:** *Anna zachorowała. Paczkę bierze zapasowy Bartek, bez telefonów i bez dyspozytora.*

### 7. Do celu (13:00)
Wszyscy 11 × „+15 min”.
**B:** „Dyżurny: Dom kultury – Plac Zbawiciela” → „Przyjmij” → kod.
**C:** Marek → „Biorę”. **B:** wydaj Markowi.
**B:** „Dyżurny: Biblioteka – Plac Wilsona” → „Przyjmij” → kod.
**Napis:** *Druga przesiadka: Marek wiezie paczkę do punktu przy domu.*

**A:** „Gotowe do odbioru”.
**Napis:** *Sąsiad widzi: gotowe do odbioru.*

### 8. Odbiór na hasło
**B:** „Odbiór” → „Wydaj na hasło” → najpierw 1111 („Złe hasło”), potem hasło z kartki.
**Napis:** *Paczkę wydajemy tylko na hasło.*

**A:** oś czasu kończy się na „Odebrane”.
**Napis:** *Lek dotarł przez pół miasta: apteka, 3 kurierów, 2 przesiadki. Bez internetu, bez serwera.*

### 9. Plansza końcowa
**Napis:** *Nie rozdajemy leków, tylko je rozwozimy. Rękami ludzi, którzy i tak tamtędy jeżdżą.*
