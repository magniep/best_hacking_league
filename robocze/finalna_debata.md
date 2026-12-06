# Finalna debata: przygotowanie do pytań jury

Debata z 2026-12-06 trwała 2 rundy i rundę kontrolną. Brali w niej udział adwokat diabła, obrońca i sędzia. Pomysł jest zamrożony: obrońca bronił decyzji, ale niczego nie wymyślał. Debata skończyła się, gdy adwokat przyznał: „Nie mam więcej dobrych argumentów”.

Odwołania do slajdów dotyczą `prezentacja/prezentacja.html` (slajdy 1–11).

## 3 pytania, które jury zada najpewniej

1. **„Doba na dostawę, a przy małej liczbie sąsiadów większość leków nie dociera. Dla kogo to jest i ilu ludzi potrzeba?”**
   Odpowiedź: „Konkurujemy z sytuacją, w której nikt nie wie, że lek jest potrzebny, a nie z sąsiadem na rowerze. W Walencji leki były, ale nie było ich jak rozdać (slajd 2). Działamy dla przewlekle chorych, którym lek kończy się jutro. Gdy nie ma apteki albo trasy, aplikacja mówi to wprost i przypomina o 112 (slajd 10). W symulacji Warszawy przy 60 sąsiadach z trasami 83% leków dociera do punktu przy domu w ciągu 3 dni (slajd 9). To górna granica, bo symulacja zakłada natychmiastową wymianę danych.”
2. **„Kto to wdroży i kto płaci? Rozmawialiście z apteką, gminą albo OSP?”**
   Odpowiedź: „Jeszcze nie, i mówimy to wprost. Nie budujemy nowej organizacji: punkt OSP, parafii czy domu kultury staje się punktem przekazania, a wolontariusze dyżurnymi. Droga wdrożenia to wpis do gminnego planu zarządzania kryzysowego i pilotaż w jednej dzielnicy: apteka, 2–3 punkty i cel 60 kurierów. Pierwszy krok pilotażu to rozmowa z apteką.”
3. **„Letrox jest na receptę. Jak farmaceuta wyda go bez e-recepty i bez widzenia pacjenta?”**
   Odpowiedź (slajd 8: „lewotyroksyna 75 µg (np. Letrox)”): zacząć od części, która jest bezpieczna. „Leki bez recepty i wyroby apteczne, np. paski do glukometru czy opatrunki, nie mają tego problemu. Aplikacja nie przenosi PESEL-u ani e-recept, a o wydaniu decyduje farmaceuta według prawa obowiązującego w danym kryzysie.” Przepisu (art. 96 ust. 1a Pr. farm.) **nie cytować, dopóki ktoś go nie sprawdzi**.

## Werdykty sędziego

