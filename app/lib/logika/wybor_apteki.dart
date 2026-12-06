// Wybór apteki: GOTOWOŚĆ, rezerwacje, termin czekania (finalny_plan.md, rozdział 4).
//
// To samo dotyczy magazynów żywności i higieny w pozostałych punktach: „apteka”
// w nazwach poniżej znaczy „punkt, który ma towar na stanie”.
//
// Czyste funkcje bez Fluttera. Każda apteka liczy sama, z tych samych reguł:
//   1. GOTOWOŚĆ (zdarzenie OFERTA) wysyła, gdy ma dyżur, lek w dostępnej ilości
//      i trasę do punktu docelowego.
//   2. Pierwszeństwo ma apteka najbliżej punktu docelowego (linia prosta, remis:
//      mniejsze ID punktu).
//   3. Czeka min(1 h, 5 min × km) od wysłania własnej GOTOWOŚCI.
//   4. GOTOWOŚĆ bliższej apteki przesuwa termin dalszej na „termin bliższej + 15 min”.
//   5. Po terminie farmaceuta dostaje „Spakuj”; nadanie to PRZEKAZANE w aptece.
//   6. Gdy ktoś inny nadał (albo zgłoszenie się zamknęło), apteka się wycofuje.

import 'package:latlong2/latlong.dart';

import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import 'kategorie.dart';
import 'planer.dart';

const czasNaKilometr = Duration(minutes: 5);
const najdluzszeCzekanie = Duration(hours: 1);
const odstepPoBlizszej = Duration(minutes: 15);

const _odleglosc = Distance();

double odlegloscKm(LatLng a, LatLng b) => _odleglosc.as(LengthUnit.Meter, a, b) / 1000;

/// min(1 h, 5 min × km), zaokrąglone do pełnej minuty.
Duration czasCzekania(double km) {
  final czas = Duration(minutes: (czasNaKilometr.inMinutes * km).round());
  return czas < najdluzszeCzekanie ? czas : najdluzszeCzekanie;
}

/// Zgłoszenie (zdarzenie ZLECENIE) o podanym ID.
Zdarzenie? zlecenieO(Iterable<Zdarzenie> zdarzenia, String idZgloszenia) {
  for (final z in zdarzenia) {
    if (z.id == idZgloszenia && z.tresc is TrescZlecenie) return z;
  }
  return null;
}

/// ID zdarzeń cofniętych przez ich autorów (REZYGNACJA z `idZdarzenia`).
Set<String> _cofniete(Iterable<Zdarzenie> zdarzenia) {
  final autorzy = {for (final z in zdarzenia) z.id: z.autor};
  return {
    for (final z in zdarzenia)
      if (z.tresc case TrescRezygnacja(:final idZdarzenia?))
        if (autorzy[idZdarzenia] == z.autor) idZdarzenia,
  };
}

/// GOTOWOŚCI zgłoszenia, które nie zostały wycofane (oraz te z `mimoWycofania`).
List<Zdarzenie> aktywneGotowosci(Iterable<Zdarzenie> zdarzenia, String idZgloszenia,
    {Set<String> mimoWycofania = const {}}) {
  final cofniete = _cofniete(zdarzenia);
  return [
    for (final z in zdarzenia)
      if (z.typ == TypZdarzenia.oferta &&
          z.idZgloszenia == idZgloszenia &&
          (!cofniete.contains(z.id) || mimoWycofania.contains(z.id)))
        z,
  ];
}

/// REZYGNACJA autora cofająca zdarzenie `z`, albo null.
Zdarzenie? cofniecie(Iterable<Zdarzenie> zdarzenia, Zdarzenie z) {
  for (final r in zdarzenia) {
    if (r.autor != z.autor) continue;
    if (r.tresc case TrescRezygnacja(:final idZdarzenia?) when idZdarzenia == z.id) return r;
  }
  return null;
}

/// Punkt, w którym paczkę zgłoszenia przyjęto jako pierwszy (nadanie), albo null.
/// Pierwsze PRZEKAZANE w ogóle oznacza, że jakaś apteka już nadała.
String? gdzieNadano(Iterable<Zdarzenie> zdarzenia, String idZgloszenia) {
  Zdarzenie? pierwsze;
  for (final z in zdarzenia) {
    if (z.idZgloszenia != idZgloszenia || z.tresc is! TrescPrzekazane) continue;
    // Remis co do chwili: mniejsze ID, żeby każde urządzenie wskazało to samo.
    if (pierwsze == null ||
        z.utworzono.isBefore(pierwsze.utworzono) ||
        (z.utworzono == pierwsze.utworzono && z.id.compareTo(pierwsze.id) < 0)) {
      pierwsze = z;
    }
  }
  return (pierwsze?.tresc as TrescPrzekazane?)?.punktId;
}

bool zamkniete(Iterable<Zdarzenie> zdarzenia, String idZgloszenia) => zdarzenia.any((z) =>
    z.idZgloszenia == idZgloszenia && (z.typ == TypZdarzenia.dostarczone || z.typ == TypZdarzenia.anulowane));

