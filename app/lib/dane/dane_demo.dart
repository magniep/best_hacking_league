// Wspólne dane do demo i testów.
//
// Punkty są te same co w map/data/przyklad.geojson (test to sprawdza).
// Zdarzenia demo mają STAŁE ID (`demo-...`): każdy laptop wczytuje te same
// zdarzenia, więc po synchronizacji nie powstają duplikaty.
//
// Wszystkie rutyny jeżdżą codziennie, bo demo jest w niedzielę.

import 'package:latlong2/latlong.dart';

import 'model.dart';
import 'zdarzenie.dart';

/// Uwaga: LatLng(szerokość, długość), czyli odwrotnie niż w GeoJSON.
final List<PunktPrzekazania> punktyDemo = [
  PunktPrzekazania(id: 'P01', name: 'Apteka – Kabaty', category: 'apteka', address: 'Ursynów, okolice stacji metra Kabaty', polozenie: LatLng(52.1310, 21.0660)),
  PunktPrzekazania(id: 'P02', name: 'Parafia – Wierzbno', category: 'parafia', address: 'Mokotów, okolice stacji metra Wierzbno', polozenie: LatLng(52.1950, 21.0150)),
  PunktPrzekazania(id: 'P03', name: 'Dom kultury – Plac Zbawiciela', category: 'dom_kultury', address: 'Śródmieście, okolice placu Zbawiciela', polozenie: LatLng(52.2195, 21.0145)),
  PunktPrzekazania(id: 'P04', name: 'Biblioteka – Plac Wilsona', category: 'biblioteka', address: 'Żoliborz, okolice placu Wilsona', polozenie: LatLng(52.2690, 20.9850)),
  PunktPrzekazania(id: 'P05', name: 'Spółdzielnia – Dworzec Wileński', category: 'inne', address: 'Praga-Północ, okolice Dworca Wileńskiego', polozenie: LatLng(52.2545, 21.0350)),
  PunktPrzekazania(id: 'P06', name: 'Sklep – Saska Kępa', category: 'sklep', address: 'Praga-Południe, Saska Kępa', polozenie: LatLng(52.2350, 21.0600)),
  PunktPrzekazania(id: 'P07', name: 'Dom kultury – Plac Narutowicza', category: 'dom_kultury', address: 'Ochota, okolice placu Narutowicza', polozenie: LatLng(52.2195, 20.9850)),
  PunktPrzekazania(id: 'P08', name: 'Harcówka – Rondo Daszyńskiego', category: 'inne', address: 'Wola, okolice ronda Daszyńskiego', polozenie: LatLng(52.2300, 20.9840)),
  PunktPrzekazania(id: 'P09', name: 'Parafia – Marymont', category: 'parafia', address: 'Bielany, okolice stacji metra Marymont', polozenie: LatLng(52.2720, 20.9720)),
  PunktPrzekazania(id: 'P10', name: 'Apteka – Grochów', category: 'apteka', address: 'Praga-Południe, Grochów', polozenie: LatLng(52.2410, 21.1000)),
];

const _codziennie = [1, 2, 3, 4, 5, 6, 7];

/// (id, autor, nazwa, z, do, odjazd, przyjazd)
///
/// Scenariusz:
/// - lewotyroksyna 75 µg (np. Letrox 75) na Żoliborz (P04). Gotowość zgłaszają dwie
///   apteki: Kabaty (P01) i Grochów (P10); bliżej jest Grochów (finalny_plan.md),
/// - z Kabat sztafeta Tomek → Anna → Marek, z Grochowa Zosia → Anna → Marek,
/// - Bartek jeździ tą samą trasą co Anna 15 min później: konflikt „dwie osoby biorą”,
/// - Kasia daje drugą drogę na Żoliborz przez Wolę.
const _rutyny = [
  ('demo-rutyna-tomek', 'demo-tomek', 'Tomek, do pracy', 'P01', 'P02', '08:15', '08:45'),
  ('demo-rutyna-anna', 'demo-anna', 'Anna, na zajęcia', 'P02', 'P03', '12:15', '12:40'),
  ('demo-rutyna-bartek', 'demo-bartek', 'Bartek, na zakupy', 'P02', 'P03', '12:30', '12:55'),
  ('demo-rutyna-marek', 'demo-marek', 'Marek, do domu', 'P03', 'P04', '16:00', '16:40'),
  ('demo-rutyna-ola', 'demo-ola', 'Ola, do mamy', 'P05', 'P06', '11:00', '11:20'),
  ('demo-rutyna-piotr', 'demo-piotr', 'Piotr, na trening', 'P07', 'P08', '14:45', '15:00'),
  ('demo-rutyna-kasia', 'demo-kasia', 'Kasia, do pracy', 'P08', 'P04', '17:00', '17:30'),
  ('demo-rutyna-zosia', 'demo-zosia', 'Zosia, do pracy', 'P10', 'P02', '09:30', '10:10'),
];