| Zarzut | Werdykt | Linia obrony |
|---|---|---|
| Z1+Z5 Doba na lek, liczby z symulacji | częściowo | Górna granica (natychmiastowa wymiana). Średnia z 10 miast przy 30 sąsiadach daje 41–50%, slajd 9 35–43%, więc to nie wybrany najlepszy przypadek. Symulacja sprawdza, czy trasy ludzi składają się w sztafetę, a nie ile trwa „poczta”. |
| Z2 „Nigdy pacjent bez leku” | przekonuje | Slajd 10: „Kolizja nie gubi paczki ani zgłoszenia”. Brak trasy pokazuje demo (krok 7 ściągi) z komunikatem „Nie czekaj … W zagrożeniu życia dzwoń na 112”. |
| Z3/Z14 Wdrożenie, brak walidacji | częściowo | Szczere „jeszcze nie” plus konkretna droga pilotażu (wyżej). |
| Z4 Laptopy i telefony | częściowo | „Główne ryzyko to transport, niezmierzony. Logika i protokół są niezależne od radia (interfejs `Transport`).” `app/README.md`: na Androidzie aplikacja nie była jeszcze budowana. |
| Z6/D6 Recepta | częściowo | Najpierw zakres bez recepty, potem decyzja farmaceuty. Prawo niesprawdzone. |
| Z7 Bezpieczeństwo | częściowo | Slajd 10: „Prototyp zakłada uczciwość”. Docelowo certyfikat dyżurnego (slajd 11). `walidacja.dart` jest napisana, ale świadomie niewpięta. |
| Z8 RODO | przekonuje | Bez nazwiska i adresu, tylko punkt przy domu. Rutyny i dyżury wygasają po 7 dniach, zgłoszenie najpóźniej po 14 dniach (`waznosc.dart`, README). |
| Z9 Ludzki ciężar | częściowo | Punkty to miejsca, gdzie ludzie i tak są w kryzysie. Realnej liczby dyżurów nie liczyliśmy. |
| Z10 Kartka, krótkofalowiec, Meshtastic | przekonuje | Złożoność jest w kodzie, nie u ludzi. Slajd 7 i demo: krok 2 (apteki same ustalają, która nadaje) i krok 4 (rezerwowy kurier, „Nie jedź”). |
| Z11 Spójność danych, zegary | przekonuje | Wiąże wpis dyżurnego; slajd 7: „Dwóch kurierów nie pojedzie z tą samą paczką”. Nadmiar zostaje jako zapas (slajd 10). Błąd z zegarami poprawiony z testem (710ae50). |
| Z12 Żywność i higiena | przekonuje | Ta sama sztafeta z innym źródłem, w kodzie (P06). Slajdy 1, 5, 6, 8 to pokazują; demo prowadzi lek. |
| Z13 Hasło 4 cyfry (SHA-256 bez soli) | przekonuje | Przyznać, że skrót da się złamać. Mówić „hasło nie leży jawnie”, a nie „hasło chroni”. Docelowo solone albo dłuższe hasło. |
| Z15 OSP, Caritas, sztaby | przekonuje | Nie zastępujemy ich, dajemy ich punktom narzędzie. |
| Z16 Zamiennik, dawka 75 vs 7,5 | częściowo | Ostatnią kontrolą jest farmaceuta. Normalizacja dawki chroni tylko przed różnym zapisem tej samej dawki. |
| Z17 Kruchość demo | częściowo | README: całe demo przeszło na 3 laptopach z wyłączonym Wi-Fi. Zapas: `dart run tool/symulator_demo.dart` w terminalu; na scenie nazywać go symulatorem. |

## Czego nie mówić

- „Hasło chroni”, „nigdy pacjent bez leku”.
- Slajd 11 („Telefony to nie problem”) zostaje. Na pytanie o telefony nie bronić tytułu dosłownie: „logika i protokół są te same, transport na telefonach to nasze główne ryzyko, niezmierzone”.
- „1–2 h przez miasto”: żaden kod tego nie policzył.
- „Działa na 3 laptopach” wolno, README to potwierdza. Film z demo jest w montażu: mówić o nim dopiero, gdy będzie gotowy.
- „Kurierzy instalują aplikację w punkcie z laptopa, po lokalnym Wi-Fi” jako fakt: to plan, w kodzie tego nie ma.

## Do zrobienia przed finałem

Według sędziego i adwokata obrona może przegrać tylko na własnych materiałach.

1. **Slajd 9:** dopisać „górna granica: natychmiastowa wymiana danych, czas do punktu przy domu”. Jeśli starczy czasu, dokończyć skan dla 60 sąsiadów (`--skan --ziarna 3–5`).
2. **Próba demo:**
   - Na scenie wyłączyć Bluetooth na C i pokazać, że zaległe zdarzenia dochodzą po ponownym włączeniu.
   - Narrator mówi „przewijamy dobę do 5 minut”.
   - Przycisk „+1 h” nadal nie istnieje (jest tylko „+15 min”). W `robocze/scenariusz-demo.md` usunąć nieaktualne zdania o braku kompilacji UI (l. 6, 153).
3. **Opcjonalnie:** sprawdzić zasady wydawania leku w nagłym zagrożeniu zdrowia; według sędziego byłaby to najmocniejsza poprawka całej debaty.