/// Ile opakowań leku apteka obiecała w GOTOWOŚCIACH, których jeszcze nie nadała.
/// Zwalnia je: wycofanie, nadanie (wtedy farmaceuta zdejmuje lek ze stanu),
/// nadanie przez kogoś innego i zamknięcie zgłoszenia.
int rezerwacje(Iterable<Zdarzenie> zdarzenia, {required String aptekaId, required String idLeku, required String dawka}) {
  final lista = zdarzenia.toList();
  final cofniete = _cofniete(lista);
  var suma = 0;
  for (final z in lista) {
    final t = z.tresc;
    if (t is! TrescOferta || t.punktId != aptekaId || cofniete.contains(z.id)) continue;
    final idZgloszenia = z.idZgloszenia;
    if (idZgloszenia == null) continue;
    final zlecenie = zlecenieO(lista, idZgloszenia)?.tresc as TrescZlecenie?;
    // Żywność i higiena nie mają dawki: w inwentarzu to pusty napis.
    if (zlecenie == null || zlecenie.idLeku != idLeku || (zlecenie.dawka ?? '') != dawka) continue;
    if (gdzieNadano(lista, idZgloszenia) != null || zamkniete(lista, idZgloszenia)) continue;
    suma += t.ilosc;
  }
  return suma;
}

/// Czy apteka `aptekaId` ma teraz wysłać GOTOWOŚĆ do zgłoszenia `zlecenie`.
bool czyZglosicGotowosc({
  required Zdarzenie zlecenie,
  required String aptekaId,
  required List<PozycjaInwentarza> inwentarz,
  required Iterable<Zdarzenie> zdarzenia,
  required Map<String, PunktPrzekazania> punkty,
  required List<Rutyna> rutyny,
  required List<Dyzur> dyzury,
  required Planer planer,
  required DateTime teraz,
}) {
  final t = zlecenie.tresc;
  if (t is! TrescZlecenie) return false;
  final lek = sekcjaKategorii(t.kategoria) == Kategoria.leki;
  // Lek musi mieć dawkę; żywność i higiena jej nie mają (w inwentarzu pusty napis).
  final idLeku = t.idLeku, dawka = lek ? t.dawka : (t.dawka ?? ''), cel = t.punktDocelowy;
  if (idLeku == null || dawka == null || cel == null) return false;
  if (!zlecenie.wazneDo.isAfter(teraz)) return false;
  // Leki wydaje tylko apteka, żywność i higienę tylko pozostałe punkty.
  final punkt = punkty[aptekaId];
  if (punkt == null || !mozeWydawac(punkt, t.kategoria) || !punkty.containsKey(cel)) return false;

  final lista = zdarzenia.toList();
  if (gdzieNadano(lista, zlecenie.id) != null || zamkniete(lista, zlecenie.id)) return false;
  // Już raz zgłosiliśmy się do tego zgłoszenia (także wycofana GOTOWOŚĆ: „nie mam”).
  if (lista.any((z) => z.tresc is TrescOferta && z.idZgloszenia == zlecenie.id && (z.tresc as TrescOferta).punktId == aptekaId)) {
    return false;
  }

  if (!dyzury.any((d) => d.punktId == aptekaId && d.trwaW(teraz))) return false;

  final stan = inwentarz.where((p) => p.idLeku == idLeku && p.dawka == dawka).fold(0, (s, p) => s + p.ilosc);
  final dostepne = stan - rezerwacje(lista, aptekaId: aptekaId, idLeku: idLeku, dawka: dawka);
  if (dostepne < t.ilosc) return false;

  if (aptekaId == cel) return true;
  return planer.zaplanuj(zPunktu: aptekaId, doPunktu: cel, od: teraz, rutyny: rutyny, dyzury: dyzury) != null;
}

