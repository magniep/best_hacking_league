# Ustalenia projektowe (skrót)

Pomoc sąsiedzka w kryzysie, gdy nie działają służby ani internet. Ludzie przewożą rzeczy przy okazji swoich codziennych tras (rutyn). Wszystko działa peer to peer przez Bluetooth, bez serwera. Opis funkcji: `pomysl.txt`.

Założenia: system działa bez służb, bo te mają za dużo pracy, więc ludzie pomagają sobie sami. Wolontariuszy jest dużo i są uczciwi. Rutyn jest dużo (na tym system stoi), a ludzie się przemieszczają, więc zgłoszenia wychodzą z mieszkań.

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
- Rutyny jednorazowe (kryzysowe): w blackoucie zwykłe dojazdy do pracy znikają, więc można jednym kliknięciem dodać kurs tylko na dany dzień, np. "jutro idę po wodę do punktu X", "jadę na dyżur do szpitala".
- Algorytm: CSA (Connection Scan Algorithm), czyli najwcześniejsze dotarcie z przesiadkami. Wybieramy trasy z najmniejszą liczbą przesiadek.
- Paczkę można zostawić i odebrać w punkcie tylko wtedy, gdy trwa w nim czyjś dyżur.
- Ostatni odcinek: z punktu najbliżej odbiorcy do jego domu. Dostarcza kurier, którego rutyna przechodzi obok.
- Pełna trasa służy tylko do szacunku czasu dostawy. Wiążący jest tylko najbliższy odcinek, a w każdym punkcie następny liczymy od nowa na świeższych danych.
- "Chcę od kogokolwiek" = najpierw znaleźć dawcę, potem zwykłe zlecenie A→B, gdzie A to punkt, do którego dawca sam doniósł rzecz.

## Zgłoszenie (3 kroki)
1. Kategoria z dużych przycisków: leki, woda, jedzenie, dziecko, inne.
2. Nazwa i dawka, np. "Letrox 75, 1 opakowanie".
3. Adres domu (dostawa zawsze do domu: odbiorcy to ludzie chorzy albo bardzo przestraszeni, którzy nie mogą wyjść).
Czas ważności: domyślnie 48 h, można zmienić.

## Punkty przekazania
- Stałe miejsca: parafie, domy kultury, sklepy, apteki, spółdzielnie mieszkaniowe, siedziby organizacji, harcówki. Właściciele zgadzają się na to przed kryzysem. Lista punktów jest wgrana do aplikacji wcześniej.
- Punkt = miejsce + grafik dyżurów wolontariuszy (wolontariusz obsługuje punkt na swojej zmianie). Wolontariusz zapisuje się na zmianę w aplikacji, a grafik rozchodzi się przez Bluetooth. Punkt jest otwarty tylko wtedy, gdy ktoś ma aktywną zmianę.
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
2. Dawcy wysyłają tylko ofertę: nazwa (przy lekach z dawką), ilość, punkt, do którego sami doniosą rzecz, i termin, np. "Letrox 75, 2 opakowania, punkt Parafia św. X, do dziś 18:00". Oferta nie szuka kuriera.
3. Każdy telefon sam liczy tę samą regułę, bez głosowania: po 30 min wygrywa dawca, którego punkt daje najszybszą trasę do celu, i który ma wolną ilość. Dawca przyjmuje najwyżej tyle zgłoszeń, ile ma sztuk. Zamawiający może wysłać "wybrany: X", co ma pierwszeństwo, ale nie cofa tego, co już fizycznie się stało.
4. Wybrany dawca sam zanosi rzecz do swojego punktu i klika "Zostawiłem w punkcie X". Od tej chwili to zwykły przewóz paczki z punktu do punktu.
5. Plan awaryjny:
   - jeśli do terminu dawcy (plus zapas) nie pojawi się "Zostawiłem w punkcie X", każdy telefon sam uznaje wybór za nieudany,
   - zgłoszenie wraca do stanu Otwarte i przechodzi do następnego dawcy z listy,
   - dawca może kliknąć "nie dam rady", co cofa zgłoszenie od razu.
6. Dalej działają punkty z dyżurami, więc tam zakładamy, że nic się nie sypie.

