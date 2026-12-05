# Technologie

Aplikacja we **Flutterze (język Dart)**. Na hackathonie działa na **laptopach
z Windows**, a ten sam kod trafi później na **Androida**. Urządzenia wymieniają
się danymi bez internetu i bez centralnego serwera.

> Ten plik jest też częścią wymaganej dokumentacji projektu
> („informacja na temat wykorzystanych rozwiązań i technologii”).

## Dlaczego Flutter

- **Jeden kod na laptopy (demo) i telefony (docelowo).** Logika, baza i ekrany
  są wspólne; różni się tylko sposób przesyłania danych.
- **Szybki rozwój.** Hot reload pokazuje zmianę w UI w sekundę, a to ma
  znaczenie przy 24 godzinach pracy.
- **Demo na laptopach.** Emulator nie ma prawdziwego Bluetootha, a laptopy są
  pewniejsze na scenie. Spotkanie dwóch telefonów udaje przycisk
  „laptopy są blisko”.
- **iPhone poza MVP.** Apple ogranicza Bluetooth w tle, a Android i iPhone nie
  łączą się bezpośrednio przez te same API.

## Pakiety

| Do czego                    | Pakiet                                      | Uwagi |
|-----------------------------|---------------------------------------------|-------|
| Baza danych                 | `sqflite_common_ffi` (albo `drift`)         | SQLite. **Zwykły `sqflite` nie działa na Windows.** `drift` działa wszędzie i daje typowane zapytania. |
| Mapa                        | `flutter_map`                               | MapLibre we Flutterze nie działa na komputerze. Mapa offline: patrz `map/README.md`. |
| Komunikacja na laptopach    | `dart:io` (gniazda UDP/TCP)                 | Sieć lokalna bez internetu (np. hotspot z telefonu albo router bez łącza). Bez dodatkowych pakietów. |
| Komunikacja na telefonach   | `nearby_connections`                        | Google Nearby Connections (Bluetooth + Wi-Fi Direct), w pełni offline. Tylko Android, poza demo. |
| Serwer (gdy wraca internet) | Dart (`dart:io` albo `shelf`)               | Ten sam język co aplikacja, ten sam kod wymiany. |
| Lokalizacja                 | `geolocator`                                | GPS bez internetu. Na laptopie zwykle brak GPS, więc pozycję wybiera się ręcznie. |
| Powiadomienia               | `flutter_local_notifications`               | Tylko dla osoby wskazanej na najbliższy odcinek i dla zamawiającego. |
| Skrót bazy                  | `crypto`                                    | SHA-256 ze zbioru ID zdarzeń: równe skróty = brak wymiany. |
| Unikalne ID                 | `uuid`                                      | ID zdarzeń i losowe ID urządzenia. |

Wyznaczanie trasy (CSA), kolejkę chętnych i regułę zwycięzcy piszemy sami
w czystym Dart, bez bibliotek. To mało kodu i działa lokalnie.

## Architektura

Cztery warstwy. Każda zależy tylko od warstwy pod sobą, więc można je pisać
równolegle.

```
┌──────────────────────────────────────────────────┐
│ UI: zgłoszenie w 3 krokach, mapa punktów,        │
│     oś czasu paczki, przycisk „Synchronizuj”     │
├──────────────────────────────────────────────────┤
│ Logika: stan zleceń z listy zdarzeń, CSA,        │
│ kolejka chętnych, reguła zwycięzcy, wygasanie    │
├──────────────────────────────────────────────────┤
│ Dane: SQLite, jedna tabela niezmiennych zdarzeń  │
├──────────────────────────────────────────────────┤
│ Komunikacja: interfejs Transport                 │
│  ├─ LanTransport     laptopy, sieć lokalna       │
│  │                   + przycisk „laptopy są blisko” │
│  ├─ ServerTransport  serwer, gdy wraca internet  │
│  ├─ NearbyTransport  telefony (poza demo)        │
│  └─ FakeTransport    testy w jednym procesie     │
└──────────────────────────────────────────────────┘
```

**Interfejs `Transport`** ukrywa sposób przesyłania. Logika mówi tylko „oto
zdarzenia, których sąsiad nie ma”. Wymiana wygląda tak samo z każdym
partnerem, czy to inny laptop, telefon czy serwer:

1. skrót bazy (SHA-256 z posortowanych ID zdarzeń),
2. jeśli różny: pełne listy ID,
3. brakujące zdarzenia, **zamknięcia (DOSTARCZONE, ANULOWANE) najpierw**.

## Baza danych

Jedna tabela zdarzeń:

| Kolumna          | Typ      | Opis                                                   |
|------------------|----------|--------------------------------------------------------|
| `id`             | UUID     | Unikalne ID zdarzenia (dane demo: stałe `demo-...`)    |
| `typ`            | tekst    | Jeden z 12 typów (niżej)                               |
| `autor`          | tekst    | Losowe ID urządzenia. Potrzebne do reguły zwycięzcy („przy remisie mniejsze ID”) i kolejki chętnych |
| `id_zgloszenia`  | UUID     | Którego zgłoszenia dotyczy. Dla ZLECENIA jego własne `id`; dla RUTYNY, DYŻURU i PUNKTU_PUSTEGO brak |
| `tresc`          | JSON     | Dane zależne od typu (niżej)                           |
| `utworzono`      | czas     | Kiedy powstało                                         |
| `wazne_do`       | czas     | Po tym czasie urządzenie samo je usuwa                 |
| `priorytet`      | liczba   | Kolejność przy wymianie: zamknięcia (2) > pilne (1) > zwykłe (0) |

Zdarzeń się nie zmienia ani nie nadpisuje. Stan zgłoszenia liczy się z ich
listy, a połączenie danych dwóch urządzeń to suma zbiorów. Czas w JSON jest
zawsze w UTC.

### Typy zdarzeń

Kod: [`app/lib/dane/zdarzenie.dart`](../app/lib/dane/zdarzenie.dart).

| Typ            | Kto tworzy        | Znaczenie                                                    | Treść |
|----------------|-------------------|--------------------------------------------------------------|-------|
| RUTYNA         | kurier            | Regularny przejazd z punktu A do B o danej godzinie          | nazwa, z punktu, do punktu, dni tygodnia, odjazd, przyjazd |
| DYŻUR          | wolontariusz      | Zmiana w punkcie: punkt jest wtedy otwarty                   | punkt, początek, koniec |
| ZLECENIE       | zamawiający       | „Potrzebuję X do domu”: od kogokolwiek albo z punktu A       | kategoria, nazwa, **dom (miejsce na mapie)**, z punktu (brak = od kogokolwiek), kod paczki, pilne |
| OFERTA         | dawca             | „Mam X, zaniosę do punktu P do godziny T”                    | ilość, punkt, do kiedy |
| WYBÓR_DAWCY    | zamawiający       | „Wybrany: X”, ma pierwszeństwo przed regułą wyboru dawcy     | ID oferty |
| BIORĘ          | kurier            | Biorę odcinek z punktu A do B, odbiorę o godzinie T          | z punktu, do punktu, odbiór, ID rutyny |
| ODEBRANE       | kurier            | Odebrałem paczkę z punktu                                    | punkt, kod paczki |
| PRZEKAZANE     | kurier / dawca    | „Zostawiłem w punkcie X”                                     | punkt, kod paczki |
| DOSTARCZONE    | kurier            | Paczka dotarła. **Zamyka zgłoszenie**                        | punkt |
| ANULOWANE      | zamawiający       | Zgłoszenie anulowane. **Zamyka zgłoszenie**                  | powód |
| REZYGNACJA     | kurier / dawca    | „Nie dam rady”: cofa własne BIORĘ albo OFERTĘ                | ID cofanego zdarzenia |
| PUNKT_PUSTY    | kurier            | „Nikogo nie ma”: punkt traktujemy jako zamknięty             | punkt |

## Serwery (gdy wraca internet)

- Serwer to **tylko magazyn zdarzeń**, bez własnej logiki. Synchronizuje się
  tym samym sposobem co dwa urządzenia.
- Serwerów może być wiele, żaden nie jest główny. Synchronizują się między sobą.
- Awaria serwera niczego nie psuje: każde urządzenie ma pełną kopię danych.
- Na demo: 2 serwery na 2 laptopach, przycisk „internet wrócił” i wyłączenie
  jednego serwera na żywo.

## Struktura repozytorium

| Folder    | Co tam jest |
|-----------|-------------|
| `app/`    | Aplikacja Flutter. Opis szkieletu i pierwsze uruchomienie: [`app/README.md`](../app/README.md) |
| `server/` | Serwer w Dart (magazyn zdarzeń) |
| `map/`    | Prototyp mapy w przeglądarce: kontrakt danych GeoJSON, paleta, dane przykładowe. Wzór dla mapy we Flutterze. |
| `docs/`   | Dokumentacja |

## Przygotowanie komputera

1. **Flutter SDK.** `flutter doctor` ma nie pokazywać błędów dla „Windows”.
2. **Visual Studio** (nie VS Code) z obciążeniem „Programowanie aplikacji
   klasycznych w języku C++”. Bez tego aplikacja na Windows się nie zbuduje.
3. Włączona obsługa Windows we Flutterze: `flutter config --enable-windows-desktop`.
4. Na później (telefony): Android Studio z Android SDK.

## Do sprawdzenia w pierwszej godzinie

- **Mapa offline we `flutter_map` na Windows:** kafelki wektorowe (PMTiles)
  czy rastrowe (MBTiles). Szczegóły w `map/README.md`.
- **Wykrywanie laptopów w sieci lokalnej:** czy rozgłaszanie UDP przechodzi
  przez hotspot i zaporę Windows. Zapora zapyta o zgodę dla aplikacji: trzeba
  zezwolić w sieci **prywatnej**.
- **SQLite na Windows:** czy `sqflite_common_ffi` albo `drift` startuje
  bez dodatkowych plików.
- Na telefony (po demo): ile trwa nawiązanie połączenia w Nearby Connections.
