# Ekrany (osoba 3)

Czarne tło, duże białe przyciski, minimum kliknięć.

## Co już jest

| Plik | Co to jest |
|---|---|
| `ekran_startowy.dart` | ramka „Moje zadanie”, cztery przyciski: Potrzebuję pomocy, Apteka / Magazyn punktu, Moje rutyny, Dyżur w punkcie; pasek Zgłoszenia / Kursy / Dyżur, „Kim jestem”, zegar demo i stan wymiany |
| `moje_zadanie.dart` | ramka „Moje zadanie”; treść liczy `najblizszeZadanie` z `logika/moje_zadanie.dart` ze zdarzeń (dyżur, przewóz; stan paczki ze zdarzeń dyżurnych) |
| `potrzebuje_formularz.dart` | zgłoszenie (lek z dawką albo żywność / higiena, ilość, punkt docelowy), zapisuje `TrescZlecenie` i pokazuje hasło odbioru |
| `ekran_apteki.dart` | farmaceuta: „Spakuj” (kod paczki, „Nadane” / „Nie mam”), „Nie wysyłaj”, czekające; logika w `logika/apteka.dart` |
| `dyzurny_przyjmij.dart`, `dyzurny_odbior.dart` | zakładki dyżurnego osoby A: przyjęcie po kodzie i wydanie na hasło; logika w `logika/punkt.dart` |
| `os_czasu.dart` | „Moje zgłoszenia”: oś czasu, szacunek, „brak apteki / trasy”, anulowanie; logika w `logika/os_czasu.dart` |
| `inwentarz_apteki.dart` | inwentarz apteki: lokalny stan leków (`Inwentarz`), niesynchronizowany |
| `edytuj_rutyny_formularz.dart` | lista moich rutyn: edycja, usuwanie (`TrescRezygnacja`), dodawanie |
| `dodaje_rutyne_formularz.dart` | formularz jednej rutyny (nowa albo edytowana), zapisuje `TrescRutyna` |
| `zdarzenia_builder.dart` | `ZdarzeniaBuilder`: przebudowuje widget po każdej zmianie w magazynie |
| `pomoc_w_punkcie_formularz.dart` | nowy dyżur w punkcie, zapisuje `TrescDyzur` |
| `zegar_demo.dart` | pasek „Czas demo” z „+15 min” na dole ekranu startowego (`Zegar` z `dane/zegar.dart`) |
| `stan_wymiany.dart` | napis na dole ekranu startowego: stan wymiany przez Bluetooth i ostatnio odebrane zdarzenie |
| `opis_zdarzenia.dart` | `opisZdarzenia`: jedno zdanie o zdarzeniu, do pokazania człowiekowi |
| `zapis.dart` | `zapiszIWroc`: wspólny zapis zdarzenia do `MagazynZdarzen` z potwierdzeniem |
| `lista_artykulow.dart` | listy żywności i higieny do wyboru w zgłoszeniu i w magazynie punktu (bez dawki) |
| `lista_lekow.dart` | jedyna lista do wyboru w „Potrzebuję” i w inwentarzu apteki: 81 leków bez kontrolowanych ratujących i podtrzymujących życie, bez kategorii |
| `kim_jestem.dart` | „Kim jestem”: laptop gra osobę z danych demo (kuriera, dyżurnego, farmaceutę); ustawia `Urzadzenie` |
| `ekran_kuriera.dart` | „Moje kursy”: kurs główny („Biorę” / „Nie dam rady”), zapasowy, zapowiedzi, „Nikogo nie ma w punkcie” |
| `ekran_dyzurnego.dart` | szkielet zakładek dyżurnego: Przyjmij (A), Do wydania (B), Odbiór (A), W punkcie (B) |
| `dyzurny_do_wydania.dart` | paczki do wydania z kursem głównym i zapasowym; „Wydaj kurierowi”: kod + kurs → ODEBRANE |
| `dyzurny_w_punkcie.dart` | co powinno leżeć w punkcie (K10), flaga „nie może wyjść” |
| `wspolne_sztafeta.dart` | `KartaSztafety`, `PustaLista`, `zapiszZdarzenie` (zapis bez wychodzenia z ekranu), `kiedy`, `nazwaPunktu` |

## Komponenty (`components/`)

Wygląd definiujemy tutaj, a ekrany tylko z tego korzystają. Nową wariację
przycisku albo pola dodajemy jako osobny plik w tym folderze.

| Plik | Co to jest |
|---|---|
| `app_colors.dart` | `AppColors`: stałe kolory, w tym bordowy akcent |
| `sync_status.dart` | `SyncStatus`: mały napis ze stanem wymiany, z kropką albo kółkiem postępu; klikalny |
| `task_frame.dart` | `TaskFrame`: ramka „Moje zadanie” z szarą obwódką |
| `big_choice_button.dart` | `BigChoiceButton`: duży przycisk z tytułem i opisem, biały albo w podanym kolorze, opcjonalnie z serduszkiem; `onPressed: null` = wyłączony |
| `option_button.dart` | `OptionButton`: opcja do wyboru, ciemnoszara, po wybraniu biała; wariant `outlined` na ciemne karty |
| `search_single_choice.dart` | `SearchSingleChoice`: wybór jednej opcji z wyszukiwaniem; opcjonalnie własny tekst spoza listy |
| `search_input.dart` | `SearchInput`: mało widoczne pole wyszukiwania, czarne z szarą obwódką |
| `text_input.dart` | `TextInput`: białe pole do wpisywania |
| `point_picker.dart` | `PointPicker`: wybór punktu przekazania (na bazie `SearchSingleChoice`) |
| `quantity_stepper.dart` | `QuantityStepper`: liczba sztuk z minusem i plusem |
| `dose_input.dart` | `DoseInput`: dawka jako liczba i jednostka (mg, µg, j.m., ml); wspólny zapis, np. „75 µg”, daje `dawkaTekst` z `dane/dawka.dart` |
| `time_button.dart` | `TimeButton`: przycisk z godziną, otwiera wybór godziny |
| `category_chip.dart` | `CategoryChip`: mała kolorowa etykieta kategorii na karcie paczki, np. „LEKI” |
| `form_page.dart` | `FormPage` (szablon strony formularza z przyciskiem zapisu) i `FormSection` (jedno pytanie) |

## Czego jeszcze nie ma

- wybór punktu z mapy: mapy w aplikacji nie ma (`lib/mapa/README.md`), punkt
  wybiera się z listy (`PointPicker`).

Ekranów nie pokrywamy testami automatycznymi; sprawdzamy je ręcznie.
