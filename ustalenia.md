# Ustalenia projektowe (skrót)

Pomoc sąsiedzka w kryzysie, gdy nie działają służby ani internet. Ludzie przewożą rzeczy przy okazji swoich codziennych tras (rutyn). Wszystko działa peer to peer przez Bluetooth, bez serwera. Opis funkcji: `pomysl.txt`.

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
- Punkt przekazania to apteka, sklep, schron albo prywatne mieszkanie z godzinami otwarcia i limitem paczek. Paczkę można zostawić i odebrać tylko w godzinach otwarcia.
- Pełna trasa służy tylko do szacunku czasu dostawy. Wiążący jest tylko najbliższy odcinek, a w każdym punkcie następny liczymy od nowa na świeższych danych.
- "Chcę od kogokolwiek" = najpierw znaleźć dawcę, potem zwykłe zlecenie A→B, gdzie A to dom dawcy.

## Kolizje (dwie osoby biorą to samo zlecenie)
Bez serwera nie da się ich wykluczyć w 100%. Da się je za to ograniczyć, szybko wykryć i zmniejszyć ich koszt:
1. **Wydający działa jak punkt przekazania.** Dawca, rodzina albo punkt wydaje paczkę tylko raz, pierwszemu kurierowi z kodem zlecenia.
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
- iPhone działa tylko przy otwartej aplikacji. W tle Apple ogranicza Bluetooth. Na hackathon iPhone tylko jako plan rozwoju.

## Ryzyka
- **Tempo to godziny, nie minuty.** System służy potrzebom na dziś i jutro, nie zastępuje 112.
- **Instalacja w kryzysie.** Sklep z aplikacjami nie działa. Rozwiązania: aplikacja rozsyła się sama z telefonu na telefon i jest przydatna na co dzień.
- **Bateria:** skanowanie co kilkadziesiąt sekund, powerbanki w punktach przekazania.
- **Mapa:** mapa offline (OpenStreetMap) wgrana wcześniej. GPS działa bez internetu.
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

## Otwarte decyzje
- Czy dodać opcjonalny przekaźnik w sieci, gdy internet wraca?
- "Wolontariusz do paczkomatu": co to znaczy?
