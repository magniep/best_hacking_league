# Ustalenia projektowe (skrót)

> Aktualny plan to [`finalny_plan.md`](robocze/finalny_plan.md): przy sprzecznościach wygrywa on.
> Ten plik jest skrótem ustaleń, poprawionym pod plan.

Pomoc sąsiedzka w kryzysie, gdy nie działają służby ani internet. **Na razie tylko leki, wydawane wyłącznie przez apteki**; inne produkty później. Ludzie przewożą paczki przy okazji swoich codziennych tras (rutyn). Wszystko działa peer to peer przez Bluetooth, bez serwera. Opis funkcji: `pomysl.txt`.

Założenia: system działa bez służb, bo te mają za dużo pracy, więc ludzie pomagają sobie sami. Wolontariuszy jest dużo i są uczciwi.

## Komunikacja: plotka zamiast sieci
- Bluetooth sięga ok. 10–50 m, więc ciągłej sieci przez miasto nie będzie. Dane jadą w telefonach ludzi (store-carry-forward: przechowaj, przewieź, przekaż dalej).
- Każdy telefon trzyma kopię wszystkich danych jako listę małych, niezmiennych **zdarzeń** (~200 B): RUTYNA, DYŻUR, ZLECENIE, GOTOWOŚĆ apteki (OFERTA), BIORĘ, ODEBRANE, PRZEKAZANE, DOSTARCZONE, ANULOWANE, REZYGNACJA, PUNKT_PUSTY (tabela z autorami: `docs/technologie.md`).
- Każde zdarzenie ma unikalne ID i datę ważności. Połączenie danych dwóch telefonów = suma obu zbiorów, nic się nie nadpisuje.
- Spotkanie dwóch telefonów:
  1. Każdy nadaje krótki skrót swojej bazy.
  2. Gdy skróty są takie same, telefony się nie łączą (oszczędność baterii).
  3. Gdy się różnią, wymieniają brakujące zdarzenia: zamknięcia i PRZEKAZANE najpierw, potem pilne.
- Szacunek: rutyna ~50 B, 50 tys. wolontariuszy ≈ 2,5 MB. Przejście informacji przez Warszawę zajmie ok. 1–2 h przy wielu użytkownikach, a przy małej liczbie dużo dłużej.

## Trasa A → B
- Rutyny traktujemy jak rozkład jazdy: każda rutyna to kurs między **punktami przekazania** o danej godzinie.
- Algorytm: CSA (Connection Scan Algorithm), czyli najwcześniejsze dotarcie z przesiadkami. Wybieramy trasy z najmniejszą liczbą przesiadek.
- Paczkę można zostawić i odebrać w punkcie tylko wtedy, gdy trwa w nim czyjś dyżur.
- Pełna trasa służy tylko do szacunku czasu dostawy. Wiążący jest tylko najbliższy odcinek, a w każdym punkcie następny liczymy od nowa na świeższych danych.
- Każdy odcinek ma kuriera **głównego** (pierwszy kurs najlepszej trasy) i **rezerwowego** (pierwszy kurs trasy bez głównego). Każdy telefon liczy ich sam z tych samych reguł.
- Kurierzy dalszych odcinków dostają niewiążącą **zapowiedź** („prawdopodobnie o 16:00 w P03 będzie paczka, zajrzyj”) na 24 h przed kursem.

## Punkty przekazania
- Stałe miejsca: parafie, domy kultury, sklepy, apteki, spółdzielnie mieszkaniowe, siedziby organizacji, harcówki. Właściciele zgadzają się na to przed kryzysem. Lista punktów jest wgrana do aplikacji wcześniej.
- Punkt = miejsce + grafik dyżurów wolontariuszy. Wolontariusz zapisuje się na zmianę w aplikacji, a grafik rozchodzi się przez Bluetooth. Punkt jest otwarty tylko wtedy, gdy ktoś ma aktywną zmianę.
- Telefon albo laptop dyżurnego (na agregacie lub powerbanku) rozsyła dane wszystkim, którzy przechodzą obok.
- Mieszkania prywatne jako punkty: poza MVP.
- Każda paczka ma kod napisany markerem: kod apteki i 3 znaki (np. P10-K7B). Bez kodów QR.

## Przekazanie paczki: dyżurny jest jedynym świadkiem
- Ruch paczki zapisuje tylko dyżurny punktu:
  - **PRZEKAZANE**: przyjął paczkę do punktu (w aptece: farmaceuta nadał),
  - **ODEBRANE**: wydał ją kurierowi danego kursu (po kodzie paczki),
  - **DOSTARCZONE**: wydał ją zgłaszającemu w punkcie docelowym na **4-cyfrowe hasło odbioru**.
- Kurier zapisuje tylko BIORĘ („zabiorę tym kursem”), „Nie dam rady” (REZYGNACJA) i „Nikogo nie ma w punkcie” (PUNKT_PUSTY).
- Zgłaszający widzi każdy etap z godziną na osi czasu: „Nadane w aptece X”, „W drodze (X → Y)”, „Gotowe do odbioru w P04”.
- Paczka nie jedzie pod drzwi: zgłaszający (albo sąsiad) odbiera ją w punkcie przy domu. Gdy odbiorca nie może wyjść, dyżurny szuka kogoś z jego klatki.