## Statusy dla zamawiającego
- Oś czasu z etapami: Przyjęte przez dawcę → Zostawione w punkcie X → Kurier wziął → W punkcie Y → Dostarczone do domu.
- Każdy etap pokazuje godzinę, kiedy się wydarzył ("stan na 14:05"), bo informacja dochodzi z opóźnieniem.
- Szacowany czas dostawy z planu trasy.
- Powiadomienie na telefonie zamawiającego, gdy dojdzie nowy etap.
- Bez śledzenia kuriera na żywo, płatności i czatu.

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
- Demo: 2 laptopy z Linuksem, prawdziwy Bluetooth (test Anny: Python + RFCOMM między dwoma ThinkPadami).
- Język i biblioteki jeszcze otwarte (Flutter albo Python), da się dostosować później.
- Flutter (jeśli wybrany): ten sam kod na laptopie (demo) i później na Androidzie.
- Komunikacja schowana za jedną warstwą (propozycja):
  - na laptopach: sieć lokalna bez internetu (np. hotspot) + przycisk "laptopy są blisko", który udaje spotkanie przez Bluetooth,
  - na telefonach: Google Nearby Connections (działa offline: Bluetooth i Wi-Fi Direct).
- Mapa na laptopach: `flutter_map` z mapą offline (MapLibre we Flutterze nie działa na komputerze).
- Baza: jedna tabela zdarzeń w SQLite: ID (UUID), typ, ID zgłoszenia, treść, data utworzenia, data ważności, priorytet.
- Wymiana: skrót bazy → jeśli różny, pełne listy ID → brakujące zdarzenia, zamknięcia pierwsze. Przeterminowane zdarzenia telefon sam usuwa.
- Bateria: nadawanie "jestem tu" cały czas (tanie), nasłuch w impulsach (np. 5 s co 30 s).
- Przycisk "Synchronizuj teraz": ciągły nasłuch przez ok. minutę, np. po wejściu do sklepu albo punktu.
- Tryb ciągły (stały nasłuch) dla dyżurnych w punktach, którzy mają ładowarkę i chcą pomagać.
- Podpisy cyfrowe: poza MVP, bo zakładamy uczciwość. Każdy telefon ma losowe ID. Podpisy idą na slajd jako zabezpieczenie na przyszłość.
- iPhone działa tylko przy otwartej aplikacji. W tle Apple ogranicza Bluetooth. Na hackathon iPhone tylko jako plan rozwoju.

## Gdy wraca internet
- Telefon z internetem synchronizuje się z serwerem tym samym sposobem co z innym telefonem: skrót → listy ID → brakujące zdarzenia.
- Serwer to tylko magazyn zdarzeń, bez własnej logiki. Reguły (kolejka chętnych, zamknięcia, kolizje) działają tak samo.
- Wymiana przez Bluetooth działa dalej równolegle, bo część ludzi nadal jest bez sieci. Telefony, które dostały dane z serwera, wiozą je do nich.
- Serwerów może być wiele i żaden nie jest główny. Serwery synchronizują się między sobą tak samo jak telefony. Telefon ma listę serwerów i łączy się z dowolnym działającym.
- Gdzie stoją serwery:
  - chmura poza strefą klęski (inne miasta, kraje), dostępna, gdy wróci choć trochę łącza,
  - punkty ze Starlinkiem (jak ukraińskie Punkty Niezłomności),
  - urządzenie w punkcie bez internetu (laptop, stary telefon z hotspotem, Raspberry Pi): rozsyła własne Wi-Fi i ludzie w promieniu kilkudziesięciu metrów synchronizują się z nim od razu.
- Jedno urządzenie na punkt wystarczy. Dane to kilka MB, serwer kilkadziesiąt MB RAM. Ograniczeniem jest prąd (powerbank, agregat), nie pamięć.
- Awaria serwera niczego nie psuje: każdy telefon ma pełną kopię danych, a przy braku serwerów zostaje Bluetooth.
- Na demo: 2 serwery na 2 laptopach, przycisk "internet wrócił", wyłączenie jednego serwera na żywo.

