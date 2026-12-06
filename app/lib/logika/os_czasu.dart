// Oś czasu zgłaszającego (zadanie A6; finalny_plan.md, rozdział 5 „Oś czasu
// zgłaszającego” i rozdział 4 „Ograniczenia”). Bez Fluttera.
//
// Apteka potwierdziła → Nadane w aptece X → Kurier potwierdził → W drodze (X → Y)
// → W punkcie Y → … → Gotowe do odbioru w P04 → Odebrane. Każdy etap ma godzinę.
// Do tego szczery komunikat, gdy po 1 h żadna apteka nie potwierdziła albo gdy
// nie ma trasy, i szacowany czas odbioru z pełnej trasy planera.

import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import 'kategorie.dart';
import 'planer.dart';
import 'rutyny.dart';
import 'sztafeta.dart';
import 'wybor_apteki.dart';

/// Po tylu bez GOTOWOŚCI zgłaszający dostaje komunikat „brak apteki”.
const czasNaApteke = Duration(hours: 1);

class EtapOsi {
  final String opis;
  final DateTime kiedy;
  const EtapOsi(this.opis, this.kiedy);

  @override
  String toString() => 'EtapOsi($opis, $kiedy)';
}

class OsCzasu {
  final List<EtapOsi> etapy;

  /// Szczery komunikat dla zgłaszającego (brak apteki, brak trasy) albo null.
  final String? komunikat;

  /// Szacowany czas, od którego paczka będzie do odbioru w punkcie docelowym.
  final DateTime? szacowanyOdbior;

  /// Zgłoszenie zamknięte (odebrane albo anulowane).
  final bool zamknieta;

  const OsCzasu({required this.etapy, this.komunikat, this.szacowanyOdbior, this.zamknieta = false});
}

