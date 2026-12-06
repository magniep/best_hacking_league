# Debata: wady i obrona pomysłu

Zapis debaty (2026-12-05): adwokat diabła wytyka wady planu aplikacji pomocy sąsiedzkiej bez internetu (sztafeta przez punkty przekazania, dane przez Bluetooth „plotką”), obrońca je odpiera, a sędzia ocenia każdy zarzut i wskazuje, co zmienić w planie.

## Werdykty

_Stan ostateczny po 3 rundach (K1–K16)._

### K1. Reguły „każdy telefon liczy sam” wymagają identycznych danych, a tych nie będzie
**Zarzut:** Okna kolejki i wyboru dawcy są krótsze niż czas rozejścia się danych (1–2 h), więc telefony z różną wiedzą uznają różnych zwycięzców.
**Obrona:** Wiąże tylko ODEBRANE zapisane przez dyżurnego, więc konflikt rozstrzyga punkt. Powiadomienie dostają 2–3 najlepiej pasujące osoby, po stałych 2 h zlecenie jest otwarte dla każdej pasującej rutyny.
**Werdykt:** częściowo trafny (podwójnej dostawy już nie ma, zostają puste przejazdy przegranych, przy „i tak jadę” tanie).
**Waga:** średnia.
**Co zrobić:** w kodzie: ODEBRANE wiąże, BIORĘ to zapowiedź, stałe okno 2 h, test na rozbieżnych zbiorach. Slajd: „kolizja kosztuje pusty przejazd, nigdy podwójną paczkę”.

### K2. Brak uwierzytelnienia i jawna baza adresów chorych
**Zarzut:** Każdy może zamknąć cudze zgłoszenie albo punkt, losowe klucze nie dają tożsamości (Sybil), a każdy telefon wozi adresy chorych z lekami.
**Obrona:** MVP nie ma zabezpieczeń i mówimy to wprost. W kodzie minimalizacja (bez nazwiska, adres do poziomu budynku). Na slajdzie: koordynator punktu podpisuje dyżurnemu certyfikat na jedną zmianę; tylko z nim przyjmowane są zamknięcia, DYŻUR i PUNKT_ZAMKNIĘTY.
**Werdykt:** trafny (projekt docelowy jest spójny, ale istnieje tylko na slajdzie).
**Waga:** poważna.
**Co zrobić:** w kodzie minimalizacja danych. Slajd z modelem certyfikatu i jego słabością: koordynator to pojedynczy punkt awarii i cel kradzieży klucza (mitygacja: 2–3 koordynatorów, certyfikaty na kilka zmian z góry).

### K3. Zimny start: wszystko musi być wdrożone przed kryzysem
**Zarzut:** Bez instalacji, mapy, punktów i dyżurów sprzed kryzysu system nie istnieje; brak partnera i codziennego użycia.
**Obrona:** Aplikację mają tylko kurierzy i dyżurni; odbiorcę zgłasza sąsiad albo dyżurny. Przed kryzysem tylko plik instalacyjny z mapą i listą punktów plus kilka punktów startowych; instalacja na miejscu w punkcie po lokalnym Wi-Fi. Instytucje mile widziane, ale nie są warunkiem.
**Werdykt:** częściowo trafny (wersja „instalacja w punkcie przez spontanicznych wolontariuszy” jest wiarygodna; brak partnera zostaje).
**Waga:** średnia.
**Co zrobić:** w pitchu jedna wersja (instalacja w punkcie), bez „przydatna na co dzień”. Zgłoszenie w imieniu w kodzie.

