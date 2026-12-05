# Mapa offline

Mapa Warszawy działająca bez internetu: punkty przekazania, paczki i ich trasy.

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
- spakować lokalnie czcionki **Noto Sans Regular i Noto Sans Bold** (tylko tych używają nasze warstwy) i ikony stylu,
- wgrać MapLibre GL JS do `vendor/` zamiast CDN,
- serwer musi obsługiwać zapytania „Range” (PMTiles ich wymaga; `python -m http.server`
  ich **nie** obsługuje, więc potrzebny jest inny serwer albo plan B z MBTiles),
- test przy wyłączonym Wi-Fi,
- podmiana stałej `STYL_MAPY` w `src/mapa.js`.

**Osoba B: co widać na mapie**
- dolny panel zamiast okienka (popup) po kliknięciu, duże elementy dotykowe,
- po wybraniu paczki: podświetlenie jej trasy i dopasowanie kamery do całej trasy,
- odświeżanie danych na żywo (`mapa.getSource('dane').setData(...)`),
- legenda,
- prawdziwa lista punktów przekazania w Warszawie zamiast danych przykładowych.

## Kontrakt danych

Mapa dostaje **jeden plik GeoJSON** (`FeatureCollection`). Każdy obiekt ma pole
`properties.kind`, które mówi, czym jest. Mapa nie wie nic o synchronizacji ani
o zdarzeniach. Dostaje gotowy „obraz sytuacji” i tylko go rysuje.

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

### `kind: "parcel"`: paczka

Geometria: `Point`, czyli miejsce, gdzie paczka jest teraz: w punkcie albo
ostatnio znana pozycja kuriera.

| Pole      | Typ            | Opis                                                          |
|-----------|----------------|---------------------------------------------------------------|
| `code`    | string         | Kod napisany markerem na paczce, np. `"K7-B2"`                |
| `what`    | string         | Krótko, co to jest, np. `"Insulina"`                          |
| `status`  | string         | `czeka` (leży w punkcie), `w_drodze`, `dostarczona`           |
| `pointId` | string \| null | ID punktu, w którym leży; `null`, gdy jest w drodze           |
| `urgent`  | boolean        | Pilna (np. leki)                                              |

Prywatność: w danych nie ma adresu odbiorcy, tylko punkt przekazania najbliżej niego.

### `kind: "leg"`: odcinek trasy paczki

Geometria: `LineString` od punktu do punktu. Na MVP to prosta linia albo
linia rutyny kuriera; później może to być prawdziwa trasa po ulicach.

| Pole          | Typ    | Opis                                                           |
|---------------|--------|----------------------------------------------------------------|
| `parcelCode`  | string | Kod paczki, której dotyczy odcinek                             |
| `fromPointId` | string | ID punktu startowego                                           |
| `toPointId`   | string | ID punktu docelowego                                           |
| `courier`     | string | Etykieta kuriera, np. `"Anna, rutyna 7:30"`                    |
| `departure`   | string | Planowany wyjazd, `"HH:MM"`                                    |
| `state`       | string | `done` (przejechany), `next` (najbliższy, wiążący), `planned` (szacunek) |

Wiążący jest tylko odcinek `next`. Odcinki `planned` to szacunek, liczony
od nowa w każdym punkcie, więc mapa pokazuje je słabiej.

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
| Paczka zwykła            | granat `#1F4E9E`     | kwadrat z kodem paczki obok                         |
| Paczka pilna             | czerwony `#C62828`   | większy kwadrat, kod + „PILNE”                      |
| Odcinek `next`           | granat `#1F4E9E`     | gruba linia ciągła (6 px)                           |
| Odcinek `planned`        | granat `#1F4E9E`     | cienka linia przerywana (3 px), półprzezroczysta    |
| Odcinek `done`           | szary `#8A8F98`      | cienka linia ciągła (3 px)                          |
| Moja pozycja (GPS)       | niebieski `#2979FF`  | kropka z jasną poświatą (standard z nawigacji)      |

Kontrast z białym tłem (sprawdzony): zielony 5.1:1, czerwony 5.6:1,
granat 8.0:1, czyli powyżej 4.5:1 (WCAG AA dla tekstu). Szary `#8A8F98` ma 3.3:1:
wystarcza dla kształtów (próg 3:1), ale tekst zamkniętych punktów jest
ciemniejszy (`#5F6368`).

Kolory są zebrane w jednym miejscu w kodzie (`src/kolory.js`), żeby zmiana palety
była zmianą jednej linijki.
