# best_hacking_league

Repo na hackaton Best Hacking League.


## Przykłady kryzysów, w których działa nasza apka, na pitch.

### 1. Walencja, listopad 2024

Dwa tygodnie po powodzi w zalanych miasteczkach pod Walencją pracują pielęgniarki i lekarze, którzy przyjechali jako wolontariusze. Zajmują się głównie przewlekle chorymi: ludźmi na lekach przeciwzakrzepowych, z cukrzycą, z ranami. Leków przychodzi wystarczająco dużo, zwłaszcza insulin i heparyn, ALE brakuje organizacji, żeby je rozdać. Nie wiadomo, gdzie są potrzebujące osoby.

Źródło: [EFE / Infobae](https://www.infobae.com/espana/agencias/2024/11/10/asistencia-sanitaria-sobre-el-terreno-lo-siguiente-que-hace-mucha-falta-son-psicologos/)

### 2. Mariupol, marzec 2022

Miasto jest oblężone czwarty tydzień. Aleksandra stoi przed blokiem, który spłonął razem z jej mieszkaniem. Jej mąż chorował na cukrzycę. W czwartek do ich dzielnicy pierwszy raz dojechała pomoc humanitarna. Kobieta mówi, że gdyby dożył tego dnia, toby żył. Zapadł w śpiączkę i zmarł. Leży w klombie. Jego krewni w Rosji jeszcze nie wiedzą. Tygodniami nikt nie mógł ani wezwać pomocy, ani zapytać sąsiadów o insulinę.

Źródło: [Reuters / Euronews](https://www.euronews.com/2022/03/25/uk-ukraine-crisis-mariupol-aid)

### 3. Karolina Północna, październik 2024

Po huraganie Helene zdrowi wychodzą z gór pieszo albo wycinają sobie drogę piłami. Chorzy i starsi zostają: nie mają jak chłodzić insuliny ani naładować aparatów tlenowych. W Asheville wolontariusze spotykają się codziennie na parkingu przed siłownią, ładują wiadra i beczkowozy, po czym objeżdżają osiedla, sprawdzając, kto tam jeszcze jest. Tak wygląda system informacji w kryzysie: ktoś musi osobiście zapukać do każdych drzwi, nie wiadomo gdzie czekają potrzebujący. Pomoc sprawdza wszystkie miejsca i nie dochodzi na czas.

Źródło: [WUNC / NC Health News](https://www.wunc.org/2024-10-13/helene-disabled-seniors-vulnerable-water-western-nc)






## Propozycja UI


OPCJE OGŁOSZEŃ

POTRZEBUJĘ
Potrzebuję do przetrwania konkretnego leku

POSIADAM
Mam nadmiar krytycznego leku

DODAJĘ RUTYNĘ
Regularnie bywam w określonych miejscach i mogę coś czasem przewieźć

CHCĘ POMÓC W PUNKCIE PACZKOWYM
Będę obsługiwać punkt paczkowy w określonych terminach




WEWNĄTRZ OPCJI:

DODAJĘ RUTYNĘ
dzień tygodnia/od/do/w godzinach.
(Rutyna zapisuje się na moim koncie jako jakiś json i jest rozsyłana do wszystkich jak się da)

POTRZEBUJĘ
Lista z opcjami do wyboru.
(lista do wygenerowania)

POSIADAM
Lista z opcjami do wyboru/ile mam
(posiadana rzecz zapisuje się na moim koncie i jest rozsyłana do wszystkich jak się da)


CHCĘ POMÓC W PUNKCIE PACZKOWYM
jaki punkt/godziny i dzień
(rozsyłane)






POWIADOMIENIE

Czy masz dalej X i możesz przewieżć je w czwartek w swojej rutynie tutaj [ADRES}] w pobliżu punkttu do którego rutynowo podróżujesz?

TAK -> super, wysyłam
Jak paczka zorientuje się po drodze że jest wtórna/druga/nadmiarowa, bo ktoś już to dostarczył, to zostaje u swojej osoby i teraz ta osoba/punkt paczkowy ma nadmiar tego

NIE -> nic







POTWIERDZENIE ODBIORU

tak, dostałem to, rzeczywiscie to mam




## trzymane info w bazie na telefonie


słownik posiadanych nadmiat=rów wraz z ich ilością.
zadania do wykonania które zadeklarowaliśmy sie wykonać.