## Ryzyka
- **Tempo to godziny, nie minuty.** System służy potrzebom na dziś i jutro, nie zastępuje 112.
- **Instalacja w kryzysie.** Sklep z aplikacjami nie działa. Rozwiązania: aplikacja rozsyła się sama z telefonu na telefon i jest przydatna na co dzień.
- **Bateria:** skanowanie co kilkadziesiąt sekund, powerbanki w punktach przekazania.
- **Mapa:** mapa offline (OpenStreetMap) wgrana wcześniej, ok. 30–60 MB dla Warszawy. GPS działa bez internetu. Mapą zajmuje się osobna osoba w zespole.
- **Prywatność:** adres jest w danych (zakładamy uczciwość), ale aplikacja pokazuje go tylko kurierowi ostatniego odcinka.
- **Leki od innych ludzi:** dozwolone. Zakładamy, że zamawiający wie, czego potrzebuje i jak to brać. Zgłoszenie i oferta zawsze podają nazwę i dawkę (np. Letrox 75).
- **Rutyny w blackoucie się sypią** (zamknięte biura i szkoły, stojące tramwaje, stacje paliw bez prądu). Odpowiedź: rutyny jednorazowe.
- **Wrażliwe dane w każdym telefonie:** adres + nazwa leku to dane o zdrowiu (RODO). Złodziej z aplikacją widzi, kto jest chory i sam w domu oraz gdzie leżą leki. Odpowiedź: szyfrowanie adresu (plany rozwoju).
- **Zalew fałszywych zgłoszeń** z jednego zepsutego albo złośliwego urządzenia. Odpowiedź: limit zgłoszeń na urządzenie (niżej).
- **Start od zera:** nikt nie instaluje aplikacji kryzysowej przed kryzysem. Jury zapyta, skąd będą ludzie.
- **Motywacja:** kurier nie zbacza z trasy, więc pomoc prawie nic go nie kosztuje. Nagrody tylko symboliczne, bez płacenia.

## Odrzucone
- Sieć na żywo jak w Bitchat: wymaga ciągłego łańcucha telefonów przez całe miasto.
- LoRa / Meshtastic: wymaga osobnego sprzętu (możliwe rozszerzenie).
- Blockchain, głosowanie, Raft: wymagają, by większość telefonów była osiągalna naraz.
- Potwierdzanie każdego kuriera przez zgłaszającego: za wolne.

## Zakres na hackathon
- Rutyny, punkty przekazania i zlecenie A→B.
- Wymiana danych przez prawdziwy Bluetooth między 2 laptopami z Linuksem.
- Wskazanie kuriera i rozstrzygnięcie konfliktu na żywo.
- Rutyny jednorazowe.
- Limit zgłoszeń: np. 5 na dobę na urządzenie. Każde urządzenie samo ignoruje nadmiarowe zgłoszenia z tego samego ID. Bez podpisów chroni przed błędem i zwykłym nadużyciem, nie przed kimś, kto celowo zmienia ID.
- Pole `wersja` w treści każdego zdarzenia, żeby późniejsze zmiany formatu (np. szyfrowanie adresu) nie psuły starszych wersji aplikacji.
- Na slajdach: "od kogokolwiek", szafka, nagrody, symulator miasta, wersja na telefony.
- Argumenty na prezentację: twierdzenie CAP (przy zerwanej sieci wybieramy dostępność i akceptujemy rzadkie podwójne kursy); punktem odniesienia w kryzysie jest kartka na klatce schodowej, nie UberEats.

## Na prezentację (bez implementacji)
- Senior bez smartfona: zamówienie w jego imieniu składa sąsiad (coraz więcej starszych osób ma smartfony).
- Gdy w punkcie są 2 wolontariusze, jeden może roznosić paczki do domów.
- Dostawa może potrwać (godziny, czasem dni): mówimy o tym otwarcie, aplikacja też o tym informuje.

## Plany rozwoju (poza MVP)
- Zasięg zgłoszenia: najpierw blisko celu, promień rośnie z czasem (opłaca się dopiero przy dużej skali).
- Podpisy cyfrowe zdarzeń.
- Szyfrowanie adresu kluczem punktu docelowego: klucze punktów są wgrane razem z listą punktów, a kurier dostaje adres dopiero przy odbiorze paczki w punkcie.
- Wersja na telefony z prawdziwym Bluetooth; iPhone.
- Mieszkania prywatne jako punkty przekazania.
- LoRa / Meshtastic dla większego zasięgu.

## Do sprawdzenia
- Do sprawdzenia w 1. godzinie: ile trwa nawiązanie połączenia w Nearby Connections. Plan B: najważniejsze dane w samym sygnale Bluetooth, bez łączenia.
