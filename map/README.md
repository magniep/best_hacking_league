# Mapa offline

Mapa Warszawy działająca bez internetu z punktami przekazania paczek:
zielone są otwarte (trwa dyżur), szare zamknięte. Mapa nie pokazuje paczek
ani ich statusu (to robi oś czasu u zamawiającego).

Mapa ma trzy zadania:
1. **pokazać punkty** i ich stan,
2. **zamawiający zaznacza swój dom**: cel dostawy (krok 3 zgłoszenia).
   Dostawa jest do domu, a nie do punktu,
3. **dawca wybiera punkt**, do którego sam zaniesie rzecz („zaniosę tutaj”),
   z mapy albo z listy najbliższych punktów.

## Docelowo: Flutter, `flutter_map`

Aplikacja jest we Flutterze, a demo na laptopach z Windows. MapLibre we
Flutterze nie działa na komputerze, więc mapę robimy w **`flutter_map`**
(+ `latlong2` do współrzędnych i odległości). Ogólny opis technologii:
[`docs/technologie.md`](../docs/technologie.md).

### Co przenosimy z prototypu bez zmian

- **kontrakt danych** (niżej): lista punktów z polem `open`,
- **paletę i kształty**: pełne zielone koło = otwarty, puste szare = zamknięty,
- **dane przykładowe**: [`data/przyklad.geojson`](data/przyklad.geojson).

Kod JS i warstwy MapLibre się nie przenoszą. W `flutter_map` punkty to zwykłe
widgety (`MarkerLayer`), więc jest nawet prościej.

### Proponowany interfejs widgetu

Mapa nie wie nic o zdarzeniach ani synchronizacji. Dostaje listę punktów
i zgłasza, co wybrał użytkownik. `PunktPrzekazania` jest już w kodzie:
[`app/lib/dane/model.dart`](../app/lib/dane/model.dart).

```dart
enum TrybMapy { podglad, zaznaczDom, wybierzPunkt }

MapaPunktow(
  punkty: List<PunktPrzekazania>,
  tryb: TrybMapy,
  mojaPozycja: LatLng?,                            // z GPS albo ustawiona ręcznie
  dom: LatLng?,                                    // zaznaczony dom (tryb zaznaczDom)
  onZaznaczonoDom: (LatLng dom) {...},            // zamawiający, krok 3 zgłoszenia
  onWybranoPunkt: (PunktPrzekazania p) {...},     // dawca, „Zaniosę tutaj”
  onUstawionoPozycje: (LatLng p) {...},           // ręczne „Jestem tutaj”
)
```

- **`zaznaczDom`**: dotknięcie mapy stawia znacznik domu (można go przesunąć),
  przycisk „To mój dom” zatwierdza. Punkty są widoczne, ale nieklikalne.
- **`wybierzPunkt`**: dotknięcie punktu otwiera panel z przyciskiem
  **„Zaniosę tutaj”**. Zamknięte punkty są widoczne, ale nie da się ich wybrać.
- **`podglad`**: tylko oglądanie (punkty i ich szczegóły).

Gdy warstwa danych przeliczy stan punktów (np. ktoś zaczął dyżur), przekazuje
nową listę i widget się przerysowuje.

## Mapa podkładowa offline

To główna rzecz do sprawdzenia w pierwszej godzinie. Kolejność prób:

1. **Kafelki wektorowe z pliku PMTiles**: `vector_map_tiles` + wtyczka do
   PMTiles. Mały plik (30–60 MB dla Warszawy, `pmtiles extract` z Protomaps,
   bbox Warszawy, maxzoom 15). Trzeba sprawdzić, czy działa na Windows.
2. **Plan B: własny prosty podkład z OpenStreetMap.** Główne ulice, Wisła i
   granice dzielnic jako GeoJSON, rysowane przez `PolylineLayer` /
   `PolygonLayer`. Kilka MB, zero dodatkowych pakietów, działa wszędzie.
   Graf dróg Warszawy ma już skrypt na gałęzi `osm_demo`; można z niego
   wyeksportować główne ulice.

**Nie pobierajcie hurtowo kafelków z `tile.openstreetmap.org`.** Zasady OSM
tego zabraniają, a serwer blokuje takie pobieranie.

