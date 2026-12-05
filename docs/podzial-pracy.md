# Podział pracy na 4 osoby

Podział według warstw z [`technologie.md`](technologie.md). Każda osoba ma swój
folder w kodzie, a styk z innymi to kilka interfejsów ustalonych z góry. Do czasu
integracji każdy pracuje na atrapach, więc nikt nie czeka na nikogo.

## Najpierw razem (ok. 45 min, przed rozejściem się)

Bez tego praca równoległa rozjedzie się przy łączeniu.

1. **Szkielet projektu Flutter.** Zakłada go jedna osoba i wypycha do repo.
   Foldery: `lib/komunikacja`, `lib/dane`, `lib/logika`, `lib/ui`, `lib/mapa`.
   Zarządzanie stanem: najprostsze, czyli `provider` + `ChangeNotifier`.
2. **Model zdarzenia.** Klasa `Zdarzenie` i **dokładne pola `tresc` dla każdego
   typu**: RUTYNA, ZLECENIE, BIORĘ, ODEBRANE, PRZEKAZANE, DOSTARCZONE, ANULOWANE,
   a do tego DYŻUR i OFERTA. To najważniejszy kontrakt w całym projekcie.
3. **Interfejsy między warstwami:**
   ```dart
   abstract class Transport {                // osoba 1 → osoba 2
     Stream<List<Zdarzenie>> get odebrane;
     Future<void> synchronizuj(MagazynZdarzen magazyn);
   }

   abstract class MagazynZdarzen {           // osoba 2 → wszyscy
     Future<void> dodaj(Zdarzenie z);
     Future<List<Zdarzenie>> wszystkie();
     String skrot();
     Stream<void> get zmiany;
   }

   abstract class Planer {                   // osoba 4 → osoba 2
     PlanTrasy? zaplanuj(String zPunktu, String doPunktu, DateTime od,
                         List<Rutyna> rutyny, List<Dyzur> dyzury);
   }
   ```
4. **Wspólne dane do demo:** 10 punktów (już są w
   [`map/data/przyklad.geojson`](../map/data/przyklad.geojson)) i rutyny 5–6
   fikcyjnych osób, np. „Anna, Wierzbno → Plac Zbawiciela, pon–pt 12:15”.

---

## Osoba 1: Komunikacja i serwery

Foldery: `lib/komunikacja`, `server/`.

- **Protokół wymiany:** skrót bazy → listy ID → brakujące zdarzenia,
  zamknięcia (DOSTARCZONE, ANULOWANE) najpierw.
- **`LanTransport`:** wykrywanie laptopów w sieci lokalnej (UDP) i wymiana (TCP),
  plus przycisk **„laptopy są blisko”**, który udaje spotkanie.
- **`FakeTransport`:** dwa magazyny w jednym procesie, żeby reszta mogła
  testować bez sieci.
- **Serwer w Dart:** czysty magazyn zdarzeń, ta sama wymiana, synchronizacja
  serwer–serwer, przycisk „internet wrócił”.
- **Na atrapie:** prosty magazyn w pamięci zamiast SQLite od osoby 2.
- **Gotowe, gdy:** dwa laptopy po kliknięciu „są blisko” mają identyczne bazy,
  a po wyłączeniu jednego serwera drugi dalej działa.
- **Ryzyko na 1. godzinę:** zapora Windows i hotspot (czy UDP przechodzi).

## Osoba 2: Dane i reguły

Foldery: `lib/dane`, `lib/logika`. Serce aplikacji.

- **SQLite:** tabela zdarzeń (`drift` albo `sqflite_common_ffi`), usuwanie
  przeterminowanych zdarzeń.
- **Stan liczony ze zdarzeń:**
  - status zgłoszenia: Otwarte → Przyjęte → W punkcie X → Kurier wziął → Gotowe,
  - etapy osi czasu z godziną („stan na 14:05”),
  - **otwarty / zamknięty punkt** z grafiku dyżurów i zgłoszeń „nikogo nie ma”.
