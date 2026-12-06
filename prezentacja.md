# Pomoc sąsiedzka: leki w kryzysie bez internetu

## Problem

Powódź, blackout, zima stulecia: nie działa internet, służby są przeciążone.
**Leki w kryzysie są, brakuje ich rozwiezienia** i nie wiadomo, kto ich potrzebuje.
Walencja 2024: lekarze-wolontariusze mieli dość insulin i heparyn, ale nie mieli jak
ich rozdać. Po huraganie Helene (USA 2024) wolontariusze pukali do każdych drzwi.

## Rozwiązanie

Aplikacja, która rozwozi leki z aptek **rękami ludzi, którzy i tak tamtędy jeżdżą**:
- **sztafeta** przez stałe **punkty przekazania** (parafie, domy kultury, apteki)
  z dyżurami wolontariuszy,
- **bez serwera i bez internetu**: dane jadą w urządzeniach ludzi i wymieniają się
  przez Bluetooth przy spotkaniu (store-carry-forward, jak DakNet).

## Jak to działa

| Kto | Co robi w aplikacji |
|---|---|
| Zgłaszający (sam chory albo sąsiad w jego imieniu) | wybiera lek, dawkę i punkt przy domu, dostaje 4-cyfrowe hasło odbioru |
| Apteka | raz wpisuje inwentarz; aplikacja **sama** zgłasza gotowość, farmaceuta widzi tylko „Spakuj” |
| Kurier | wpisuje swoją stałą trasę (rutynę), dostaje „Zabierzesz paczkę?”: „Biorę” / „Nie dam rady” |
| Dyżurny punktu | przyjmuje paczkę, wydaje ją kurierowi albo, na hasło, zgłaszającemu |

1. **Wybór apteki bez dyspozytora.** Gotowe apteki czekają tym dłużej, im są dalej
   (5 min na km, najwyżej 1 h). Wygrywa najbliższa, pozostałe wycofują się same.
2. **Trasa z przesiadkami.** Planer (algorytm CSA, jak w rozkładach jazdy) układa drogę
   z odcinków różnych kurierów, tylko przez punkty, w których akurat trwa dyżur.
3. **Główny i rezerwowy kurier na każdy odcinek.** Gdy główny nie przyjdzie, paczkę
   bierze rezerwowy, bez telefonów i bez dyspozytora. Każde urządzenie liczy to samo
   z tych samych danych.
4. **Dyżurny jest jedynym świadkiem ruchu paczki.** Punkt wydaje paczkę raz, po kodzie,
   więc nie ma dubli. Zgłaszający widzi oś czasu z godzinami: nadane → w drodze →
   gotowe do odbioru → odebrane.

## Dwie przewagi nad kartką na tablicy (pokazane w demo)

1. **Lek z apteki po drugiej stronie miasta** dociera przez 2–3 przesiadki ludzi,
   którzy i tak tam jeżdżą.
2. **Brak dublowania:** aplikacje aptek same ustalają, która nadaje, a punkt wydaje
   paczkę raz.

## Demo (3 laptopy, Bluetooth, Wi-Fi wyłączone)

Sąsiad zgłasza Letrox 75 dla sąsiadki z Żoliborza → dwie apteki zgłaszają gotowość,
nadaje bliższa (Grochów), dalsza wycofuje się sama → kurier główny nie przychodzi,
paczkę bierze rezerwowy → przesiadki przez dwa punkty → odbiór na hasło. Drugie
zgłoszenie bez trasy dostaje szczery komunikat „brak trasy”.

## Uczciwie

- **To godziny, czasem dni, a nie minuty.** Aplikacja nie zastępuje 112 i mówi to wprost:
  gdy brak apteki albo trasy, wskazuje najbliższą aptekę i numer 112.
- **Leki tylko z aptek**, bez leków kontrolowanych: „Nie rozdajemy leków, tylko je
  rozwozimy”.
- **Prywatność:** bez nazwisk i adresów (tylko punkt przy domu), hasło odbioru tylko
  jako skrót, dane same wygasają.
- **Bez serwera nie wykluczymy wszystkich kolizji.** Najgorszy przypadek to pusty przejazd
  albo nadmiarowa paczka zostawiona jako zapas, nigdy pacjent bez leku.
- **Prototyp nie jest odporny na złośliwych użytkowników.** Zakładamy uczciwość; projekt
  zabezpieczeń jest niżej, w potencjale rozwoju.

## Technologia

Flutter (Dart). Dane to niezmienne zdarzenia: połączenie danych dwóch urządzeń to suma
zbiorów, nic się nie nadpisuje. Wymiana: porównanie skrótu bazy, a gdy się różni, tylko
brakujące zdarzenia, najważniejsze pierwsze. Bluetooth RFCOMM na Linuksie; cała logika
to czyste funkcje z testami.

**Laptopy to tylko demo, telefony to nie problem.** Ten sam kod Flutter działa na Androidzie:
logika, dane i ekrany zostają bez zmian. Wymiana danych jest schowana za jednym interfejsem
(`Transport`), więc na telefonie podmieniamy tylko warstwę przesyłania: zamiast pomostu
Bluetooth na Linuksie wchodzi Google Nearby Connections. Laptopy wybraliśmy, bo są pewniejsze
na scenie.

## Potencjał rozwoju

- **Inne produkty:** woda, jedzenie, rzeczy dla dzieci. Ta sama sztafeta, inne źródło
  (magazyn pomocy zamiast apteki).
- **Telefony:** Android przez Google Nearby Connections (Bluetooth + Wi-Fi Direct).
  Logika i protokół zostają te same, zmienia się tylko transport.
- **Android i iPhone razem:** własna, uniwersalna warstwa Bluetooth Low Energy, żeby telefony
  obu systemów wymieniały się danymi bezpośrednio. Uczciwie: iPhone w tle ogranicza Bluetooth,
  więc tam wymiana działa głównie przy otwartej aplikacji.
- **Gdy wraca internet:** serwer jest zwykłym partnerem wymiany, bez własnej logiki;
  wiele serwerów synchronizuje się między sobą.
- **Bezpieczeństwo:** koordynator punktu podpisuje dyżurnemu certyfikat na zmianę;
  szyfrowanie danych odbiorcy, zgodność z RODO.
- **Wdrożenie przed kryzysem:** sieć punktów (parafie, domy kultury, apteki), import
  inwentarza z systemu aptecznego, mapa offline, aplikacja przydatna też na co dzień.
- **Nie tylko kryzys:** ta sama sieć może służyć zwykłej pomocy sąsiedzkiej
  dla starszych i chorych, na co dzień.

## Najczęstsze pytania (krótko)

- **„Kto zainstaluje aplikację w kryzysie?”** Odbiorca nie musi jej mieć: zgłasza sąsiad
  albo dyżurny. Kurierzy i dyżurni instalują ją w punkcie z laptopa, po lokalnym Wi-Fi.
- **„Czemu nie sieć mesh?”** Mesh na żywo wymaga ciągłego łańcucha telefonów przez całe
  miasto. My przenosimy dane razem z ludźmi.
- **„Dlaczego ktoś miałby to robić za darmo?”** Kurier nie zbacza z trasy. W katastrofach
  chętnych nie brakuje, brakuje koordynacji.
- **„A babcia, która nie wyjdzie z domu?”** Ostatnie metry robi sąsiad z klatki, a dyżurny
  widzi flagę „nie może wyjść”. To najsłabsza ścieżka i mówimy to wprost.