### K4. Trasa się nie złoży; ostatni odcinek do osób, które nie wyjdą z domu
**Zarzut:** Każda przesiadka mnoży warunki, formularz rutyny nie ma punktów, a po zmianie na „odbiór w punkcie” grupa docelowa z pitchu („babcia z 10. piętra”) staje się przypadkiem brzegowym z najsłabszym wsparciem.
**Obrona:** Rutyna = sekwencja punktów z godzinami. Domyślnie odbiór z punktu, flaga „nie mogę wyjść” jako jedno pole. Ostatnie metry robi sąsiad, który zgłaszał (jak w kijowskich sztafetach na kartkach); aplikacja doprowadza lek do punktu najbliżej bloku. Najsłabsza ścieżka nazwana otwarcie.
**Werdykt:** częściowo trafny (odpowiedź o sąsiedzie jest realistyczna i zgodna z przykładami; brak sąsiada to nadal luka).
**Waga:** średnia.
**Co zrobić:** w kodzie formularz rutyny z punktami. W ustaleniach „dostawa zawsze do domu” zamienić na „do punktu najbliżej bloku, ostatnie metry sąsiad”.

### K5. Leki od obcych, insulina w sztafecie, prawo
**Zarzut:** Chłodzenie, podróbki, dawki, leki kontrolowane, ograniczenia obrotu lekami; zdjęcia opakowań rozsadzają budżet danych.
**Obrona:** Otwarte wstrzykiwacze insuliny wytrzymują ok. 4 tygodnie w temperaturze pokojowej; demo na Letroxie; bez leków kontrolowanych; zamiast zdjęć pole tekstowe „data ważności / seria”. Głównym źródłem staje się apteka lub magazyn (K12).
**Werdykt:** częściowo trafny (poprawki przyjęte; przejście na aptekę jako źródło rozbraja większość problemu prawnego).
**Waga:** niska.
**Co zrobić:** w kodzie lista leków bez kontrolowanych. Slajd: jedno zdanie o prawie.

### K6. Dokumenty są ze sobą sprzeczne
**Zarzut:** Cel dostawy, technologia, lista zdarzeń; „najbliższy otwarty punkt” zmienia się w czasie.
**Obrona:** Flutter; punkt docelowy zapisany na stałe w ZLECENIE; zamknięta lista 9 typów zdarzeń w kodzie.
**Werdykt:** trafny.
**Waga:** poważna (każda runda dokładała zmian, więc rozjazd dokumentów rósł).
**Co zrobić:** przed startem jedna poprawka ustaleń, mapy, podziału pracy i scenariusza demo według sekcji „Zakres”.

### K7. Demo nie pokazuje istoty pomysłu, a zakres jest za duży
**Zarzut:** Identyczne bazy na laptopach nie pokazują plotki ani rozbieżnych widoków; zakres za duży; symulator na wymyślonych parametrach nic nie dowodzi.
**Obrona:** Zamrożona lista 6 pozycji w kodzie, demo A–B–C z prawdziwym konfliktem, serwer warunkowo, symulator poza kodem.
**Werdykt:** trafny (przyjęty i naprawiony).
**Waga:** krytyczna (decyduje o ocenie), po poprawkach plan jest realny.
**Co zrobić:** trzymać się listy. Bez wykresów, których nie policzył kod.

### K8. Protokół, bateria, a w efekcie architektura gwiazdy wokół punktów
**Zarzut:** Pełne listy ID, czas łączenia, Android w tle; ruch przez punkty to „kartka na klatce w skali dzielnicy”.
**Obrona:** Sieć hybrydowa: punkty jako węzły, ludzie z rutynami jako nośniki (DakNet, klasyczny DTN); kubełki na slajdzie.
**Werdykt:** częściowo trafny (trafny opis, ale nie wada; analogię przyjął też adwokat).
**Waga:** niska.
**Co zrobić:** slajd: „punkty jako węzły, ludzie jako nośniki (DTN, DakNet)”. W MVP pełne listy ID.