- **Reguły bez serwera:** kolejka chętnych z oknem czasowym, reguła zwycięzcy
  (wcześniejszy odbiór, potem mniejsze ID), wygasanie BIORĘ, wybór dawcy po 30 min.
- **Kogo powiadomić:** tylko osobę wskazaną na najbliższy odcinek.
- **Na atrapie:** `Planer`, który zwraca prostą trasę bez przesiadek.
- **Gotowe, gdy:** testy jednostkowe pokazują, że dwa urządzenia z tymi samymi
  zdarzeniami liczą ten sam stan, a konflikt dwóch BIORĘ rozstrzyga się tak samo
  na obu.

## Osoba 3: Ekrany

Folder: `lib/ui`.

- **Zgłoszenie w 3 krokach:** duże przyciski kategorii, nazwa, cel (tu wpinamy
  mapę albo listę od osoby 4), ważność 48 h.
- **Oś czasu zamawiającego:** etapy z godzinami, szacowany czas dostawy.
- **Ekran kuriera:** „Twój odcinek: weź K7-B2 z punktu X”, przyciski **Biorę**,
  **Zostawiłem w punkcie Y**, **Nikogo nie ma**, oraz „nie jedź” dla przegranego
  konfliktu.
- **Moja rutyna i mój dyżur:** formularze zapisu.
- **Pasek synchronizacji:** „Synchronizuj teraz”, „laptopy są blisko”, liczba
  zdarzeń, czas ostatniej synchronizacji.
- **Wygląd pod kryterium jury:** wysoki kontrast, duże elementy, minimum kliknięć.
- **Na atrapie:** stan z ręcznie wpisanych zdarzeń.
- **Gotowe, gdy:** cały przepływ da się przeklikać na atrapie, od zgłoszenia do
  „Gotowe do odbioru”.

## Osoba 4: Mapa i trasy

Foldery: `lib/mapa`, `lib/logika/planer`. Wszystko, co geograficzne.

- **Widget `MapaPunktow`:** zielone i szare punkty, panel z **„Wybierz ten
  punkt”**, lista najbliższych, ręczne „Jestem tutaj”. Szczegóły:
  [`map/README.md`](../map/README.md).
- **Podkład offline:** PMTiles, a jako plan B własny podkład z OSM.
- **Planer CSA:** najwcześniejsze dotarcie z przesiadkami w punktach, tylko gdy
  punkt jest otwarty, z preferencją mniejszej liczby przesiadek. Czysta funkcja
  bez interfejsu, łatwa do testowania.
- **Prawdziwa lista punktów** w Warszawie.
- **Gotowe, gdy:** mapa działa bez internetu, a CSA dla danych demo znajduje
  trasę z przesiadką.

---

## Harmonogram

| Kiedy                | Co |
|----------------------|----|
| Teraz + 45 min       | Kontrakty i szkielet (razem) |
| Do ok. 6:00          | Każdy kończy swoją część na atrapach. Częste commity, każdy na swojej gałęzi |
| 6:00–9:00            | **Integracja:** podmiana atrap na prawdziwe części, łączenie gałęzi do `main` |
| 9:00–11:00           | **Próba scenariusza demo** na 2–3 laptopach, poprawki, **nagranie demo jako plan B** |
| Do 11:45 (niedziela) | Prezentacja **wysłana mailem** (wymóg regulaminu), dokumentacja w `docs/` |

**Prezentację i dokumentację** bierze osoba, która pierwsza skończy swoją część,
najpewniej osoba 4, bo jej część najmniej zależy od innych. Każdy dopisuje 2–3
zdania o swojej części do `docs/`.

## Scenariusz demo, czyli cel integracji

1. Laptop A: zgłoszenie „Insulina” do punktu na Żoliborzu.
2. „Laptopy są blisko”: laptop B dostaje zgłoszenie i powiadomienie „to jest na
   Twojej trasie”.
3. Laptopy B i C klikają „Biorę” → konflikt → C widzi „nie jedź”.
4. B: „Zostawiłem w punkcie” → oś czasu na laptopie A się aktualizuje.
5. „Internet wrócił” → 2 serwery, jeden wyłączony na żywo, a wszystko dalej działa.
