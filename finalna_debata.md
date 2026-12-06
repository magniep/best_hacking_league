# Finalna debata: przygotowanie do pytań jury

Debata z 2026-12-06 trwała 2 rundy i rundę kontrolną. Brali w niej udział adwokat diabła, obrońca i sędzia. Pomysł jest zamrożony: obrońca bronił decyzji, ale niczego nie wymyślał. Debata skończyła się, gdy adwokat przyznał: „Nie mam więcej dobrych argumentów”.

## 3 pytania, które jury zada najpewniej

1. **„Doba na dostawę, a przy małej liczbie sąsiadów większość leków nie dociera. Dla kogo to jest i ilu ludzi potrzeba?”**
   Odpowiedź: „Konkurujemy z sytuacją, w której nikt nie wie, że lek jest potrzebny, a nie z sąsiadem na rowerze. W Walencji leki były, ale nie było ich jak rozwieźć. Działamy dla przewlekle chorych, którym lek kończy się jutro; w zagrożeniu życia aplikacja odsyła do 112. W symulacji Warszawy przy 60 sąsiadach z trasami 83% leków dociera do punktu przy domu w ciągu 3 dni. To górna granica, bo symulacja zakłada natychmiastową wymianę danych.”
2. **„Kto to wdroży i kto płaci? Rozmawialiście z apteką, gminą albo OSP?”**
   Odpowiedź: „Jeszcze nie, i mówimy to wprost. Nie budujemy nowej organizacji: punkt OSP, parafii czy domu kultury staje się punktem przekazania, a wolontariusze dyżurnymi. Droga wdrożenia to wpis do gminnego planu zarządzania kryzysowego i pilotaż w jednej dzielnicy: apteka, 2–3 punkty i cel 60 kurierów. Pierwszy krok pilotażu to rozmowa z apteką.”
3. **„Letrox jest na receptę. Jak farmaceuta wyda go bez e-recepty i bez widzenia pacjenta?”**
   Odpowiedź: zacząć od części, która jest bezpieczna. „Leki bez recepty i wyroby apteczne, np. paski do glukometru czy opatrunki, nie mają tego problemu. Aplikacja nie przenosi PESEL-u ani e-recept, a o wydaniu decyduje farmaceuta według prawa obowiązującego w danym kryzysie.” Przepisu (art. 96 ust. 1a Pr. farm.) **nie cytować, dopóki ktoś go nie sprawdzi**.

## Werdykty sędziego

| Zarzut | Werdykt | Linia obrony |
|---|---|---|
| Z1+Z5 Doba na lek, liczby z symulacji | częściowo | Górna granica (natychmiastowa wymiana). Średnia z 10 miast przy 30 sąsiadach daje 41–50%, slajd 35–43%, więc to nie wybrany najlepszy przypadek. Symulacja sprawdza, czy trasy ludzi składają się w sztafetę, a nie ile trwa „poczta”. |
| Z2 „Nigdy pacjent bez leku” | przekonuje* | Zdanie dotyczy tylko kolizji. Brak trasy jest pokazany w demo (krok 7) razem z komunikatem „nie czekaj, 112”. |
| Z3/Z14 Wdrożenie, brak walidacji | częściowo | Szczere „jeszcze nie” plus konkretna droga pilotażu (wyżej). |
| Z4 Laptopy i telefony | przekonuje* | „Główne ryzyko to transport, niezmierzony. Logika i protokół są niezależne od radia (interfejs `Transport`).” |
| Z6/D6 Recepta | częściowo | Najpierw zakres bez recepty, potem decyzja farmaceuty. Prawo niesprawdzone. |
| Z7 Bezpieczeństwo | częściowo | „Prototyp zakłada uczciwość.” Docelowo dyżurny ma certyfikat na zmianę. `walidacja.dart` jest napisana, ale niewpięta. |
| Z8 RODO | przekonuje | Bez nazwiska i adresu, tylko punkt przy domu; rutyny pod pseudonimem, wygasają po 7 dniach. |
| Z9 Ludzki ciężar | częściowo | Punkty to miejsca, gdzie ludzie i tak są w kryzysie. Realnej liczby dyżurów nie liczyliśmy. |
| Z10 Kartka, krótkofalowiec, Meshtastic | przekonuje | Złożoność jest w kodzie, nie u ludzi. Dwie przewagi pokazane w demo: krok 2 (apteki same ustalają, która nadaje) i krok 4 (rezerwowy kurier, „Nie jedź”). |
| Z11 Spójność danych, zegary | przekonuje | Wiąże wpis dyżurnego. Błąd z zegarami wyłapała próba, poprawiony z testem (710ae50). |
| Z12 Żywność i higiena | częściowo | Ta sama sztafeta z innym źródłem, już w kodzie (P06). Na scenie tylko leki. |
| Z13 Hasło 4 cyfry (SHA-256 bez soli) | przekonuje | Przyznać, że skrót da się złamać. Mówić „hasło nie leży jawnie”, a nie „hasło chroni”. Docelowo solone albo dłuższe hasło. |
| Z15 OSP, Caritas, sztaby | przekonuje | Nie zastępujemy ich, dajemy ich punktom narzędzie. |
| Z16 Zamiennik, dawka 75 vs 7,5 | częściowo | Ostatnią kontrolą jest farmaceuta. Normalizacja dawki chroni tylko przed różnym zapisem tej samej dawki. |
| Z17 Kruchość demo | częściowo | Rozstrzygnie próba, nie słowa. Symulator na scenie nazywać symulatorem. |

\* pod warunkiem poprawienia slajdu (niżej).

## Czego nie mówić

- „Telefony to nie problem”, „nigdy pacjent bez leku”, „hasło chroni”.
- „1–2 h przez miasto”: żaden kod tego nie policzył.
- „Mamy nagrane zapasowe demo” albo „działa na 3 laptopach”, dopóki to nieprawda.

## Do zrobienia przed finałem

Według sędziego i adwokata obrona może przegrać tylko na własnych materiałach.

1. **Slajd 9:** dopisać „górna granica: natychmiastowa wymiana danych, czas do punktu przy domu”. Jeśli starczy czasu, dokończyć skan dla 60 sąsiadów (`--skan --ziarna 3–5`).
2. **Slajd 10:** zmienić na „Kolizja nigdy nie zabiera pacjentowi leku”.
3. **Slajd 11:** zmienić na „Telefony: ta sama logika, inny transport, niezmierzony = główne ryzyko”.
4. **Slajd 1:** leki na pierwszym planie, żywność i higiena jako „ta sama sztafeta”.
5. **README:** usunąć Mariupol (l. 40); w `pomysl.txt` usunąć Ałmaty i Chartum.
6. **Próba demo:**
   - A–B–C na 3 laptopach i nagranie zapasowego demo.
   - Na scenie wyłączyć Bluetooth na C i pokazać, że zaległe zdarzenia dochodzą po ponownym włączeniu.
   - Narrator mówi „przewijamy dobę do 5 minut”.
   - Rozważyć przycisk „+1 h” i poprawić nieaktualne zdanie o braku kompilacji UI w `docs/scenariusz-demo.md`.
7. **Opcjonalnie:**
   - Sprawdzić zasady wydawania leku w nagłym zagrożeniu zdrowia; według sędziego byłaby to najmocniejsza poprawka całej debaty.
   - Wpiąć `walidacja.dart`.
