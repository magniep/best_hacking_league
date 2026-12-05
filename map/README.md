# Mapa offline

Mapa Warszawy działająca bez internetu z punktami przekazania paczek:
zielone są otwarte (trwa dyżur), szare zamknięte. Mapa nie pokazuje paczek
ani ich statusu.

Działa w przeglądarce (MapLibre GL JS). Te same pliki stylu i danych zadziałają
w aplikacji na Androida (MapLibre Native albo WebView), więc nic się nie zmarnuje,
niezależnie od tego, czy demo będzie na laptopach, czy na telefonach.

## Uruchomienie

Strona musi być serwowana przez HTTP (moduły JS i `fetch` nie działają z `file://`):

```
cd map
python -m http.server 8123
```

i otworzyć http://localhost:8123.

Na razie podkład mapy i biblioteka MapLibre są pobierane z internetu.
Wersja offline to zadanie osoby A (niżej).

## Struktura

| Plik                     | Co to jest                                                |
|--------------------------|-----------------------------------------------------------|
| `index.html`             | Strona z mapą                                             |
| `src/mapa.js`            | Wczytanie danych i warstwy na mapie                       |
| `src/kolory.js`          | Paleta w jednym miejscu                                   |
| `data/przyklad.geojson`  | Dane przykładowe zgodne z kontraktem                      |

## Podział pracy

**Osoba A: mapa działa offline**
- wygenerować `warszawa.pmtiles` (Protomaps, `pmtiles extract`, bbox Warszawy, maxzoom 15),
- lokalny styl w wysokim kontraście, który czyta ten plik (biblioteka `pmtiles` + `maplibregl.addProtocol`),
- spakować lokalnie czcionkę **Noto Sans Regular** (tylko jej używają nasze etykiety; podkład może wymagać też Bold i Italic) i ikony stylu,
- wgrać MapLibre GL JS do `vendor/` zamiast CDN,
- serwer musi obsługiwać zapytania „Range” (PMTiles ich wymaga; `python -m http.server`
  ich **nie** obsługuje, więc potrzebny jest inny serwer albo plan B z MBTiles),
- test przy wyłączonym Wi-Fi,
- podmiana stałej `STYL_MAPY` w `src/mapa.js`.

**Osoba B: co widać na mapie**
- dolny panel zamiast okienka (popup) po kliknięciu, duże elementy dotykowe,
- odświeżanie na żywo, gdy punkt się otwiera albo zamyka (`mapa.getSource('punkty').setData(...)`),
- legenda (zielony = otwarty, szary = zamknięty),
- prawdziwa lista punktów przekazania w Warszawie zamiast danych przykładowych.

## Kontrakt danych

Mapa dostaje **jeden plik GeoJSON** (`FeatureCollection`) z listą punktów
przekazania. Każdy obiekt ma pole `properties.kind` (na razie zawsze `"point"`),
żeby w przyszłości dało się dodać inne rodzaje obiektów bez zmiany formatu.
Mapa nie wie nic o synchronizacji ani o zdarzeniach. Dostaje gotową listę
punktów ze stanem i tylko ją rysuje.

> **Uwaga:** w GeoJSON współrzędne są w kolejności **`[długość, szerokość]`**,
> czyli dla Warszawy `[21.01, 52.23]`, a nie odwrotnie.

### `kind: "point"`: punkt przekazania

Geometria: `Point`.

| Pole        | Typ               | Opis                                                        |
|-------------|-------------------|-------------------------------------------------------------|
| `id`        | string            | Unikalne ID punktu, np. `"P01"`                             |
| `name`      | string            | Nazwa do wyświetlenia, np. `"Parafia św. Barbary"`          |
| `category`  | string            | `parafia`, `dom_kultury`, `apteka`, `sklep`, `biblioteka`, `inne` |
| `address`   | string            | Adres punktu (to miejsce publiczne, nie prywatne)           |
| `open`      | boolean           | Czy teraz trwa czyjś dyżur                                  |
| `openUntil` | string \| null    | Do której trwa dyżur, `"HH:MM"`; `null`, gdy zamknięty      |

Przykład: [`data/przyklad.geojson`](data/przyklad.geojson).

## Paleta i symbole

Jury ocenia czytelność: wysoki kontrast, jasna hierarchia, użycie w stresie.
Zasady:

- **Jasne tło mapy.** Na zewnątrz, w słońcu, ciemny motyw jest nieczytelny.
- **Kolor nigdy nie jest jedyną informacją.** Zawsze idzie z kształtem albo
  etykietą, bo część ludzi nie rozróżnia czerwieni i zieleni.
- **Mapa podkładowa jest stonowana**, a nasze dane są najmocniejsze na ekranie.
- Elementy dotykowe mają co najmniej 48 px.

| Element                  | Kolor                | Kształt / styl                                      |
|--------------------------|----------------------|-----------------------------------------------------|
| Punkt otwarty            | zielony `#1B7F3B`    | pełne koło, biała obwódka, nazwa obok               |
| Punkt zamknięty          | szary `#8A8F98`      | puste koło (sama obwódka), nazwa ciemnoszara `#5F6368` |
| Moja pozycja (GPS)       | niebieski `#2979FF`  | kropka z jasną poświatą (standard z nawigacji)      |

Kontrast z białym tłem (sprawdzony): zielony 5.1:1, czyli powyżej 4.5:1
(WCAG AA dla tekstu). Szary `#8A8F98` ma 3.3:1: wystarcza dla kształtów
(próg 3:1), ale tekst zamkniętych punktów jest ciemniejszy (`#5F6368`).

Kolory są zebrane w jednym miejscu w kodzie (`src/kolory.js`), żeby zmiana palety
była zmianą jednej linijki.
