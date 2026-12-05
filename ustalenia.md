# Ustalenia projektowe (skrót)

Pomoc sąsiedzka w kryzysie, gdy nie działają służby ani internet. Ludzie przewożą rzeczy przy okazji swoich codziennych tras (rutyn). Wszystko działa peer to peer przez Bluetooth, bez serwera. Opis funkcji: `pomysl.txt`.

Założenia: system działa bez służb, bo te mają za dużo pracy, więc ludzie pomagają sobie sami. Wolontariuszy jest dużo i są uczciwi.

## Komunikacja: plotka zamiast sieci
- Bluetooth sięga ok. 10–50 m, więc ciągłej sieci przez miasto nie będzie. Dane jadą w telefonach ludzi (store-carry-forward: przechowaj, przewieź, przekaż dalej).
- Każdy telefon trzyma kopię wszystkich danych jako listę małych, niezmiennych **zdarzeń** (~200 B): RUTYNA, ZLECENIE, BIORĘ, ODEBRANE, PRZEKAZANE, DOSTARCZONE, ANULOWANE.
- Każde zdarzenie ma unikalne ID i datę ważności. Połączenie danych dwóch telefonów = suma obu zbiorów, nic się nie nadpisuje.
- Spotkanie dwóch telefonów:
  1. Każdy nadaje krótki skrót swojej bazy.
  2. Gdy skróty są takie same, telefony się nie łączą (oszczędność baterii).
  3. Gdy się różnią, wymieniają brakujące zdarzenia, pilne w pierwszej kolejności.
- Szacunek: rutyna ~50 B, 50 tys. wolontariuszy ≈ 2,5 MB. Przejście informacji przez Warszawę zajmie ok. 1–2 h przy wielu użytkownikach, a przy małej liczbie dużo dłużej.

## Trasa A → B
- Rutyny traktujemy jak rozkład jazdy: każda rutyna to kurs między **punktami przekazania** o danej godzinie.
- Algorytm: CSA (Connection Scan Algorithm), czyli najwcześniejsze dotarcie z przesiadkami. Wybieramy trasy z najmniejszą liczbą przesiadek.
- Paczkę można zostawić i odebrać w punkcie tylko wtedy, gdy trwa w nim czyjś dyżur.
- Pełna trasa służy tylko do szacunku czasu dostawy. Wiążący jest tylko najbliższy odcinek, a w każdym punkcie następny liczymy od nowa na świeższych danych.
- "Chcę od kogokolwiek" = najpierw znaleźć dawcę, potem zwykłe zlecenie A→B, gdzie A to punkt, do którego dawca sam doniósł rzecz.

## Punkty przekazania
- Stałe miejsca: parafie, domy kultury, sklepy, apteki, spółdzielnie mieszkaniowe, siedziby organizacji, harcówki. Właściciele zgadzają się na to przed kryzysem. Lista punktów jest wgrana do aplikacji wcześniej.
- Punkt = miejsce + grafik dyżurów wolontariuszy. Wolontariusz zapisuje się na zmianę w aplikacji, a grafik rozchodzi się przez Bluetooth. Punkt jest otwarty tylko wtedy, gdy ktoś ma aktywną zmianę.
- Telefon albo laptop dyżurnego (na agregacie lub powerbanku) rozsyła dane wszystkim, którzy przechodzą obok.
- Mieszkania prywatne jako punkty: poza MVP.
- Każda paczka ma kod napisany markerem (np. K7-B2). Bez kodów QR.

## Przekazanie paczki
- Kurier zostawia paczkę i klika "Zostawiłem w punkcie X". To jedno zdarzenie (PRZEKAZANE) rozchodzi się jak każde inne:
  - telefon zamawiającego pokazuje "Twoja paczka jest w X",
  - telefony kurierów same liczą następny odcinek z X; powiadomienie dostaje tylko pierwsza osoba z kolejki chętnych.
- Gdy w punkcie nikogo nie ma: telefon kuriera liczy najbliższy inny punkt na jego trasie i oznacza ten punkt jako zamknięty. Jeśli nie ma takiego punktu, kurier zabiera paczkę i przekazuje ją przy następnym przejeździe.