/// Terminy aktywnych GOTOWOŚCI zgłoszenia: ID punktu-apteki -> chwila, po której
/// ta apteka dostaje „Spakuj”. Apteki od najbliższej punktu docelowego; każda
/// czeka swoje, ale nie krócej niż „termin bliższej + 15 min”.
/// `mimoWycofania`: GOTOWOŚCI liczone tak, jakby nie były wycofane.
Map<String, DateTime> terminyAptek({
  required Iterable<Zdarzenie> zdarzenia,
  required String idZgloszenia,
  required Map<String, PunktPrzekazania> punkty,
  Set<String> mimoWycofania = const {},
}) {
  final lista = zdarzenia.toList();
  final cel = (zlecenieO(lista, idZgloszenia)?.tresc as TrescZlecenie?)?.punktDocelowy;
  final polozenieCelu = punkty[cel]?.polozenie;
  if (polozenieCelu == null) return {};

  // Najwcześniejsza aktywna GOTOWOŚĆ każdej apteki.
  final wyslana = <String, DateTime>{};
  for (final z in aktywneGotowosci(lista, idZgloszenia, mimoWycofania: mimoWycofania)) {
    final id = (z.tresc as TrescOferta).punktId;
    final punkt = punkty[id];
    if (punkt == null) continue;
    final dotychczas = wyslana[id];
    if (dotychczas == null || z.utworzono.isBefore(dotychczas)) wyslana[id] = z.utworzono;
  }

  final km = {for (final id in wyslana.keys) id: odlegloscKm(punkty[id]!.polozenie, polozenieCelu)};
  final kolejnosc = wyslana.keys.toList()
    ..sort((a, b) {
      final c = km[a]!.compareTo(km[b]!);
      return c != 0 ? c : a.compareTo(b);
    });

  final terminy = <String, DateTime>{};
  DateTime? poprzedni;
  for (final id in kolejnosc) {
    var termin = wyslana[id]!.add(czasCzekania(km[id]!));
    if (poprzedni != null) {
      final poBlizszej = poprzedni.add(odstepPoBlizszej);
      if (poBlizszej.isAfter(termin)) termin = poBlizszej;
    }
    terminy[id] = termin;
    poprzedni = termin;
  }
  return terminy;
}

/// Co aplikacja apteki ma zrobić ze swoją GOTOWOŚCIĄ.
sealed class StanGotowosci {
  const StanGotowosci();
}

/// Czekamy, aż bliższe apteki zdążą nadać.
class CzekajDo extends StanGotowosci {
  final DateTime termin;
  const CzekajDo(this.termin);
}

/// Termin minął, nikt nie nadał: farmaceuta pakuje.
class Spakuj extends StanGotowosci {
  const Spakuj();
}

/// Nadaliśmy (PRZEKAZANE w naszej aptece). Koniec.
class Nadane extends StanGotowosci {
  const Nadane();
}

/// GOTOWOŚĆ do wycofania albo już wycofana: ktoś inny nadał, zgłoszenie się
/// zamknęło albo farmaceuta kliknął „Nie mam”.
class Wycofaj extends StanGotowosci {
  /// Farmaceuta dostał już „Spakuj”, więc mógł spakować lek:
  /// pokazujemy „Nie wysyłaj, odłóż na półkę”.
  final bool odlozNaPolke;

  /// REZYGNACJA jest już zapisana (automat nie musi jej tworzyć).
  final bool juzWycofana;

  const Wycofaj({required this.odlozNaPolke, required this.juzWycofana});
}

/// Stan GOTOWOŚCI `gotowosc` (zdarzenie OFERTA tej apteki) w chwili `teraz`.
StanGotowosci stanGotowosci({
  required Zdarzenie gotowosc,
  required Iterable<Zdarzenie> zdarzenia,
  required Map<String, PunktPrzekazania> punkty,
  required DateTime teraz,
}) {
  final lista = zdarzenia.toList();
  final aptekaId = (gotowosc.tresc as TrescOferta).punktId;
  final idZgloszenia = gotowosc.idZgloszenia!;

  final nadanoW = gdzieNadano(lista, idZgloszenia);
  // Ta apteka nadała, nawet jeśli nie pierwsza (obie nie wiedziały o sobie):
  // paczka już wyszła, „Nie wysyłaj” nie ma sensu, a wycofanie GOTOWOŚCI też nie.
  final nadalismy = lista.any((z) =>
      z.idZgloszenia == idZgloszenia && z.tresc is TrescPrzekazane && (z.tresc as TrescPrzekazane).punktId == aptekaId);
  if (nadanoW == aptekaId || nadalismy) return const Nadane();

  // Termin liczony tak, jakby nasza GOTOWOŚĆ była aktywna: po wycofaniu trzeba
  // wiedzieć, czy farmaceuta zdążył dostać „Spakuj”.
  final termin = terminyAptek(
    zdarzenia: lista,
    idZgloszenia: idZgloszenia,
    punkty: punkty,
    mimoWycofania: {gotowosc.id},
  )[aptekaId];
  final ktosNadalAlboKoniec = nadanoW != null || zamkniete(lista, idZgloszenia);

  final wycofanie = cofniecie(lista, gotowosc);
  if (wycofanie != null) {
    // Po „Nie mam” nic nie odkładamy; po wycofaniu automatycznym tylko wtedy,
    // gdy „Spakuj” przyszło przed wycofaniem.
    final odloz = ktosNadalAlboKoniec && termin != null && !wycofanie.utworzono.isBefore(termin);
    return Wycofaj(odlozNaPolke: odloz, juzWycofana: true);
  }
  if (termin == null) return const Wycofaj(odlozNaPolke: false, juzWycofana: false);

  final poTerminie = !teraz.isBefore(termin);
  if (ktosNadalAlboKoniec) return Wycofaj(odlozNaPolke: poTerminie, juzWycofana: false);
  return poTerminie ? const Spakuj() : CzekajDo(termin);
}
