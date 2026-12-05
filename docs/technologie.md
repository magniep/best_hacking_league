# Technologie

Aplikacja mobilna we **Flutterze (język Dart)**, na **Androida**.
Telefony wymieniają się danymi bezpośrednio przez Bluetooth i Wi-Fi,
bez internetu i bez serwera.

> Ten plik jest też częścią wymaganej dokumentacji projektu
> („informacja na temat wykorzystanych rozwiązań i technologii”).

## Dlaczego Flutter i Android

- **Jeden kod, szybki rozwój.** Hot reload pozwala zobaczyć zmianę w UI w sekundę,
  a to ma znaczenie przy 24 godzinach pracy.
- **Komunikacja offline wymaga aplikacji natywnej.** Przeglądarka nie ma dostępu
  do Bluetooth i Wi-Fi Direct w potrzebnym zakresie, a Flutter ma gotową wtyczkę.
- **Android, nie iPhone.** Na iPhonie Apple ogranicza Bluetooth w tle, a Android
  i iPhone nie łączą się bezpośrednio przez te same API. iPhone trafia do planów
  rozwoju.
- **Demo na fizycznych telefonach.** Emulator nie ma prawdziwego Bluetootha,
  więc do testów komunikacji potrzebne są 3–4 telefony z Androidem.

## Pakiety

| Do czego                       | Pakiet                                   | Uwagi |
|--------------------------------|------------------------------------------|-------|
| Komunikacja telefon–telefon    | `nearby_connections`                     | Nakładka na Google Nearby Connections (Bluetooth + Wi-Fi Direct), działa w pełni offline. Strategia `P2P_CLUSTER` (każdy z każdym). Wymaga Usług Google Play na telefonie. |
| Baza danych w telefonie        | `sqflite` (albo `drift`)                 | SQLite. Przechowuje listę zdarzeń (RUTYNA, ZLECENIE, BIORĘ, …). |
| Mapa                           | `maplibre_gl`                            | MapLibre, ten sam silnik i format stylu co prototyp w `map/`. Plan B: `flutter_map` + wtyczka do PMTiles. |
| Lokalizacja                    | `geolocator`                             | GPS działa bez internetu. |
| Uprawnienia                    | `permission_handler`                     | Bluetooth (skan, rozgłaszanie, łączenie), Wi-Fi w pobliżu, lokalizacja. |
| Powiadomienia                  | `flutter_local_notifications`            | Tylko dla osoby wskazanej na najbliższy odcinek. |
| Skrót bazy przy spotkaniu      | `crypto`                                 | SHA-256 ze zbioru ID zdarzeń: równe skróty = brak wymiany. |
| Unikalne ID                    | `uuid`                                   | ID zdarzeń i losowe ID telefonu. |
| Praca w tle (poza MVP)         | `flutter_foreground_task`                | Android wymaga usługi pierwszoplanowej, żeby skanować przy wygaszonym ekranie. Na demo wystarczy otwarta aplikacja. |

Wyznaczanie trasy (CSA) i reguły wyboru kuriera piszemy sami w czystym Dart,
bez bibliotek. To mało kodu i działa lokalnie na danych z telefonu.

## Architektura

Cztery warstwy. Każda zależy tylko od warstwy pod sobą, więc można je pisać
równolegle.

```
┌─────────────────────────────────────────────┐
│ UI (ekrany, mapa)                           │
├─────────────────────────────────────────────┤
│ Logika: stan zleceń z listy zdarzeń,        │
│ CSA (trasa A→B), kolejka chętnych,          │
│ reguła zwycięzcy, wygasanie rezerwacji      │
├─────────────────────────────────────────────┤
│ Dane: SQLite, lista niezmiennych zdarzeń    │
├─────────────────────────────────────────────┤
│ Komunikacja: interfejs Transport            │
│  ├─ NearbyTransport   (telefony, Bluetooth) │
│  └─ FakeTransport     (testy, bez telefonów)│
└─────────────────────────────────────────────┘
```

**Interfejs `Transport`** ukrywa sposób przesyłania. Logika mówi tylko „oto
zdarzenia, których sąsiad nie ma”. `FakeTransport` pozwala testować logikę
w jednym procesie, bez fizycznych telefonów, a później można dopisać np.
przekaźnik przez internet, gdy sieć wraca, bez zmian w reszcie aplikacji.

## Struktura repozytorium

| Folder  | Co tam jest |
|---------|-------------|
| `app/`  | Aplikacja Flutter |
| `map/`  | Prototyp mapy w przeglądarce: kontrakt danych GeoJSON, paleta, dane przykładowe. Styl i dane przenosimy do `maplibre_gl`. |
| `docs/` | Dokumentacja |

## Przygotowanie komputera

1. Flutter SDK (`flutter doctor` ma nie pokazywać błędów dla Androida).
2. Android Studio z Android SDK.
3. Telefon z Androidem: włączone opcje programisty i debugowanie USB.
4. W projekcie `minSdkVersion` co najmniej 23.

## Do sprawdzenia w pierwszej godzinie

- **Czas nawiązania połączenia w Nearby Connections** między dwoma telefonami.
  Jeśli jest za długi, plan B: najważniejsze dane w samym sygnale Bluetooth,
  bez łączenia.
- **Czy `maplibre_gl` wczytuje plik mapy offline** (PMTiles albo MBTiles)
  na Androidzie. Jeśli nie, przechodzimy na `flutter_map`.
- **Uprawnienia Bluetooth na Androidzie 12+**: trzeba o nie poprosić w aplikacji,
  inaczej Nearby nic nie znajdzie.