### K9. Reguły zależą od niezsynchronizowanych zegarów
**Zarzut:** Wygasanie i okna porównują czasy z różnych telefonów; pierwsza poprawka (minimum z dat) miała błąd: cofnięty zegar nadawcy kasował zdarzenie od razu.
**Obrona:** Błąd przyznany. Zdarzenie wygasa w chwili „lokalny czas odbioru + (`wazne_do` − `utworzono`)”, z limitem z K15, więc cudzy zegar niczego nie usunie od razu. Argument z GPS wycofany.
**Werdykt:** trafny (ostateczna reguła jest poprawna i tania).
**Waga:** średnia.
**Co zrobić:** w kodzie tylko ta reguła wygasania. Wymiana czasu z ostrzeżeniem i odrzucanie zdarzeń z przyszłości na slajd; po zmianie z K1 konflikt nie zależy od porównania godzin.

### K10. Brak rozliczalności fizycznych paczek w punktach
**Zarzut:** Nie wiadomo, kto pilnuje paczek, jak przechodzą przy zmianie dyżuru, co gdy ich brak, kto nadaje unikalny kod.
**Obrona:** Kod nadaje aplikacja dyżurnego, paczki poza dyżurem w zamykanym miejscu właściciela, ekran „co powinno być w punkcie”.
**Werdykt:** trafny (przyjęty, proste poprawki).
**Waga:** średnia.
**Co zrobić:** w kodzie: kod = kod punktu + losowe 2–3 znaki, ekran stanu punktu. ZAGINIONE na slajd (obrona zostawiła „przycisk ZAGINIONE” bez typu zdarzenia, to sprzeczne: albo 10. typ, albo bez przycisku; zalecam bez).

### K11. Rutyny w każdym telefonie to dane do inwigilacji i napadów
**Zarzut:** Pełna replikacja rutyn i jawne BIORĘ/ODEBRANE pokazują, kto i gdzie niesie leki; stały pseudonim nadal da się śledzić; w blackoucie szabrownik to realne zagrożenie.
**Obrona:** Ze stref wojny rezygnujemy w pitchu, rutyna z pseudonimem; ryzyko śledzenia i szabrowników na slajd ryzyk.
**Werdykt:** trafny (ograniczony, nie rozwiązany).
**Waga:** średnia.
**Co zrobić:** w kodzie pseudonim zamiast imienia. Usunąć z przykładów Ałmaty, Chartum i Mariupol. Slajd ryzyk: „model zagrożenia: klęski i blackouty, nie wojna; rutyny da się śledzić”.

### K12. Skąd wezmą się leki
**Zarzut:** W cytowanej Walencji leki przychodzą hurtowo (magazyny, apteki), a nie od sąsiadów, którzy w kryzysie chomikują.
**Obrona:** Głównym źródłem jest apteka lub magazyn jako punkt startowy; prywatni dawcy („od kogokolwiek”) na slajd.
**Werdykt:** trafny (najważniejsza zmiana debaty; wzmacnia pomysł).
**Waga:** poważna.
**Co zrobić:** w demo zlecenie startuje z apteki lub magazynu; pitch otwiera Walencja („leki są, brakuje rozwiezienia”). Grupowe powiadomienia na slajd.

### K13. Co aplikacja daje ponad kartki w punktach
**Zarzut:** Po poprawkach system przypomina tablice w punktach z ludźmi przenoszącymi kartki; z czterech przewag obrony w pełni bronią się dwie, bo „każdy przechodzień” przeczy K8, a status dla zamawiającego przeczy K3.
**Obrona:** Pitch stoi na dwóch przewagach pokazanych w demo: trasa z przesiadkami (centrum → most → Paiporta) i brak dublowania dzięki ODEBRANE. Status to dodatek dla tych, którzy mają aplikację; hasło „każdy, kto przechodzi przez punkt”.
**Werdykt:** częściowo trafny (po zawężeniu odpowiedź jest uczciwa i pokazywalna; liczb nadal brak).
**Waga:** poważna (najpewniejsze pytanie jury).
**Co zrobić:** slajd „kartka kontra aplikacja” z dwiema przewagami i scenariuszem z Walencji; demo musi pokazać obie.