## Wybór apteki: GOTOWOŚĆ, wygrywa najbliższa
1. Apteka raz wpisuje inwentarz w aplikacji. Inwentarz nie krąży po sieci.
2. Aplikacja apteki **sama** wysyła GOTOWOŚĆ do zgłoszenia, gdy apteka ma dyżur, lek w tej dawce w dostępnej ilości (stan − rezerwacje) i trasę do punktu docelowego.
3. Pierwszeństwo ma apteka najbliżej punktu docelowego (linia prosta). Każda czeka `min(1 h, 5 min × km)`; dalsza co najmniej 15 min dłużej niż bliższa.
4. Po swoim terminie farmaceuta dostaje „Spakuj”, nadaje paczkę (PRZEKAZANE) albo klika „Nie mam” i przejmuje następna apteka.
5. Apteka, która zobaczy cudze PRZEKAZANE, wycofuje się sama; jeśli zdążyła dostać „Spakuj”, farmaceuta widzi „Nie wysyłaj, odłóż na półkę”.
6. Po 1 h bez żadnej GOTOWOŚCI zgłaszający dostaje szczery komunikat z najbliższą apteką i numerem 112.

Prywatni dawcy, „chcę od kogokolwiek” i szafka: poza zakresem (leki tylko z aptek).

## Kolizje (dwie osoby chcą wziąć tę samą paczkę)
Bez serwera nie da się ich wykluczyć w 100%. Da się je ograniczyć i zmniejszyć ich koszt:
1. **Punkt wydaje paczkę tylko raz**, temu, kto pierwszy przyjdzie po nią z właściwym kursem; dyżurny zapisuje ODEBRANE z ID kursu.
2. **Główny i rezerwowy.** Rezerwowy przychodzi, jeśli i tak tam będzie; gdy główny nie przyjdzie, paczkę bierze rezerwowy, bez telefonów i dyspozytora.
3. Kurier, któremu paczki już nie wydano, widzi „Nie jedź: paczkę wziął inny kurier”.
4. Gdy minie „odjazd + 30 min” bez odbioru, kurs wypada z obliczeń i telefony same wyznaczają nowego głównego i rezerwowego.
5. **Dwie apteki nadały to samo** (nie dowiedziały się o sobie na czas): nadmiarowa paczka zostaje w punkcie jako zapas.

## Powiadomienia bez spamu
- Wszystkie telefony wożą wszystkie dane po cichu.
- Powiadomienie dostaje tylko osoba wskazana na najbliższy odcinek.
- Farmaceuta widzi tylko „Spakuj” i „Nie wysyłaj”, nie każde zgłoszenie.

## Technologia
- **Flutter** (Dart). Na demo laptopy z Linuksem.
- Wymiana przez **Bluetooth RFCOMM**: aplikacja uruchamia w tle skrypt w Pythonie (`app/pomost/pomost_bluetooth.py`). Tylko Linux; zapasowo TCP w sieci lokalnej. Docelowo na telefonach: Google Nearby Connections (Bluetooth i Wi-Fi Direct).
- Dane na demo w pamięci programu (bez SQLite).
- Podpisy cyfrowe: poza MVP, bo zakładamy uczciwość. Każde urządzenie ma losowe ID. Na slajd: certyfikat dyżurnego podpisany przez koordynatora punktu.
- iPhone działa tylko przy otwartej aplikacji. W tle Apple ogranicza Bluetooth. Na hackathon iPhone tylko jako plan rozwoju.

## Ryzyka
- **Tempo to godziny, nie minuty.** System służy potrzebom na dziś i jutro, nie zastępuje 112.
- **Instalacja w kryzysie.** Sklep z aplikacjami nie działa. Rozwiązania: aplikacja rozsyła się sama z telefonu na telefon i jest przydatna na co dzień.
- **Bateria:** skanowanie co kilkadziesiąt sekund, powerbanki w punktach przekazania.
- **Mapa:** mapa offline (OpenStreetMap, np. MapLibre) wgrana wcześniej, ok. 30–60 MB dla Warszawy. GPS działa bez internetu. Mapą zajmuje się osobna osoba w zespole.
- **Prywatność:** w danych tylko punkt docelowy i okolica domu (do budynku). Adresu nie zapisujemy, hasło odbioru tylko jako skrót.
- **Leki tylko z aptek**: nie rozdajemy leków, tylko je rozwozimy. Leków kontrolowanych nie ma na liście.
- **Motywacja:** kurier nie zbacza z trasy, więc pomoc prawie nic go nie kosztuje. Nagrody tylko symboliczne, bez płacenia.

## Odrzucone
- Sieć na żywo jak w Bitchat: wymaga ciągłego łańcucha telefonów przez całe miasto.
- LoRa / Meshtastic: wymaga osobnego sprzętu (możliwe rozszerzenie).
- Blockchain, głosowanie, Raft: wymagają, by większość telefonów była osiągalna naraz.
- Potwierdzanie każdego kuriera przez zgłaszającego: za wolne.

## Zakres na hackathon
Według `finalny_plan.md`, rozdział 8: wybór apteki, sztafeta z głównym i rezerwowym kurierem, dyżurny przyjmuje, wydaje i oddaje paczkę na hasło, oś czasu, wymiana przez Bluetooth między 3 laptopami w łańcuchu A–B–C. Na slajdach: inne produkty, podpisy, telefony, serwer.

## Do omówienia (z zewnętrznej propozycji)
- SQLite w telefonie + wymiana "plotką".
- Przycisk "Synchronizuj teraz" (krótkie intensywne szukanie sąsiadów, np. w sklepie).
- Zgłoszenie w 3 polach: kategoria, nazwa, cel + czas ważności.
- Bateria: nadawanie cały czas, skanowanie co 10–30 s (nie "2 s co kilka minut").
- Zasięg zgłoszenia: limit odległości od celu rosnący z czasem zamiast limitu przeskoków.
- Do sprawdzenia w 1. godzinie: ile trwa nawiązanie połączenia w Nearby Connections. Plan B: najważniejsze dane w samym sygnale Bluetooth, bez łączenia.

## Otwarte decyzje
- Czy dodać opcjonalny przekaźnik w sieci, gdy internet wraca?
- "Wolontariusz do paczkomatu": co to znaczy?