/// (punkt, początek, koniec). P09 nie ma dyżuru: jest zamknięty.
/// Końce zgodne z `openUntil` w map/data/przyklad.geojson.
const _dyzury = [
  ('P01', '08:00', '20:00'),
  ('P02', '07:00', '18:00'),
  ('P03', '09:00', '21:00'),
  ('P04', '10:00', '19:00'),
  ('P05', '08:00', '17:30'),
  ('P06', '09:00', '22:00'),
  ('P07', '08:00', '20:00'),
  ('P08', '08:00', '18:30'),
  ('P10', '08:00', '20:00'),
];

/// Zdarzenia RUTYNA i DYŻUR na dany dzień. Stałe ID: dla tego samego dnia
/// każde urządzenie dostaje identyczny zbiór.
List<Zdarzenie> zdarzeniaDemo(DateTime dzien) {
  final poczatekDnia = DateTime(dzien.year, dzien.month, dzien.day);

  final rutyny = [
    for (final (id, autor, nazwa, z, doP, odjazd, przyjazd) in _rutyny)
      Zdarzenie(
        id: id,
        autor: autor,
        utworzono: poczatekDnia,
        wazneDo: poczatekDnia.add(domyslnaWaznosc(TypZdarzenia.rutyna)),
        tresc: TrescRutyna(
          nazwa: nazwa,
          zPunktu: z,
          doPunktu: doP,
          dni: _codziennie,
          odjazd: minutyZGodziny(odjazd),
          przyjazd: minutyZGodziny(przyjazd),
        ),
      ),
  ];

  // Dyżury na 7 dni od [dzien]: planer może liczyć trasę także na jutro
  // (gdy dzisiejszy kurs już odjechał). ID zawiera datę, więc są stałe.
  final dyzury = [
    for (var d = 0; d < dniDyzurowDemo; d++)
      for (final (punkt, od, doG) in _dyzury)
        _dyzurDemo(punkt, DateTime(dzien.year, dzien.month, dzien.day + d), od, doG),
  ];

  return [...rutyny, ...dyzury];
}

/// Na ile dni do przodu dane demo mają dyżury.
const dniDyzurowDemo = 7;

/// ID osoby z danych demo, która pilnuje punktu (dyżurny albo farmaceuta).
String idDyzurnegoDemo(String punkt) => 'demo-dyzurny-$punkt';

Zdarzenie _dyzurDemo(String punkt, DateTime dzien, String od, String doG) {
  final dataId = '${dzien.year}-${dzien.month.toString().padLeft(2, '0')}-${dzien.day.toString().padLeft(2, '0')}';
  return Zdarzenie(
    id: 'demo-dyzur-$punkt-$dataId',
    autor: idDyzurnegoDemo(punkt),
    utworzono: dzien,
    wazneDo: dzien.add(const Duration(days: 1)),
    tresc: TrescDyzur(
      punktId: punkt,
      poczatek: dzien.add(Duration(minutes: minutyZGodziny(od))),
      koniec: dzien.add(Duration(minutes: minutyZGodziny(doG))),
    ),
  );
}

/// Inwentarz demo (finalny_plan.md, rozdział 9): obie apteki mają Letrox 75.
/// Sklep na Saskiej Kępie (P06) ma magazyn żywności i higieny.
/// Wczytywany przy starcie tylko dla punktów z POMOC_APTEKI (patrz main.dart),
/// bo laptop wysyła GOTOWOŚĆ w imieniu każdej apteki ze swojego inwentarza.
const inwentarzDemo = <String, List<PozycjaInwentarza>>{
  'P01': [
    PozycjaInwentarza(idLeku: 'lewotyroksyna', dawka: '75 µg', ilosc: 3),
    PozycjaInwentarza(idLeku: 'salbutamol', dawka: '100 µg', ilosc: 2),
  ],
  'P10': [
    PozycjaInwentarza(idLeku: 'lewotyroksyna', dawka: '75 µg', ilosc: 2),
    PozycjaInwentarza(idLeku: 'metformina', dawka: '500 mg', ilosc: 4),
  ],
  // Magazyn zwykłego punktu: żywność i higiena (nazwy z `ui/lista_artykulow.dart`).
  'P06': [
    PozycjaInwentarza(idLeku: 'woda 1,5 l', dawka: '', ilosc: 12, kategoria: Kategoria.jedzenie),
    PozycjaInwentarza(idLeku: 'chleb', dawka: '', ilosc: 6, kategoria: Kategoria.jedzenie),
    PozycjaInwentarza(idLeku: 'konserwa mięsna', dawka: '', ilosc: 10, kategoria: Kategoria.jedzenie),
    PozycjaInwentarza(idLeku: 'papier toaletowy', dawka: '', ilosc: 8, kategoria: Kategoria.higiena),
    PozycjaInwentarza(idLeku: 'mydło', dawka: '', ilosc: 5, kategoria: Kategoria.higiena),
    PozycjaInwentarza(idLeku: 'pieluchy dla dzieci', dawka: '', ilosc: 3, kategoria: Kategoria.higiena),
  ],
};