### K14. Dane o zdrowiu (RODO, art. 9)
**Zarzut:** Lek + lokalizacja + ID urządzenia replikowane na tysiące telefonów, bez możliwości usunięcia na żądanie.
**Obrona:** Minimalizacja, krótka ważność, zgoda (lit. a) lub żywotne interesy (lit. c), serwery w UE, DPIA; zgody nie da się wycofać przed wygaśnięciem danych, co mówimy wprost.
**Werdykt:** częściowo trafny.
**Waga:** niska (na hackathon).
**Co zrobić:** slajd. Pole zgody poza kodem MVP. Serwer też musi usuwać przeterminowane zdarzenia.

### K15. Wygasanie danych nie pasuje do cyklu życia paczek i rutyn
**Zarzut:** Zgłoszenie wygasa po 48 h, choć paczka może jeszcze leżeć w punkcie; rutyny i dyżury wypadają po 7 dniach bez odnowienia, odnowienie tworzy duplikaty, a nie ma sposobu usunięcia martwej rutyny.
**Obrona:** Zgłoszenie z ODEBRANE/PRZEKAZANE nie wygasa przed DOSTARCZONE lub ANULOWANE. RUTYNA i DYŻUR mają stałe ID kursu, autor co kilka dni emituje nową wersję, stan bierze najnowszą. Usunięcie przez ANULOWANE z ID kursu.
**Werdykt:** trafny (przyjęty; poprawki są dobre).
**Waga:** poważna (bez reguły (a) paczka może zostać bezpańska).
**Co zrobić:** w kodzie reguła (a) i stałe ID kursu w modelu zdarzenia (kontrakt ustalany na starcie). „Najnowszą wersję” wybierać po numerze wersji nadanym przez autora, nie po zegarze (K9). Automatyczne odnawianie może poczekać, w demo nie gra roli. ANULOWANE rutyny bez podpisów może wysłać każdy (K2): na slajd ryzyk.

### K16. Zgłoszenia wpadające w próżnię
**Zarzut:** Zgłoszenie może utknąć po cichu (brak rutyny, punkt bez dyżurów), a oś czasu stoi na „Przyjęte” i daje fałszywą nadzieję.
**Obrona:** Gdy CSA nie znajduje trasy, ekran mówi wprost „Na razie nie znamy trasy… nie czekaj, najbliższy otwarty punkt: X, w zagrożeniu życia 112”; oś czasu ostrzega, gdy przekroczono szacunek.
**Werdykt:** trafny (przyjęty, tani, wzmacnia uczciwość pitchu).
**Waga:** średnia.
**Co zrobić:** w kodzie (mieści się w pozycjach 3 i 4). Warto pokazać w demo: zgłoszenie bez trasy dostaje szczery komunikat.

## Zakres: w kodzie / na slajdzie

Ocena ostateczna: lista obrony jest **realna na 24 h** i pokrywa to, co jury musi zobaczyć.

**W kodzie:**
1. Dziennik zdarzeń (SQLite) i wymiana skrót → listy ID → brakujące zdarzenia przez `LanTransport`; demo w łańcuchu A–B–C. Reguła wygasania z K9 i wyjątek dla paczek w drodze z K15.
2. Stan ze zdarzeń: ODEBRANE wiąże, „nie jedź” dla przegranego, kolejka 2–3 osoby → po 2 h każdy, wygasanie BIORĘ.
3. CSA na rutynach jako sekwencjach punktów (stałe ID kursu); komunikat „brak trasy” (K16).
4. Ekrany: zgłoszenie w 3 krokach (adres → punkt docelowy zapisany w ZLECENIE, także w czyimś imieniu, flaga „nie mogę wyjść” jako pole), oś czasu, ekran kuriera, stan punktu dla dyżurnego.
5. Mapa offline (`flutter_map`) z wyborem punktu.
6. Jeden serwer jako partner wymiany, tylko jeśli 1–5 działają do 6:00.