## "Chcę od kogokolwiek": wybór dawcy
1. Zgłoszenie "potrzebuję X" dostaje własne ID.
2. Dawcy wysyłają tylko ofertę: ilość, punkt, do którego sami doniosą rzecz, i termin, np. "2 paczki ryżu, punkt Parafia św. X, do dziś 18:00". Oferta nie szuka kuriera.
3. Każdy telefon sam liczy tę samą regułę, bez głosowania: po 30 min wygrywa dawca, którego punkt daje najszybszą trasę do celu, i który ma wolną ilość. Dawca przyjmuje najwyżej tyle zgłoszeń, ile ma sztuk. Zamawiający może wysłać "wybrany: X", co ma pierwszeństwo, ale nie cofa tego, co już fizycznie się stało.
4. Wybrany dawca sam zanosi rzecz do swojego punktu i klika "Zostawiłem w punkcie X". Od tej chwili to zwykły przewóz paczki z punktu do punktu.
5. Plan awaryjny:
   - jeśli do terminu dawcy (plus zapas) nie pojawi się "Zostawiłem w punkcie X", każdy telefon sam uznaje wybór za nieudany,
   - zgłoszenie wraca do stanu Otwarte i przechodzi do następnego dawcy z listy,
   - dawca może kliknąć "nie dam rady", co cofa zgłoszenie od razu.
6. Dalej działają punkty z dyżurami, więc tam zakładamy, że nic się nie sypie.

## Kolizje (dwie osoby biorą to samo zlecenie)
Bez serwera nie da się ich wykluczyć w 100%. Da się je za to ograniczyć, szybko wykryć i zmniejszyć ich koszt:
1. **Punkt wydaje paczkę tylko raz**, pierwszemu kurierowi, po kodzie paczki.
2. **Kolejka chętnych.** Każdy telefon sam liczy z tych samych danych, kto pasuje najlepiej. Osoba nr 1 ma okno czasowe. Gdy okno minie bez jej BIORĘ, telefon nr 2 sam uznaje, że teraz jego kolej.
3. **Reguła zwycięzcy.** Wygrywa wcześniejsza godzina odbioru, a przy remisie mniejsze ID. Przegrany widzi "nie jedź".
4. **Rezerwacja z terminem.** Gdy brak postępu, BIORĘ wygasa i zlecenie wraca do puli.
5. **Pilne celowo wiozą dwie osoby.**
6. **Nadmiar wraca do punktu** jako oferta dla kolejnej osoby.

## Powiadomienia bez spamu
- Wszystkie telefony wożą wszystkie dane po cichu.
- Powiadomienie dostaje tylko osoba wskazana na najbliższy odcinek.
- **Szafka:** lista rzeczy, które ktoś jest gotów oddać. "Chcę od kogokolwiek" trafia tylko do osób w pobliżu, które mają tę rzecz w szafce.

## Technologia
- Android + Google Nearby Connections (działa offline: Bluetooth i Wi-Fi Direct).
- Podpisy cyfrowe: poza MVP, bo zakładamy uczciwość. Każdy telefon ma losowe ID. Podpisy idą na slajd jako zabezpieczenie na przyszłość.
- iPhone działa tylko przy otwartej aplikacji. W tle Apple ogranicza Bluetooth. Na hackathon iPhone tylko jako plan rozwoju.

## Ryzyka
- **Tempo to godziny, nie minuty.** System służy potrzebom na dziś i jutro, nie zastępuje 112.
- **Instalacja w kryzysie.** Sklep z aplikacjami nie działa. Rozwiązania: aplikacja rozsyła się sama z telefonu na telefon i jest przydatna na co dzień.
- **Bateria:** skanowanie co kilkadziesiąt sekund, powerbanki w punktach przekazania.
- **Mapa:** mapa offline (OpenStreetMap, np. MapLibre) wgrana wcześniej, ok. 30–60 MB dla Warszawy. GPS działa bez internetu. Mapą zajmuje się osobna osoba w zespole.
- **Prywatność:** w danych tylko punkt przekazania najbliżej odbiorcy. Dokładny adres na kartce na paczce.
- **Leki na receptę od obcych** są ryzykowne. Leki tylko z apteki albo od rodziny.
- **Motywacja:** kurier nie zbacza z trasy, więc pomoc prawie nic go nie kosztuje. Nagrody tylko symboliczne, bez płacenia.

## Odrzucone
- Sieć na żywo jak w Bitchat: wymaga ciągłego łańcucha telefonów przez całe miasto.
- LoRa / Meshtastic: wymaga osobnego sprzętu (możliwe rozszerzenie).
- Blockchain, głosowanie, Raft: wymagają, by większość telefonów była osiągalna naraz.
- Potwierdzanie każdego kuriera przez zgłaszającego: za wolne.

## Zakres na hackathon
- Rutyny, punkty przekazania i zlecenie A→B.
- Wymiana danych przez Bluetooth między 3–4 Androidami.
- Wskazanie kuriera i rozstrzygnięcie konfliktu na żywo.
- Na slajdach: "od kogokolwiek", szafka, nagrody, symulator miasta.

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