OsCzasu osCzasu({
  required Iterable<Zdarzenie> zdarzenia,
  required String idZgloszenia,
  required Map<String, PunktPrzekazania> punkty,
  required Planer planer,
  required DateTime teraz,
}) {
  final lista = zdarzenia.toList();
  final zlecenie = zlecenieO(lista, idZgloszenia);
  if (zlecenie == null) return const OsCzasu(etapy: []);
  final cel = (zlecenie.tresc as TrescZlecenie).punktDocelowy;
  String nazwa(String? id) => punkty[id]?.name ?? id ?? '?';

  final rutynyPoId = {for (final z in lista) if (z.tresc is TrescRutyna) z.id: z.tresc as TrescRutyna};
  final cofnieteBiore = {
    for (final z in lista)
      if (z.typ == TypZdarzenia.biore && z.idZgloszenia == idZgloszenia && cofniecie(lista, z) != null) z.id,
  };

  final wlasne = [for (final z in lista) if (z.idZgloszenia == idZgloszenia && z.id != zlecenie.id) z];
  final czasy = {for (final z in wlasne) z.id: _czasNaOsi(z, wlasne)};
  wlasne.sort((a, b) => _wKolejnosci(a, b, czasy));

  final etapy = <EtapOsi>[EtapOsi('Zgłoszono', zlecenie.utworzono)];
  // Leki nadaje apteka, żywność i higienę zwykły punkt.
  final lek = sekcjaKategorii((zlecenie.tresc as TrescZlecenie).kategoria) == Kategoria.leki;
  var potwierdzona = false;
  var nadana = false;
  var zamknieta = false;
  for (final z in wlasne) {
    switch (z.tresc) {
      case TrescOferta() when !potwierdzona:
        potwierdzona = true;
        etapy.add(EtapOsi(lek ? 'Apteka potwierdziła' : 'Punkt potwierdził, że ma to na stanie', z.utworzono));
      case TrescPrzekazane(:final punktId):
        if (!nadana) {
          nadana = true;
          etapy.add(EtapOsi('Nadane w ${lek ? 'aptece' : 'punkcie'} ${nazwa(punktId)}', z.utworzono));
          // Apteka jest punktem docelowym: od razu do odbioru.
          if (punktId == cel) etapy.add(EtapOsi('Gotowe do odbioru w ${nazwa(punktId)}', z.utworzono));
        } else if (punktId == cel) {
          etapy.add(EtapOsi('Gotowe do odbioru w ${nazwa(punktId)}', z.utworzono));
        } else {
          etapy.add(EtapOsi('W punkcie ${nazwa(punktId)}', z.utworzono));
        }
      case TrescBiore(:final zPunktu, :final doPunktu) when !cofnieteBiore.contains(z.id):
        etapy.add(EtapOsi('Kurier potwierdził (${nazwa(zPunktu)} → ${nazwa(doPunktu)})', z.utworzono));
      case TrescOdebrane(:final punktId, :final idKursu):
        final dokad = rutynyPoId[idKursu]?.doPunktu;
        etapy.add(EtapOsi(
          dokad == null ? 'W drodze z ${nazwa(punktId)}' : 'W drodze (${nazwa(punktId)} → ${nazwa(dokad)})',
          z.utworzono,
        ));
      case TrescDostarczone():
        zamknieta = true;
        etapy.add(EtapOsi('Odebrane', z.utworzono));
      case TrescAnulowane():
        zamknieta = true;
        etapy.add(EtapOsi('Anulowane', z.utworzono));
      default:
        break;
    }
  }
  if (zamknieta) return OsCzasu(etapy: etapy, zamknieta: true);

  // Brak apteki: po 1 h ani jednej aktywnej GOTOWOŚCI i nic nie nadano.
  if (!nadana && aktywneGotowosci(lista, idZgloszenia).isEmpty) {
    if (teraz.difference(zlecenie.utworzono) >= czasNaApteke) {
      if (!lek) {
        return OsCzasu(
          etapy: etapy,
          komunikat: 'Żaden punkt jeszcze nie potwierdził, że ma to na stanie. '
              'Zgłoszenie czeka, aż ktoś uzupełni magazyn.',
        );
      }
      final najblizsza = _najblizszaApteka(cel, punkty);
      return OsCzasu(
        etapy: etapy,
        komunikat: 'Żadna apteka jeszcze nie potwierdziła. Nie czekaj'
            '${najblizsza == null ? '' : ': najbliższa apteka to ${najblizsza.name}'}. '
            'W zagrożeniu życia dzwoń na 112.',
      );
    }
    return OsCzasu(etapy: etapy);
  }
  if (cel == null) return OsCzasu(etapy: etapy);

  // Szacunek z pełnej trasy: od punktu, w którym paczka jest albo do którego jedzie.
  // Paczka w punkcie: ta sama trasa, z której sztafeta wyznacza głównego kuriera
  // (wykluczenia, tolerancja spóźnienia, PUNKT_PUSTY), więc oś czasu i kurierzy
  // widzą to samo.
  final stan = stanPaczki(lista, idZgloszenia);
  if (stan is PaczkaWPunkcie && stan.punktId != cel) {
    final przydzial = glownyIRezerwowy(lista, idZgloszenia, teraz: teraz, planer: planer);
    if (przydzial == null || przydzial.brakTrasy) {
      return OsCzasu(
        etapy: etapy,
        komunikat: 'Na razie nie ma trasy z ${nazwa(stan.punktId)} do ${nazwa(cel)}. Paczka poczeka w punkcie, '
            'aż ktoś zapisze pasującą rutynę. W zagrożeniu życia dzwoń na 112.',
      );
    }
    return OsCzasu(etapy: etapy, szacowanyOdbior: przydzial.plan!.szacowanyPrzyjazd);
  }
  final rutyny = rozkladJazdy(lista);
  final dyzury = dyzuryOtwarte(lista);
  final (String? skad, DateTime od) = switch (stan) {
    PaczkaWPunkcie(:final punktId) => (punktId, teraz),
    PaczkaUKuriera(:final idKursu, :final zPunktu) => _celKursu(rutynyPoId[idKursu], zPunktu, teraz),
    _ => (null, teraz),
  };
  if (skad == null) return OsCzasu(etapy: etapy);
  if (skad == cel) {
    final przyjazd = stan is PaczkaUKuriera ? od : null;
    return OsCzasu(etapy: etapy, szacowanyOdbior: przyjazd);
  }
  final plan = planer.zaplanuj(zPunktu: skad, doPunktu: cel, od: od, rutyny: rutyny, dyzury: dyzury);
  if (plan == null) {
    return OsCzasu(
      etapy: etapy,
      komunikat: 'Na razie nie ma trasy z ${nazwa(skad)} do ${nazwa(cel)}. Paczka poczeka w punkcie, '
          'aż ktoś zapisze pasującą rutynę. W zagrożeniu życia dzwoń na 112.',
    );
  }
  return OsCzasu(etapy: etapy, szacowanyOdbior: plan.szacowanyPrzyjazd);
}