**Typy zdarzeń w kodzie (9):** RUTYNA, DYŻUR, ZLECENIE, BIORĘ, ODEBRANE, PRZEKAZANE, DOSTARCZONE, ANULOWANE, PUNKT_ZAMKNIĘTY.

**Na slajdzie:** certyfikaty zmian i podpisy, szyfrowanie adresu, „od kogokolwiek” (OFERTA, WYBÓR, REZYGNACJA), ZAGINIONE, grupowe powiadomienia, kubełki, serwer–serwer, wymiana czasu z ostrzeżeniem, pole zgody i RODO, Nearby Connections i iPhone, symulator (tylko jeśli powstanie jako skrypt; inaczej bez liczb).

**Trywialne dodatki do kodu:** pseudonim w rutynie, adres do poziomu budynku, lista leków bez kontrolowanych, kod paczki = kod punktu + losowe znaki.

**Kolejność cięć przy opóźnieniu o 6:00:** serwer → ekran stanu punktu → flaga „nie mogę wyjść”. Nie ciąć: wymiana A–B–C, konflikt rozstrzygany przez ODEBRANE, CSA z przesiadką, oś czasu, komunikat „brak trasy”.

**Obsada:** prezentację przenieść z osoby 4 (mapa, formularz rutyny, CSA) na osobę 1, której zakres zmalał.

## Najważniejsze wnioski

1. **Zamrozić zakres według sekcji „Zakres” (K7)** i bronić rdzenia demo: łańcuch A–B–C, konflikt rozstrzygany przez ODEBRANE w punkcie, trasa z przesiadką, szczere „brak trasy”.
2. **Przestawić pitch (K12, K13, K11):** źródło leków to apteka lub magazyn, otwieramy Walencją, przewagi nad kartką to trasa z przesiadkami i brak dublowania; usunąć przykłady ze stref wojny (Ałmaty, Chartum, Mariupol).
3. **Przed startem ujednolicić dokumenty (K6, K4, K3):** dostawa do punktu najbliżej bloku, ostatnie metry sąsiad; punkt docelowy zapisany w ZLECENIE; 9 typów zdarzeń ze stałym ID kursu i numerem wersji; jedna wersja wdrożenia (instalacja w punkcie).
4. **Poprawne wygasanie (K9, K15):** lokalny czas odbioru + czas życia, a zgłoszenie z paczką w drodze nie wygasa przed zamknięciem.
5. **Bezpieczeństwo powiedzieć wprost (K2, K11, K14):** w kodzie tylko minimalizacja danych i pseudonimy; na slajdzie model certyfikatu zmiany z jego słabościami i model zagrożenia „klęski, nie wojna”.
6. **Nie pokazywać liczb, których nie policzył kod (K7, K13).**

## Pytania jury i krótkie odpowiedzi

1. **„Czym to się różni od kartki na tablicy w punkcie?”**
Kartka nie wie, że lek leży w centrum, a potrzebny jest po drugiej stronie mostu: aplikacja składa trasę z dwóch–trzech odcinków ludzi, którzy i tak tam chodzą. Drugie: kartki w trzech punktach to trzy dostawy albo żadna, u nas paczkę wydaje się raz, a punkt rozstrzyga, kto ją wziął. Oba pokazaliśmy w demo.

2. **„Kto będzie miał tę aplikację, skoro w kryzysie sklep z aplikacjami nie działa?”**
Odbiorca nie musi jej mieć: zgłoszenie wpisuje za niego sąsiad albo dyżurny punktu. Aplikację potrzebują kurierzy i dyżurni, czyli zdrowi wolontariusze, którzy instalują ją na miejscu w punkcie z laptopa po lokalnym Wi-Fi. Partnera wdrożeniowego jeszcze nie mamy.