Plik mapy (`*.pmtiles`, `*.mbtiles`) nie trafia do repo (jest w `.gitignore`).

## Podział pracy

**Osoba A: podkład działa offline**
- sprawdzić wariant 1 (PMTiles we `flutter_map` na Windows), a jeśli nie
  działa w ciągu ok. godziny, przejść na wariant 2,
- stonowany, jasny podkład, żeby nasze punkty były najmocniejsze na ekranie,
- test przy wyłączonym Wi-Fi,
- opisać tutaj, skąd wziąć plik mapy i jak go wygenerować.

**Osoba B: punkty, dom i wybór punktu**
- widget `MapaPunktow` z punktami wg palety (niżej) i nazwami, w trzech trybach
  (`podglad`, `zaznaczDom`, `wybierzPunkt`),
- **zaznaczanie domu** zamawiającego: znacznik domu, przycisk „To mój dom”,
- dotknięcie punktu (tryb dawcy): dolny panel z nazwą, „Otwarte do 18:00” /
  „Zamknięte”, adresem i dużym przyciskiem **„Zaniosę tutaj”**,
- **lista najbliższych punktów** dla dawcy, posortowana po odległości od jego
  pozycji (otwarte na górze), jako alternatywa dla mapy,
- **ręczne ustawienie pozycji** (np. przytrzymanie na mapie: „Jestem tutaj”),
  bo laptop nie ma GPS,
- legenda (zielony = otwarty, szary = zamknięty),
- prawdziwa lista punktów przekazania w Warszawie zamiast danych przykładowych.

Osoba B nie czeka na osobę A: do czasu podkładu offline pracuje na zwykłym
podkładzie z internetu albo na samych punktach na pustym tle.

## Prototyp w przeglądarce (ten folder)

Strona w `index.html` (MapLibre GL JS) to szybki prototyp: pokazuje kontrakt,
paletę i dane przykładowe na prawdziwej mapie. Nie jest częścią aplikacji.

Uruchomienie (strona musi być serwowana przez HTTP):

```
python -m http.server 8123 --bind 127.0.0.1 --directory map
```

i otworzyć http://localhost:8123. Podkład i biblioteka MapLibre są pobierane
z internetu.

| Plik                     | Co to jest                                  |
|--------------------------|---------------------------------------------|
| `index.html`             | Strona z mapą                               |
| `src/mapa.js`            | Wczytanie danych i warstwy na mapie         |
| `src/kolory.js`          | Paleta w jednym miejscu                     |
| `data/przyklad.geojson`  | Dane przykładowe zgodne z kontraktem        |

## Kontrakt danych

Dane przykładowe są w **jednym pliku GeoJSON** (`FeatureCollection`) z listą
punktów przekazania. W aplikacji te same pola trafiają do klasy
`PunktPrzekazania` (wyżej). Każdy obiekt ma pole `properties.kind` (na razie zawsze `"point"`),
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
| `open`      | boolean           | Czy teraz trwa czyjś dyżur. Liczy go warstwa danych z grafiku dyżurów i zgłoszeń „w punkcie nikogo nie ma”. |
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
| Dom zamawiającego        | granat `#1F4E9E`     | ikona domku na znaczniku (pinezce), większa niż punkty |

Kontrast z białym tłem (sprawdzony): zielony 5.1:1, granat 8.0:1, czyli
powyżej 4.5:1 (WCAG AA dla tekstu). Szary `#8A8F98` ma 3.3:1: wystarcza dla kształtów
(próg 3:1), ale tekst zamkniętych punktów jest ciemniejszy (`#5F6368`).

Kolory trzymamy w jednym miejscu w kodzie (w prototypie `src/kolory.js`),
żeby zmiana palety była zmianą jednej linijki. We Flutterze:

```dart
class KoloryMapy {
  static const punktOtwarty   = Color(0xFF1B7F3B);
  static const punktZamkniety = Color(0xFF8A8F98);
  static const tekstZamkniety = Color(0xFF5F6368);
  static const mojaPozycja    = Color(0xFF2979FF);
  static const dom            = Color(0xFF1F4E9E);
  static const tekst          = Color(0xFF1A1A1A);
  static const obwodka        = Color(0xFFFFFFFF);
}
```