/// Kiedy zdarzenie stoi na osi. Zwykle `utworzono`, ale zegary urządzeń mogą
/// się rozjeżdżać (każdy laptop ma własne przesunięcie „+15 min”): „Biorę”
/// kuriera z zegarem do przodu lądowało wtedy na samym dole osi, a kolejne
/// etapy dopisywały się nad nim. Potwierdzenie kuriera stawiamy więc nie
/// później niż wydanie paczki z punktu startowego jego odcinka.
DateTime _czasNaOsi(Zdarzenie z, List<Zdarzenie> wlasne) {
  if (z.tresc case TrescBiore(:final zPunktu, :final idRutyny)) {
    final wydania = [
      for (final w in wlasne)
        if (w.tresc case TrescOdebrane(:final punktId, :final idKursu) when punktId == zPunktu) (w, idKursu),
    ];
    // Najpierw wydanie temu kursowi, a jeśli paczkę wziął ktoś inny, najwcześniejsze z punktu.
    final swoje = [for (final (w, kurs) in wydania) if (idRutyny != null && kurs == idRutyny) w];
    final kotwice = swoje.isNotEmpty ? swoje : [for (final (w, _) in wydania) w];
    if (kotwice.isNotEmpty) {
      final kotwica = kotwice.map((w) => w.utworzono).reduce((a, b) => a.isBefore(b) ? a : b);
      if (kotwica.isBefore(z.utworzono)) return kotwica;
    }
  }
  return z.utworzono;
}

/// Kolejność etapów: po czasie na osi, a w tej samej chwili jak w `stanPaczki`
/// (najpierw wydanie kurierowi, potem przyjęcie w punkcie), na końcu po ID.
/// Wynik nie zależy od kolejności, w jakiej zdarzenia przyszły.
int _wKolejnosci(Zdarzenie a, Zdarzenie b, Map<String, DateTime> czasy) {
  final c = czasy[a.id]!.compareTo(czasy[b.id]!);
  if (c != 0) return c;
  int ranga(Zdarzenie z) => switch (z.tresc) {
        TrescOferta() => 0,
        TrescBiore() => 1,
        TrescOdebrane() => 2,
        TrescPrzekazane() => 3,
        _ => 4,
      };
  final r = ranga(a).compareTo(ranga(b));
  return r != 0 ? r : a.id.compareTo(b.id);
}

/// Dokąd i kiedy dojedzie paczka wydana kurierowi kursu `rutyna` (dziś, wg rozkładu).
(String?, DateTime) _celKursu(TrescRutyna? rutyna, String zPunktu, DateTime teraz) {
  if (rutyna == null) return (null, teraz);
  final przyjazd = DateTime(teraz.year, teraz.month, teraz.day, rutyna.przyjazd ~/ 60, rutyna.przyjazd % 60);
  return (rutyna.doPunktu, przyjazd.isAfter(teraz) ? przyjazd : teraz);
}

PunktPrzekazania? _najblizszaApteka(String? cel, Map<String, PunktPrzekazania> punkty) {
  final polozenie = punkty[cel]?.polozenie;
  if (polozenie == null) return null;
  final apteki = punkty.values.where((p) => p.category == 'apteka').toList()
    ..sort((a, b) {
      final c = odlegloscKm(a.polozenie, polozenie).compareTo(odlegloscKm(b.polozenie, polozenie));
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  return apteki.firstOrNull;
}
