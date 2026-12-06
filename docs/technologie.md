# Technologie

Aplikacja we **Flutterze (język Dart)**. Na hackathonie działa na **laptopach
z Linuksem**, a ten sam kod trafi później na **telefony**. Urządzenia wymieniają
się danymi bez internetu i bez centralnego serwera.

> Ten plik jest częścią wymaganej dokumentacji projektu
> („informacja na temat wykorzystanych rozwiązań i technologii”).

## Dlaczego Flutter

- **Jeden kod na laptopy (demo) i telefony (docelowo).** Logika, dane i ekrany
  są wspólne. Różni się tylko warstwa przesyłania danych (`Transport`).
- **Szybki rozwój.** Hot reload pokazuje zmianę w UI w sekundę, a to ma
  znaczenie przy 24 godzinach pracy.
- **Demo na laptopach.** Emulator nie ma prawdziwego Bluetootha, a laptopy są
  pewniejsze na scenie.

## Dlaczego Linux

Dart nie ma gniazd Bluetooth, więc wymianę prowadzi mały skrypt w Pythonie
(„pomost”). Gniazda Bluetooth (RFCOMM) są w bibliotece standardowej Pythona
tylko na Linuksie. Na Windowsie aplikacja się uruchomi, ale bez wymiany przez
Bluetooth, więc Windows nie jest platformą demo.

## Pakiety i narzędzia

| Do czego | Co | Uwagi |
|---|---|---|
| Stan aplikacji | `provider` | Magazyn zdarzeń, zegar demo, inwentarz, „Kim jestem”. |
| Unikalne ID | `uuid` | ID zdarzeń i losowe ID urządzenia. |
| Skrót bazy | `crypto` | SHA-256 z posortowanych ID zdarzeń: równe skróty = brak wymiany. |
| Współrzędne | `latlong2` | Położenie punktów; odległość apteki od celu (czas czekania 5 min/km). |
| Bluetooth na laptopach | `app/pomost/pomost_bluetooth.py` | Python 3, tylko biblioteka standardowa. Serwer RFCOMM na kanale 4, co ok. 10 s łączy się ze sparowanymi urządzeniami. Aplikacja uruchamia go sama i rozmawia z nim liniami JSON. |
| Plan B: sieć lokalna | ten sam pomost, TCP | `POMOC_TCP_PORT`, `POMOC_BEZ_BLUETOOTH`: wymiana po Wi-Fi bez internetu. |
| Mapa | prototyp w `map/` (przeglądarka, JS) | We Flutterze mapy jeszcze nie ma: punkt docelowy wybiera się z listy. Plan: `flutter_map` z mapą offline, szczegóły w [`map/README.md`](../map/README.md). |
| Telefony (plan) | `nearby_connections` | Google Nearby Connections (Bluetooth + Wi-Fi Direct), w pełni offline. Android. |

Wyznaczanie trasy (**CSA**, Connection Scan Algorithm, jak w rozkładach jazdy),
wybór apteki, kuriera głównego i zapasowego piszemy sami w czystym Dart,
bez bibliotek. To mało kodu, działa lokalnie i ma testy (`flutter test`).

## Architektura

Cztery warstwy. Każda zależy tylko od warstwy pod sobą.

```
┌──────────────────────────────────────────────────┐
│ UI: zgłoszenie (leki, żywność, higiena), apteka  │
│     i magazyn, kurier, dyżurny, oś czasu         │
├──────────────────────────────────────────────────┤
│ Logika: wybór źródła, CSA, kurier główny         │
│ i zapasowy, stan paczki, wygasanie danych        │
├──────────────────────────────────────────────────┤
│ Dane: lista niezmiennych zdarzeń                 │
│       (MagazynWPamieci; SQLite później)          │
├──────────────────────────────────────────────────┤
│ Komunikacja: interfejs Transport                 │
│  ├─ BluetoothTransport  laptopy (pomost Python)  │
│  │                      + TCP jako plan B        │
│  └─ NearbyTransport     telefony (plan)          │
└──────────────────────────────────────────────────┘
```

**Interfejs `Transport`** ukrywa sposób przesyłania. Logika mówi tylko „oto
zdarzenia, których sąsiad nie ma”. Wymiana wygląda tak samo z każdym
partnerem, czy to inny laptop, telefon czy serwer:

1. skrót bazy (SHA-256 z posortowanych ID zdarzeń),
2. jeśli różny: pełne listy ID,
3. brakujące zdarzenia, **zamknięcia (DOSTARCZONE, ANULOWANE) najpierw**.

## Telefony: Android i iPhone

- **Android:** ten sam kod Flutter. Podmieniamy tylko `Transport` na Google
  Nearby Connections.
- **Android i iPhone razem (plan):** wspólna warstwa Bluetooth Low Energy, żeby
  telefony obu systemów wymieniały się danymi bezpośrednio. iPhone w tle
  ogranicza Bluetooth, więc tam wymiana działa głównie przy otwartej aplikacji.

## Dane

Każde zdarzenie ma pola:

| Pole | Opis |
|---|---|
| `id` | Unikalne ID zdarzenia (dane demo: stałe `demo-...`) |
| `typ` | Jeden z typów (niżej) |
| `autor` | Losowe ID urządzenia; przy remisach rozstrzyga mniejsze ID |
| `id_zgloszenia` | Którego zgłoszenia dotyczy. Dla ZLECENIA jego własne `id`; dla RUTYNY, DYŻURU i PUNKTU_PUSTEGO brak |
| `tresc` | Dane zależne od typu (niżej) |
| `utworzono` | Kiedy powstało |
| `wazne_do` | Po tym czasie urządzenie samo je usuwa |
| `priorytet` | Kolejność przy wymianie: zamknięcia (2) > pilne (1) > zwykłe (0) |

Zdarzeń się nie zmienia ani nie nadpisuje. Stan zgłoszenia liczy się z ich
listy, a połączenie danych dwóch urządzeń to suma zbiorów. Czas w JSON jest
zawsze w UTC. W prototypie dane są tylko w pamięci: zamknięcie aplikacji je
kasuje. SQLite to druga implementacja interfejsu `MagazynZdarzen`.

Zgłoszenie ma kategorię: **leki** (wydaje tylko apteka), **żywność** albo
**higiena** (wydaje punkt z magazynem). Kod paczki zaczyna się literą
kategorii: `L-`, `Z-`, `H-`.

### Typy zdarzeń

Kod: [`app/lib/dane/zdarzenie.dart`](../app/lib/dane/zdarzenie.dart).

Aktualnie według [`finalny_plan.md`](../robocze/finalny_plan.md), rozdział 7. Ruch paczki
(PRZEKAZANE, ODEBRANE, DOSTARCZONE) zapisuje tylko dyżurny punktu.

| Typ | Kto tworzy | Znaczenie | Treść |
|---|---|---|---|
| RUTYNA | kurier | Regularny przejazd z punktu A do B; kurs = (ID rutyny, dzień). Ważna 7 dni | nazwa, z punktu, do punktu, dni tygodnia, odjazd, przyjazd |
| DYŻUR | dyżurny | Zmiana w punkcie: punkt jest wtedy otwarty | punkt, początek, koniec |
| ZLECENIE | zgłaszający | „Potrzebuję pomocy” (lek, żywność albo higiena) do punktu przy domu, odbiór na hasło | kategoria, nazwa, dom (okolica), punkt docelowy, lek, dawka, ilość, „nie mogę wyjść”, „w imieniu”, skrót hasła, pilne |
| OFERTA | aplikacja apteki lub punktu | GOTOWOŚĆ apteki (lek) albo punktu z magazynem (żywność, higiena) do nadania | ilość, punkt |
| BIORĘ | kurier | Zapowiedź: zabiorę paczkę tym kursem | z punktu, do punktu, odbiór, ID rutyny |
| ODEBRANE | dyżurny | Paczka wydana kurierowi danego kursu | punkt, kod paczki, ID kursu |
| PRZEKAZANE | dyżurny (w aptece farmaceuta) | Paczka przyjęta do punktu; w aptece = nadana | punkt, kod paczki |
| DOSTARCZONE | dyżurny punktu docelowego | Paczka wydana zgłaszającemu na hasło. **Zamyka zgłoszenie** | punkt |
| ANULOWANE | zgłaszający | Zgłoszenie anulowane. **Zamyka zgłoszenie** | powód |
| REZYGNACJA | autor cofanego zdarzenia / kurier | Cofa własną RUTYNĘ, BIORĘ albo OFERTĘ; albo „Nie dam rady” na kurs bez BIORĘ | ID cofanego zdarzenia albo ID kursu + dzień |
| PUNKT_PUSTY | kurier | „Nikogo nie ma”: punkt traktujemy jako zamknięty | punkt |

## Serwery (gdy wraca internet)

- Serwer to **tylko magazyn zdarzeń**, bez własnej logiki. Synchronizuje się
  tym samym sposobem co dwa urządzenia.
- Serwerów może być wiele, żaden nie jest główny. Synchronizują się między sobą.
- Awaria serwera niczego nie psuje: każde urządzenie ma pełną kopię danych.
- To plan: w prototypie serwera jeszcze nie ma.

## Struktura repozytorium

| Folder | Co tam jest |
|---|---|
| `app/` | Aplikacja Flutter, pomost Bluetooth, testy, symulatory. Pierwsze uruchomienie: [`app/README.md`](../app/README.md) |
| `map/` | Prototyp mapy w przeglądarce: kontrakt danych GeoJSON, paleta, dane przykładowe |
| `prezentacja/` | Slajdy (PDF i źródło HTML) |
| `docs/` | Dokumentacja |
| `robocze/` | Dokumenty robocze zespołu z hackathonu (plan, podział pracy, ściąga demo) |

## Przygotowanie komputera

1. **Linux** (np. Ubuntu) z Bluetoothem.
2. **Flutter SDK**, np. `sudo snap install flutter --classic`. `flutter doctor`
   ma pokazywać zielone „Linux toolchain”.
3. Biblioteki do budowania: `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev`
   (na niektórych systemach też `libstdc++-15-dev`).
4. **Python 3** (jest w systemie) do pomostu Bluetooth.
5. Sparowanie laptopów w ustawieniach Bluetootha.
6. Na później (telefony): Android Studio z Android SDK.