3. **„Co z fałszywymi zgłoszeniami i złośliwymi użytkownikami?”**
W prototypie nie ma zabezpieczeń i mówimy to wprost: jest odporny na pomyłki, nie na atakującego. Projekt docelowy jest na slajdzie: koordynator punktu podpisuje dyżurnemu certyfikat na jedną zmianę i tylko z nim można zamknąć zgłoszenie albo punkt.

4. **„Przecież to trwa godziny. Kto czeka tyle na lek?”**
Tak, to godziny, czasem dni, i aplikacja mówi to otwarcie; nie zastępuje 112. Służy chorym przewlekle, którym lek kończy się jutro, a nie dziś. Gdy nie znamy trasy, aplikacja mówi „nie czekaj” i wskazuje najbliższy otwarty punkt.

5. **„Co, jeśli dwie osoby pojadą po tę samą paczkę?”**
Bez serwera tego nie wykluczymy, ale paczkę wydaje dyżurny w punkcie raz, po kodzie, i to jego wpis jest wiążący. Najgorszy przypadek to jeden pusty przejazd kogoś, kto i tak tamtędy szedł, nigdy podwójna paczka.

6. **„Każdy telefon ma dane o chorobach i adresach. A prywatność, RODO?”**
Zgłoszenie nie zawiera nazwiska, adres jest tylko do poziomu budynku, a dane same wygasają. Przyznajemy, że raz rozesłanych danych nie da się wycofać przed wygaśnięciem; szyfrowanie adresu i ocena skutków (DPIA) są w planie wdrożenia, nie w prototypie.

7. **„Pokazujecie laptopy w sieci lokalnej, a nie Bluetooth. Skąd wiecie, że to zadziała na telefonach?”**
Przesyłanie jest schowane za jednym interfejsem; protokół wymiany i cała logika są te same, zmienia się tylko warstwa transportu (na Androidzie Google Nearby Connections). Nie zmierzyliśmy jeszcze czasu nawiązania połączenia ani zużycia baterii na telefonach i to jest nasze główne ryzyko techniczne.

8. **„A babcia z 10. piętra, która nie wyjdzie z domu?”**
Zgłasza za nią sąsiad z klatki i to on robi ostatnie metry, jak w kijowskich sztafetach na kartkach. Aplikacja doprowadza lek do punktu najbliżej bloku, czyli tam, gdzie kartka nie sięga. Gdy sąsiada nie ma, ta ścieżka jest najsłabsza.

9. **„Leki od obcych ludzi? To legalne i bezpieczne?”**
Głównym źródłem jest apteka albo magazyn pomocy: leki są, brakuje rozwiezienia, jak w Walencji. Leków kontrolowanych nie ma na liście, a zgłoszenie podaje nazwę, dawkę i datę ważności. Prywatni dawcy to dodatek poza prototypem.

10. **„Czemu nie sieć mesh typu Bridgefy albo Meshtastic?”**
Sieć mesh na żywo wymaga ciągłego łańcucha telefonów przez całe miasto, a Meshtastic osobnego sprzętu. My przenosimy dane razem z ludźmi przez punkty (store-carry-forward), jak DakNet, gdzie autobusy przewoziły dane między kioskami w wioskach.

11. **„Dlaczego ktoś miałby to robić za darmo?”**
Kurier nie zbacza z trasy, więc pomoc prawie nic go nie kosztuje. Badania nad katastrofami pokazują, że ludzie masowo chcą pomagać, a problemem jest koordynacja, nie chęci: Walencja, powódź 2024 w Polsce, pomoc uchodźcom w 2022.

12. **„Co, gdy wróci internet?”**
Serwer jest dla aplikacji zwykłym partnerem wymiany tym samym protokołem, bez własnej logiki, a Bluetooth działa dalej równolegle. _(Powiedzieć „pokazaliśmy” tylko wtedy, gdy serwer zmieścił się w kodzie; inaczej „to jest na slajdzie”.)_
