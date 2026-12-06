# Pomoc sąsiedzka

Rozwozimy leki, żywność i środki higieny w kryzysie, gdy nie ma internetu. Robią to ludzie, którzy i tak tamtędy jeżdżą.

Best Hacking League 2026, zadanie „Cyfrowa Tarcza: Systemy Odporne na Kryzys”.

## Kiedy to się sprawdza

Powódź, blackout, zima stulecia, trzęsienie ziemi. Nie działa internet ani sieć komórkowa, a służby przez pierwsze dni są przeciążone. Najbardziej cierpią przewlekle chorzy, seniorzy i ludzie, którzy nie mogą wyjść z domu. Potrzebują leku albo podstawowych rzeczy, a pomoc często jest w mieście, tylko nikt nie wie, komu ją zanieść.

- **Walencja, powódź 2024.** Leków, zwłaszcza insulin i heparyn, przychodziło dość. Brakowało organizacji, żeby je rozdać chorym. ([EFE/Infobae](https://www.infobae.com/espana/agencias/2024/11/10/asistencia-sanitaria-sobre-el-terreno-lo-siguiente-que-hace-mucha-falta-son-psicologos/), [Wikipedia](https://en.wikipedia.org/wiki/2024_Spanish_floods))
- **Huragan Harvey, Houston 2017.** Numer 911 był przeciążony. Ludzie sami koordynowali ratunek przez krótkofalówkę w telefonie (Zello) i arkusze Google. ([Wikipedia](https://en.wikipedia.org/wiki/Hurricane_Harvey), [Yes! Magazine](https://www.yesmagazine.org/democracy/2017/09/01/as-hurricane-harvey-overwhelms-911-social-media-is-a-lifeline))
- **Trzęsienie ziemi w Kobe, 1995.** Ponad 70% uratowanych spod gruzów wyciągnęli sąsiedzi, nie służby. ([IISEE](https://iisee.kenken.go.jp/symposium/pdf/Reference_5_201202_Hanshin.pdf))
- **Huragan Helene, Karolina Północna 2024.** Chorzy zostali bez prądu do chłodzenia insuliny. Wolontariusze pukali do każdych drzwi, bo nikt nie wiedział, gdzie są potrzebujący. ([WUNC / NC Health News](https://www.wunc.org/2024-10-13/helene-disabled-seniors-vulnerable-water-western-nc))
- **Widzialna Ręka, Polska 2020.** Sąsiedzi robili zakupy seniorom na kwarantannie, w ponad 150 lokalnych grupach. ([OKO.press](https://oko.press/widzialna-reka-ma-juz-ponad-150-lokalnych-grup))

Chętnych do pomocy nie brakuje. Brakuje koordynacji, która działa bez internetu. Wszystkie te akcje szły przez Facebooka, Zello albo arkusze Google.

## Jak to działa

1. **Zgłoszenie.** Chory albo sąsiad w jego imieniu wybiera kategorię (leki, żywność, higiena), rzecz z listy i **punkt przekazania** przy domu (parafia, dom kultury, biblioteka, sklep). Dostaje 4-cyfrowe hasło odbioru.
2. **Wybór źródła bez dyspozytora.** Leki wydaje tylko apteka, żywność i higienę zwykły punkt z magazynem. Aplikacja punktu sama sprawdza stan i zgłasza gotowość. Wygrywa źródło najbliżej celu: każde czeka 5 min na km (najwyżej 1 h), a pozostałe wycofują się same.
3. **Sztafeta.** Kurierzy wpisują swoje stałe trasy (**rutyny**). Algorytm CSA (jak w rozkładach jazdy) układa drogę z przesiadkami przez punkty, w których trwa dyżur wolontariusza. Na każdy odcinek wyznacza kuriera głównego, a jeśli paczkę może zabrać więcej niż jedna osoba, także zapasowego.
4. **Dyżurny punktu jest jedynym świadkiem ruchu paczki.** Przyjmuje ją i wydaje kurierowi po kodzie. Punkt wydaje paczkę raz, więc dwóch kurierów nie pojedzie z tą samą paczką. Kod zaczyna się literą kategorii: `L-P10-K7B` (lek), `Z-…` (żywność), `H-…` (higiena).
5. **Odbiór w punkcie docelowym na hasło.** Zgłaszający cały czas widzi oś czasu: potwierdzone → nadane → w drodze → gotowe do odbioru → odebrane.
6. **Bez serwera.** Dane to małe, niezmienne zdarzenia. Urządzenia wymieniają je przez Bluetooth przy spotkaniu i niosą dalej (store-carry-forward). Połączenie danych dwóch urządzeń to suma zbiorów, nic się nie nadpisuje.

## Co działa

- **Wszystkie ekrany:**
  - „Potrzebuję pomocy”, czyli zgłoszenie,
  - „Apteka” i „Magazyn punktu”: gotowość, „Spakuj”, „Nadane”, stan magazynu,
  - „Kursy” kuriera: „Biorę”, „Nie dam rady”, zapowiedzi,
  - „Dyżur”, ekran dyżurnego punktu: „Do wydania”, „Przyjmij”, „Odbiór”,
  - „Zgłoszenia”, czyli oś czasu zgłaszającego,
  - rutyny i dyżury,
  - „Kim jestem” i zegar demo.
- **Logika:** wybór źródła, planer CSA, kurier główny i zapasowy, terminy ważności danych. 225 testów automatycznych przechodzi (`flutter test`).
- **Wymiana przez prawdziwy Bluetooth.** Całe demo przeszło na trzech laptopach, z wyłączonym Wi-Fi.
- **Symulacja miasta** na prawdziwej logice aplikacji, opis niżej.

## Symulacja miasta

Czy sztafeta zadziała w mieście, a nie tylko na trzech laptopach? Sprawdziliśmy to
symulacją na prawdziwym kodzie aplikacji (`app/tool/symulacja_miasta.dart`).

**Jak:** losowa Warszawa z 24 punktami (5 aptek, jeden punkt zamknięty). Każdy sąsiad
ma dom i pracę: rano jedzie do pracy, po południu wraca, co trzeci ma jeszcze kurs
po sprawunki. Każda apteka ma na stanie 3–6 z 8 leków. W poniedziałek między 7:00
a 19:00 przychodzi 40 zgłoszeń. Zegar idzie co 5 minut przez 3 doby. Wybór apteki,
planer CSA, kurier główny i rezerwowy oraz oś czasu to te same funkcje co w aplikacji.
Symulowane jest tylko zachowanie ludzi: farmaceuta nadaje po „Spakuj”, dyżurny wydaje
paczkę, część kurierów nie przychodzi (połowa z nich uprzedza „Nie dam rady”),
odbiorca przychodzi z hasłem.

**Wynik** (odsetek leków w punkcie przy domu w ciągu 3 dni, mediana czasu):

| Sąsiadów z trasami | Wszyscy przychodzą | 20% kurierów nie przychodzi |
|---|---|---|
| 15  | 15% · 20 h | 15% · 20 h |
| 30  | 43% · 25 h | 35% · 24 h |
| 60  | 83% · 27 h | 73% · 29 h |
| 120 | 95% · 24 h | 83% · 24 h |

**Wnioski:** sieć zaczyna działać powyżej kilkudziesięciu osób z trasami. Kurier
rezerwowy sprawia, że nieobecność co piątego kuriera obniża wynik umiarkowanie.
Dostawa trwa około doby, bo większość ludzi jeździ raz rano i raz po południu.

**Dlaczego te wnioski mają sens, choć to symulacja:**
- **Decyzje podejmuje prawdziwy kod.** Wybór apteki, trasa, przydział kuriera
  głównego i rezerwowego oraz wydanie w punkcie to te same funkcje, które działają
  na laptopach w demo. Symulacja nie upraszcza aplikacji, tylko ludzi wokół niej.
- **Wnioski dotyczą kształtu, nie dokładnych liczb.** Że sieć zaczyna działać
  dopiero powyżej pewnej gęstości tras, wynika z samej idei przekazywania z rąk
  do rąk: paczka przejedzie tylko tam, gdzie ktoś i tak jedzie. To samo zjawisko
  znają sieci transportowe i sieci przenoszenia danych z urządzenia do urządzenia.
- **Czas około doby bierze się z rytmu dnia, a nie z naszych założeń.** Większość
  ludzi jeździ rano i po południu, więc paczka, która nie zdąży na popołudniowy
  kurs, czeka do rana. W prawdziwym mieście byłoby tak samo.
- **Założenia działają w obie strony.** Natychmiastowa wymiana danych i zawsze
  sumienni ludzie zawyżają wynik. Tylko dwa kursy dziennie na osobę i ubogie apteki
  go zaniżają. Nie twierdzimy, że te efekty się znoszą, ale żaden nie zmienia
  kierunku wniosków.

**Ograniczenia:** to ilustracja, nie prognoza. Symulacja zakłada natychmiastową
wymianę danych (w terenie Bluetooth jest wolniejszy) i ludzi, którzy zawsze klikają
poprawnie. Obejmuje tylko leki, bez żywności i higieny.

## Jak uruchomić demo

Potrzebny jest Linux z Bluetoothem i Flutterem. Kroki pierwszego uruchomienia są w [`app/README.md`](app/README.md).

1. Sparuj laptopy w ustawieniach Bluetootha. Wystarczy sparowanie, nie trzeba „łączyć”.
2. Uruchom aplikację:
   ```
   cd app
   flutter pub get
   flutter run -d linux                          # laptop zgłaszającego i kurierów
   POMOC_APTEKI=P01,P10 flutter run -d linux     # laptop aptek i dyżurnych
   ```
3. Na każdym laptopie kliknij „Od 8:30” i przejdź scenariusz demo.

**Scenariusz demo:** sąsiad zgłasza Letrox 75 dla sąsiadki z Żoliborza. Gotowość zgłaszają
dwie apteki, Kabaty i Grochów. Nadaje bliższa (Grochów), a dalsza wycofuje się sama. Główny
kurier nie przychodzi, więc paczkę bierze zapasowy. Paczka jedzie z przesiadkami przez dwa
punkty, a sąsiadka odbiera ją w punkcie przy domu na hasło. Drugie zgłoszenie jest do zamkniętego
punktu na Bielanach. Nie ma do niego trasy, więc żadna apteka nie zgłasza gotowości. Po
godzinie zgłaszający widzi najbliższą aptekę i przypomnienie o 112.

Zapasowe demo bez sprzętu: `cd app && dart run tool/symulator_demo.dart` przechodzi cały scenariusz w terminalu.

## Technologie

| Warstwa | Co i dlaczego |
|---|---|
| Aplikacja | **Flutter (Dart).** Demo na laptopach z Linuksem, a ten sam kod działa na Androidzie. Stan aplikacji: pakiet `provider`. |
| Dane | Lista niezmiennych zdarzeń (`app/lib/dane/zdarzenie.dart`), w prototypie trzymana w pamięci (`MagazynWPamieci`). SQLite to później druga implementacja tego samego interfejsu. |
| Wymiana | Bluetooth RFCOMM przez mały pomost w Pythonie (`app/pomost/pomost_bluetooth.py`), bo Dart nie ma gniazd Bluetooth. Działa tylko na Linuksie. Plan B: TCP w sieci lokalnej. Przy wymianie najpierw porównujemy skrót SHA-256 bazy, potem listy ID, potem idą brakujące zdarzenia, najważniejsze pierwsze. |
| Trasy | Connection Scan Algorithm (CSA): najwcześniejsze dotarcie z przesiadkami po rutynach traktowanych jak rozkład jazdy. |
| Mapa | Osobny prototyp w przeglądarce z mapą offline ([`map/README.md`](map/README.md)). W aplikacji Flutter jeszcze jej nie ma: punkt wybiera się z listy. |
| Inne pakiety | `uuid` (ID zdarzeń), `crypto` (SHA-256), `latlong2` (współrzędne) |
| Telefony | Ten sam kod Flutter. Wymieniamy tylko warstwę przesyłania (`Transport`): na Androidzie Google Nearby Connections (Bluetooth i Wi-Fi Direct). Później wspólna warstwa Bluetooth Low Energy dla Androida i iPhone'a. iPhone w tle ogranicza Bluetooth, więc tam wymiana działa głównie przy otwartej aplikacji. |

Pełny opis i uzasadnienia: [`docs/technologie.md`](docs/technologie.md).

## Ograniczenia

- **To godziny, czasem dni, a nie minuty.** Aplikacja nie zastępuje 112 i mówi to wprost. Gdy żadna apteka nie ma leku, wskazuje najbliższą aptekę. Gdy brakuje trasy, paczka czeka w punkcie. Oba komunikaty przypominają o 112.
- **Leki tylko z aptek**, bez leków kontrolowanych. Lista 81 substancji jest w [`app/lib/ui/lista_lekow.dart`](app/lib/ui/lista_lekow.dart).
- **Prototyp trzyma dane w pamięci.** Restart aplikacji je kasuje.
- **Prototyp nie broni się przed złośliwymi użytkownikami.** Projekt docelowy: koordynator punktu podpisuje dyżurnemu certyfikat na zmianę, a dane odbiorcy są szyfrowane.
- **Bez serwera nie wykluczymy każdej kolizji.** Gdy dane krążą wolno, dwa źródła mogą nadać tę samą rzecz. Wtedy nadmiar zostaje jako zapas w punkcie.

## Dokumenty

| Plik | Co tam jest |
|---|---|
| [`prezentacja/prezentacja.pdf`](prezentacja/prezentacja.pdf) | slajdy (źródło: `prezentacja/prezentacja.html`) |
| [`app/README.md`](app/README.md) | aplikacja: pierwsze uruchomienie, struktura kodu |
| [`map/README.md`](map/README.md) | prototyp mapy offline |
| [`app/tool/`](app/tool/) | `symulator_demo.dart` (demo w terminalu), `symulacja_miasta.dart` (symulacja miasta, `--skan` porównuje liczbę sąsiadów) |

---

## Szczegóły techniczne

### Dane

- **Wszystko jest zdarzeniem.** Zdarzeń się nie edytuje ani nie kasuje, a zmiana to nowe zdarzenie. Każde ma `id`, `typ`, `autor`, `idZgloszenia`, `tresc`, `utworzono`, `wazneDo` i `priorytet`.
- **Magazyn:** `MagazynZdarzen` w `app/lib/dane/magazyn_zdarzen.dart`. Prototyp ma jedną implementację, `MagazynWPamieci`.
- **Dane startowe** są w `app/lib/dane/dane_demo.dart`: 10 punktów, 8 rutyn i dyżury. Mają stałe ID, więc na każdym laptopie są identyczne.
- **Terminy ważności** są w `app/lib/dane/waznosc.dart`. Co 10 s przeterminowane zdarzenia są usuwane. Rutyna i dyżur żyją 7 dni, a zgłoszenie z paczką w drodze nie wygasa przed odbiorem, ale znika najpóźniej po 14 dniach.
- **Autor** to losowe ID urządzenia, nadawane przy każdym uruchomieniu. **Dlatego w trakcie demo nie restartujemy aplikacji.**

### Wymiana przez Bluetooth

- Aplikacja uruchamia w tle pomost `app/pomost/pomost_bluetooth.py` i rozmawia z nim liniami JSON. Pomost używa tylko biblioteki standardowej Pythona.
- Pomost otwiera serwer RFCOMM (kanał 4) i co ok. 10 s łączy się ze sparowanymi urządzeniami. Kliknięcie napisu „Bluetooth: …” na dole ekranu wymusza wymianę od razu.
- Po stronie aplikacji: `app/lib/komunikacja/bluetooth_transport.dart` (interfejs `Transport`) i `synchronizator.dart`.
- **Laptop bez Fluttera:** `python3 pomost_bluetooth.py --samodzielnie`. Wtedy w terminalu można wpisać np. `potrzebuje lewotyroksyna 75 µg | P04`, `lista` albo `wymiana`.
- **Ograniczenia:** działa tylko na Linuksie, a laptopy trzeba wcześniej sparować. Na telefonach wykrywanie urządzeń przejmie Nearby Connections.

### Zmienne środowiskowe

| Zmienna | Do czego |
|---|---|
| `POMOC_APTEKI=P01,P10` | laptop działa w imieniu tych punktów: dostaje ich magazyn demo i sam zgłasza za nie gotowość. `P06` (Sklep – Saska Kępa) ma żywność i higienę. |
| `POMOC_SASIEDZI=AA:BB:…` | wymieniaj się tylko z podanymi adresami (po przecinku), np. łańcuch A – B – C na demo |
| `POMOC_TCP_PORT=4000` | dodatkowo serwer w sieci lokalnej; sąsiad podaje adres `tcp:IP:4000` |
| `POMOC_BEZ_BLUETOOTH=1` | tylko sieć lokalna |

Dwie kopie aplikacji na jednym laptopie (próby bez drugiego komputera):

```
POMOC_BEZ_BLUETOOTH=1 POMOC_TCP_PORT=4001 POMOC_SASIEDZI=tcp:127.0.0.1:4002 flutter run -d linux
POMOC_BEZ_BLUETOOTH=1 POMOC_TCP_PORT=4002 POMOC_SASIEDZI=tcp:127.0.0.1:4001 flutter run -d linux
```
