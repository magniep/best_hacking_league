// WSPÓLNY KONTRAKT (osoba B → osoba A): stan paczki ze zdarzeń dyżurnych.
// finalny_plan.md, rozdział 5 („Pojęcia”), podzial-pracy.md („Punkty styku”).
//
// Ruch paczki zapisuje tylko dyżurny punktu:
//   PRZEKAZANE w X  -> paczka leży w punkcie X (w aptece: nadana),
//   ODEBRANE z X    -> paczkę ma kurier danego kursu, jedzie z X,
//   DOSTARCZONE     -> wydana zgłaszającemu na hasło, koniec.
//
// Tu jest też miejsce na resztę logiki osoby B (główny i rezerwowy kurier,
// zapowiedzi, „Do wydania”), jako czyste funkcje bez Fluttera.

import '../dane/model.dart';
import '../dane/zdarzenie.dart';
import 'planer.dart';
import 'rutyny.dart';

/// Gdzie jest paczka zgłoszenia; liczy go `stanPaczki` ze zdarzeń dyżurnych.
sealed class StanPaczki {
  const StanPaczki();
}

/// Nikt jeszcze nie przyjął paczki do żadnego punktu (apteka jeszcze nie nadała).
class PaczkaNieNadana extends StanPaczki {
  const PaczkaNieNadana();
}

class PaczkaWPunkcie extends StanPaczki {
  final String punktId;
  final String kodPaczki;

  /// Od kiedy leży w punkcie (czas zdarzenia PRZEKAZANE).
  final DateTime od;

  const PaczkaWPunkcie({required this.punktId, required this.kodPaczki, required this.od});
}

class PaczkaUKuriera extends StanPaczki {
  /// Punkt, z którego dyżurny wydał paczkę.
  final String zPunktu;
  final String kodPaczki;

  /// ID rutyny (kursu), której kurierowi wydano paczkę. Null w starych zdarzeniach.
  final String? idKursu;
  final DateTime od;

  const PaczkaUKuriera({required this.zPunktu, required this.kodPaczki, required this.idKursu, required this.od});
}

class PaczkaDostarczona extends StanPaczki {
  final String punktId;
  final DateTime kiedy;

  const PaczkaDostarczona({required this.punktId, required this.kiedy});
}

/// Stan paczki zgłoszenia `idZgloszenia`.
///
/// DOSTARCZONE wygrywa zawsze. Poza tym liczy się ostatni ruch według czasu
/// utworzenia; przy równym czasie PRZEKAZANE jest po ODEBRANE (paczka najpierw
/// wyjeżdża, potem dociera). Zegary dyżurnych mogą się rozjeżdżać o minuty,
/// a odcinek trwa dłużej, więc kolejność wystarcza na MVP.
StanPaczki stanPaczki(Iterable<Zdarzenie> zdarzenia, String idZgloszenia) {
  Zdarzenie? ostatni;
  for (final z in zdarzenia) {
    if (z.idZgloszenia != idZgloszenia) continue;
    switch (z.tresc) {
      case TrescDostarczone(:final punktId):
        return PaczkaDostarczona(punktId: punktId, kiedy: z.utworzono);
      case TrescPrzekazane() || TrescOdebrane():
        if (ostatni == null || _pozniej(z, ostatni)) ostatni = z;
      default:
        break;
    }
  }
  return switch (ostatni?.tresc) {
    TrescPrzekazane(:final punktId, :final kodPaczki) =>
      PaczkaWPunkcie(punktId: punktId, kodPaczki: kodPaczki, od: ostatni!.utworzono),
    TrescOdebrane(:final punktId, :final kodPaczki, :final idKursu) =>
      PaczkaUKuriera(zPunktu: punktId, kodPaczki: kodPaczki, idKursu: idKursu, od: ostatni!.utworzono),
    _ => const PaczkaNieNadana(),
  };
}

bool _pozniej(Zdarzenie a, Zdarzenie b) {
  final c = a.utworzono.compareTo(b.utworzono);
  if (c != 0) return c > 0;
  final kolejnosc = a.tresc is TrescPrzekazane ? 1 : 0;
  final kolejnoscB = b.tresc is TrescPrzekazane ? 1 : 0;
  if (kolejnosc != kolejnoscB) return kolejnosc > kolejnoscB;
  return a.id.compareTo(b.id) > 0;
}

// ---------------------------------------------------------------------------
// Główny i rezerwowy kurier, zapowiedzi, „Do wydania” (osoba B).
// finalny_plan.md, rozdział 5. Każdy telefon liczy to sam z tych samych zdarzeń,
// więc wszyscy wskażą tych samych kurierów.
// ---------------------------------------------------------------------------

/// Tolerancja na spóźnienie kuriera: kurs liczy się jeszcze 30 min po odjeździe.
/// Potem znika z obliczeń i wszyscy sami wyznaczają nowego głównego.
const tolerancjaSpoznienia = Duration(minutes: 30);

/// Zapowiedzi dalszych odcinków pokazujemy na tyle do przodu.
const oknoZapowiedzi = Duration(hours: 24);

DateTime _polnoc(DateTime t) => DateTime(t.year, t.month, t.day);

/// Zgłoszenia zamknięte: DOSTARCZONE albo ANULOWANE.
Set<String> zamknieteZgloszenia(Iterable<Zdarzenie> zdarzenia) => {
      for (final z in zdarzenia)
        if (z.idZgloszenia != null && (z.typ == TypZdarzenia.dostarczone || z.typ == TypZdarzenia.anulowane))
          z.idZgloszenia!,
    };

/// Otwarte zgłoszenia: ID zgłoszenia -> treść ZLECENIA.
Map<String, TrescZlecenie> otwarteZgloszenia(Iterable<Zdarzenie> zdarzenia) {
  final zamkniete = zamknieteZgloszenia(zdarzenia);
  return {
    for (final z in zdarzenia)
      if (z.tresc is TrescZlecenie && !zamkniete.contains(z.id)) z.id: z.tresc as TrescZlecenie,
  };
}

/// Dyżury, które naprawdę trwają: bez wycofanych przez autora, a dyżur, w którym
/// kurier zgłosił „Nikogo nie ma” (PUNKT_PUSTY), kończy się w tej chwili.
List<Dyzur> dyzuryOtwarte(Iterable<Zdarzenie> zdarzenia) {
  final wycofane = <(String, String)>{
    for (final z in zdarzenia)
      if (z.tresc case TrescRezygnacja(:final idZdarzenia?)) (z.autor, idZdarzenia),
  };
  final puste = [
    for (final z in zdarzenia)
      if (z.tresc case TrescPunktPusty(:final punktId)) (punktId, z.utworzono),
  ];
  final wynik = <Dyzur>[];
  for (final z in zdarzenia) {
    if (z.typ != TypZdarzenia.dyzur || wycofane.contains((z.autor, z.id))) continue;
    final d = Dyzur.zZdarzenia(z);
    var koniec = d.koniec;
    for (final (punkt, kiedy) in puste) {
      if (punkt == d.punktId && d.trwaW(kiedy) && kiedy.isBefore(koniec)) koniec = kiedy;
    }
    wynik.add(Dyzur(id: d.id, autor: d.autor, punktId: d.punktId, poczatek: d.poczatek, koniec: koniec));
  }
  return wynik;
}

/// Kursy, na które kurier kliknął „Nie dam rady” dla danego zgłoszenia:
/// (podpis rutyny, dzień). Liczy się tylko rezygnacja autora rutyny.
Set<(String, DateTime)> wykluczoneKursy(
  Iterable<Zdarzenie> zdarzenia,
  String idZgloszenia,
  Map<String, Rutyna> rutyny,
) =>
    {
      for (final z in zdarzenia)
        if (z.idZgloszenia == idZgloszenia)
          if (z.tresc case TrescRezygnacja(:final idKursu?, :final dzien?))
            if (rutyny[idKursu] == null || rutyny[idKursu]!.autor == z.autor)
              (rutyny[idKursu] == null ? idKursu : podpisRutyny(rutyny[idKursu]!), _polnoc(dzien)),
    };

/// Kto bierze paczkę z punktu, w którym teraz leży.
class Przydzial {
  final String idZgloszenia;
  final TrescZlecenie zlecenie;

  /// Gdzie leży paczka i od kiedy.
  final PaczkaWPunkcie paczka;

  /// Pełna trasa do punktu docelowego (do szacunku). Null = brak trasy.
  final PlanTrasy? plan;

  /// Pierwszy odcinek trasy wyznaczonej bez rutyny kursu głównego,
  /// z odjazdem tego samego dnia co główny.
  final OdcinekPlanu? rezerwowy;

  const Przydzial({
    required this.idZgloszenia,
    required this.zlecenie,
    required this.paczka,
    required this.plan,
    required this.rezerwowy,
  });

  /// Jedyny wiążący odcinek.
  OdcinekPlanu? get glowny => plan?.najblizszy;
  bool get brakTrasy => plan == null;
  String get kodPaczki => paczka.kodPaczki;
}

/// Główny i rezerwowy kurier dla paczki zgłoszenia [idZgloszenia].
///
/// Null, gdy zgłoszenie jest zamknięte albo nieznane, paczka nie leży w żadnym
/// punkcie (nienadana, u kuriera) albo leży już w punkcie docelowym (czeka na
/// odbiór na hasło). Gdy trasy nie ma, zwraca [Przydzial] z `plan == null`.
Przydzial? glownyIRezerwowy(
  Iterable<Zdarzenie> zdarzenia,
  String idZgloszenia, {
  required DateTime teraz,
  required Planer planer,
}) {
  final lista = zdarzenia is List<Zdarzenie> ? zdarzenia : zdarzenia.toList();
  final zlecenie = otwarteZgloszenia(lista)[idZgloszenia];
  if (zlecenie == null) return null;
  return _przydzial(lista, idZgloszenia, zlecenie, _Rozklad(lista), teraz, planer);
}

/// Przydziały dla wszystkich paczek leżących w punktach (poza docelowymi).
List<Przydzial> wszystkiePrzydzialy(
  Iterable<Zdarzenie> zdarzenia, {
  required DateTime teraz,
  required Planer planer,
}) {
  final lista = zdarzenia.toList();
  final rozklad = _Rozklad(lista);
  return [
    for (final MapEntry(key: id, value: zlecenie) in otwarteZgloszenia(lista).entries)
      if (_przydzial(lista, id, zlecenie, rozklad, teraz, planer) case final p?) p,
  ]..sort((a, b) => a.idZgloszenia.compareTo(b.idZgloszenia));
}

/// Wspólne wejście obliczeń, liczone raz dla wszystkich paczek.
class _Rozklad {
  _Rozklad(List<Zdarzenie> zdarzenia)
      : rutyny = rozkladJazdy(zdarzenia),
        wszystkieRutyny = rutynyPoId(zdarzenia),
        dyzury = dyzuryOtwarte(zdarzenia);

  final List<Rutyna> rutyny;
  final Map<String, Rutyna> wszystkieRutyny;
  final List<Dyzur> dyzury;
}

Przydzial? _przydzial(
  List<Zdarzenie> zdarzenia,
  String idZgloszenia,
  TrescZlecenie zlecenie,
  _Rozklad rozklad,
  DateTime teraz,
  Planer planer,
) {
  final cel = zlecenie.punktDocelowy;
  final stan = stanPaczki(zdarzenia, idZgloszenia);
  if (cel == null || stan is! PaczkaWPunkcie || stan.punktId == cel) return null;

  final wykluczone = wykluczoneKursy(zdarzenia, idZgloszenia, rozklad.wszystkieRutyny);
  bool nieDaRady(Rutyna r, DateTime dzien) => wykluczone.contains((podpisRutyny(r), _polnoc(dzien)));

  // Punkty, w których paczka już była: trasa do nich nie wraca (inaczej po wypadnięciu
  // kurierów paczka potrafi krążyć tam i z powrotem). Gdy bez nich trasy nie ma, wolno wrócić.
  final odwiedzone = {
    for (final z in zdarzenia)
      if (z.idZgloszenia == idZgloszenia && z.tresc is TrescPrzekazane) (z.tresc as TrescPrzekazane).punktId,
  };
  bool wraca(Rutyna r) => odwiedzone.contains(r.doPunktu);

  // Kurs liczy się od „teraz − tolerancja” (kurier może się spóźnić), ale nie wcześniej
  // niż paczka dotarła do punktu: kto odjechał przed nią, nie mógł jej zabrać.
  final odKiedy = teraz.subtract(tolerancjaSpoznienia);
  final od = odKiedy.isBefore(stan.od) ? stan.od : odKiedy;

  PlanTrasy? zaplanuj(WykluczKurs wyklucz) =>
      planer.zaplanuj(
        zPunktu: stan.punktId,
        doPunktu: cel,
        od: od,
        rutyny: rozklad.rutyny,
        dyzury: rozklad.dyzury,
        wyklucz: (r, d) => wyklucz(r, d) || wraca(r),
      ) ??
      planer.zaplanuj(
        zPunktu: stan.punktId,
        doPunktu: cel,
        od: od,
        rutyny: rozklad.rutyny,
        dyzury: rozklad.dyzury,
        wyklucz: wyklucz,
      );

  final plan = zaplanuj(nieDaRady);
  final glowny = plan?.najblizszy;
  // Rezerwowy ratuje bieżący odcinek, gdy główny nie przyjdzie: to inna rutyna
  // niż główna (nie „ten sam kurier jutro”) i odjazd tego samego dnia.
  final podpisGlownego = glowny == null ? null : podpisRutyny(glowny.rutyna);
  final zapas = glowny == null
      ? null
      : zaplanuj((r, d) => nieDaRady(r, d) || podpisRutyny(r) == podpisGlownego || _polnoc(d) != glowny.dzien);
  return Przydzial(
    idZgloszenia: idZgloszenia,
    zlecenie: zlecenie,
    paczka: stan,
    plan: plan,
    rezerwowy: zapas?.najblizszy,
  );
}

// ---------------------------------------------------------------------------
// Widok kuriera
// ---------------------------------------------------------------------------

enum RolaKuriera {
  /// „Jutro o 12:15 jedziesz z P02 do P03. Zabierzesz paczkę?” – Biorę / Nie dam rady.
  glowny,

  /// „Zapasowo: jeśli o 12:30 w P02 będzie leżeć paczka, weź ją do P03.”
  rezerwowy,

  /// „Prawdopodobnie o 16:00 w P03 będzie paczka na Twoją trasę. Zajrzyj.”
  zapowiedz,
}

/// Jedno powiadomienie dla kuriera.
class PowiadomienieKuriera {
  final RolaKuriera rola;
  final String idZgloszenia;
  final TrescZlecenie zlecenie;

  /// Kod paczki; null w zapowiedzi, gdy paczka jest jeszcze u kuriera
  /// poprzedniego odcinka i kod nie jest pewny.
  final String? kodPaczki;

  /// Mój kurs, którego dotyczy.
  final OdcinekPlanu odcinek;

  /// Czy kliknąłem już „Biorę” na ten kurs (tylko dla głównego).
  final bool potwierdzone;

  const PowiadomienieKuriera({
    required this.rola,
    required this.idZgloszenia,
    required this.zlecenie,
    required this.kodPaczki,
    required this.odcinek,
    this.potwierdzone = false,
  });
}

/// Kursy, na które [autor] kliknął „Biorę” (i nie cofnął): (zgłoszenie, podpis, dzień).
Set<(String, String, DateTime)> _mojeBiore(List<Zdarzenie> zdarzenia, String autor, Map<String, Rutyna> rutyny) {
  final cofniete = {
    for (final z in zdarzenia)
      if (z.autor == autor)
        if (z.tresc case TrescRezygnacja(:final idZdarzenia?)) idZdarzenia,
  };
  return {
    for (final z in zdarzenia)
      if (z.autor == autor && z.idZgloszenia != null && !cofniete.contains(z.id))
        if (z.tresc case TrescBiore(:final idRutyny?, :final odbior))
          if (rutyny[idRutyny] case final r?) (z.idZgloszenia!, podpisRutyny(r), _polnoc(odbior)),
  };
}

/// Powiadomienia dla kuriera [autor]: kursy główne i rezerwowe na jego rutynach
/// oraz zapowiedzi dalszych odcinków w ciągu 24 h. Najpierw najwcześniejsze.
/// Inni wożą te same dane po cichu.
List<PowiadomienieKuriera> powiadomieniaKuriera(
  Iterable<Zdarzenie> zdarzenia, {
  required String autor,
  required DateTime teraz,
  required Planer planer,
}) {
  final lista = zdarzenia.toList();
  final rozklad = _Rozklad(lista);
  final biore = _mojeBiore(lista, autor, rozklad.wszystkieRutyny);
  final wynik = <PowiadomienieKuriera>[];

  for (final p in wszystkiePrzydzialy(lista, teraz: teraz, planer: planer)) {
    final glowny = p.glowny;
    if (glowny != null && glowny.rutyna.autor == autor) {
      wynik.add(PowiadomienieKuriera(
        rola: RolaKuriera.glowny,
        idZgloszenia: p.idZgloszenia,
        zlecenie: p.zlecenie,
        kodPaczki: p.kodPaczki,
        odcinek: glowny,
        potwierdzone: biore.contains((p.idZgloszenia, podpisRutyny(glowny.rutyna), glowny.dzien)),
      ));
    }
    final zapas = p.rezerwowy;
    if (zapas != null && zapas.rutyna.autor == autor) {
      wynik.add(PowiadomienieKuriera(
        rola: RolaKuriera.rezerwowy,
        idZgloszenia: p.idZgloszenia,
        zlecenie: p.zlecenie,
        kodPaczki: p.kodPaczki,
        odcinek: zapas,
      ));
    }
  }

  wynik.addAll(zapowiedzi(lista, autor: autor, teraz: teraz, planer: planer));
  wynik.sort((a, b) {
    final c = a.odcinek.odjazd.compareTo(b.odcinek.odjazd);
    return c != 0 ? c : a.rola.index.compareTo(b.rola.index);
  });
  return wynik;
}

/// Zapowiedzi dla [autor]: jego kursy na dalszych odcinkach tras (poza pierwszym,
/// wiążącym), odjeżdżające w ciągu 24 h. Niczego nie wiążą. Dla paczki u kuriera
/// trasa liczy się od końca jego odcinka, więc wszystkie jej odcinki są zapowiedziami.
List<PowiadomienieKuriera> zapowiedzi(
  Iterable<Zdarzenie> zdarzenia, {
  required String autor,
  required DateTime teraz,
  required Planer planer,
}) {
  final lista = zdarzenia.toList();
  final rozklad = _Rozklad(lista);
  final wynik = <PowiadomienieKuriera>[];

  void dodaj(String id, TrescZlecenie zlecenie, String? kod, Iterable<OdcinekPlanu> odcinki) {
    for (final o in odcinki) {
      if (o.rutyna.autor != autor) continue;
      if (o.odjazd.isBefore(teraz) || o.odjazd.isAfter(teraz.add(oknoZapowiedzi))) continue;
      wynik.add(PowiadomienieKuriera(
        rola: RolaKuriera.zapowiedz,
        idZgloszenia: id,
        zlecenie: zlecenie,
        kodPaczki: kod,
        odcinek: o,
      ));
    }
  }

  for (final MapEntry(key: id, value: zlecenie) in otwarteZgloszenia(lista).entries) {
    final cel = zlecenie.punktDocelowy;
    if (cel == null) continue;
    switch (stanPaczki(lista, id)) {
      case PaczkaWPunkcie(:final kodPaczki):
        final plan = _przydzial(lista, id, zlecenie, rozklad, teraz, planer)?.plan;
        if (plan != null) dodaj(id, zlecenie, kodPaczki, plan.odcinki.skip(1));
      case PaczkaUKuriera(:final idKursu?, :final od, :final kodPaczki):
        final kurs = rozklad.wszystkieRutyny[idKursu];
        if (kurs == null || kurs.doPunktu == cel) continue;
        final przyjazd = _przyjazdKursu(kurs, od);
        final wykluczone = wykluczoneKursy(lista, id, rozklad.wszystkieRutyny);
        final plan = planer.zaplanuj(
          zPunktu: kurs.doPunktu,
          doPunktu: cel,
          od: przyjazd.isAfter(teraz) ? przyjazd : teraz,
          rutyny: rozklad.rutyny,
          dyzury: rozklad.dyzury,
          // „Nie dam rady” na dalszy odcinek: ten kurier nie dostaje zapowiedzi.
          wyklucz: (r, d) => wykluczone.contains((podpisRutyny(r), _polnoc(d))),
        );
        if (plan != null) dodaj(id, zlecenie, kodPaczki, plan.odcinki);
      default:
        break;
    }
  }
  return wynik;
}

/// Przyjazd kursu [kurs], którego kurierowi wydano paczkę w chwili [wydano].
/// Kurs to ten odjazd (wczoraj albo dziś), który jest najbliżej wydania: dyżurny
/// wydaje w okolicy odjazdu, także po czasie (tolerancja spóźnienia) i po północy.
DateTime _przyjazdKursu(Rutyna kurs, DateTime wydano) {
  final dzis = _polnoc(wydano);
  final odjazdy = [kurs.odjazdW(dzis.subtract(const Duration(days: 1))), kurs.odjazdW(dzis)];
  odjazdy.sort((a, b) => a.difference(wydano).abs().compareTo(b.difference(wydano).abs()));
  final trwa = (kurs.przyjazd - kurs.odjazd) % (24 * 60);
  return odjazdy.first.add(Duration(minutes: trwa));
}

// ---------------------------------------------------------------------------
// Widok dyżurnego
// ---------------------------------------------------------------------------

/// Paczka, która leży w punkcie.
class PaczkaWPunkcieOpis {
  final String idZgloszenia;
  final TrescZlecenie zlecenie;
  final PaczkaWPunkcie stan;

  const PaczkaWPunkcieOpis({required this.idZgloszenia, required this.zlecenie, required this.stan});

  /// Leży w punkcie docelowym: czeka na zgłaszającego (wydanie na hasło).
  bool get doOdbioru => zlecenie.punktDocelowy == stan.punktId;
}

/// „W punkcie”: wszystko, co powinno teraz leżeć w punkcie [punktId] (K10),
/// najdłużej leżące na górze.
List<PaczkaWPunkcieOpis> paczkiWPunkcie(Iterable<Zdarzenie> zdarzenia, String punktId) {
  final lista = zdarzenia.toList();
  return [
    for (final MapEntry(key: id, value: zlecenie) in otwarteZgloszenia(lista).entries)
      if (stanPaczki(lista, id) case final PaczkaWPunkcie s when s.punktId == punktId)
        PaczkaWPunkcieOpis(idZgloszenia: id, zlecenie: zlecenie, stan: s),
  ]..sort((a, b) => a.stan.od.compareTo(b.stan.od));
}

/// „Do wydania”: paczki z punktu [punktId], które jadą dalej, z kursem głównym
/// i rezerwowym (albo „brak trasy”).
List<Przydzial> doWydania(
  Iterable<Zdarzenie> zdarzenia,
  String punktId, {
  required DateTime teraz,
  required Planer planer,
}) =>
    [
      for (final p in wszystkiePrzydzialy(zdarzenia, teraz: teraz, planer: planer))
        if (p.paczka.punktId == punktId) p,
    ];

/// Kursy odjeżdżające z [punktId] teraz: od 30 min temu do [naprzod] w przód.
/// Z tej listy dyżurny wybiera kurs kuriera, który stoi przed nim (ODEBRANE z `idKursu`).
List<OdcinekPlanu> kursyZPunktu(
  Iterable<Zdarzenie> zdarzenia,
  String punktId, {
  required DateTime teraz,
  Duration naprzod = const Duration(hours: 3),
}) {
  final od = teraz.subtract(tolerancjaSpoznienia);
  return [
    for (final k in kursyOd(rozkladJazdy(zdarzenia), od, dni: 1))
      if (k.zPunktu == punktId && !k.odjazd.isAfter(teraz.add(naprzod))) k,
  ]..sort((a, b) {
      final c = a.odjazd.compareTo(b.odjazd);
      return c != 0 ? c : a.idKursu.compareTo(b.idKursu);
    });
}

/// Punkt, w którym [autor] ma dyżur: trwający teraz (także nocny, zaczęty wczoraj),
/// a jeśli takiego nie ma, najbliższy dzisiejszy, który jeszcze się nie skończył.
/// Null, gdy brak.
String? mojPunkt(Iterable<Zdarzenie> zdarzenia, {required String autor, required DateTime teraz}) {
  final moje = [
    for (final d in dyzuryOtwarte(zdarzenia))
      if (d.autor == autor && teraz.isBefore(d.koniec) && (d.trwaW(teraz) || _polnoc(d.poczatek) == _polnoc(teraz))) d,
  ]..sort((a, b) => a.poczatek.compareTo(b.poczatek));
  for (final d in moje) {
    if (d.trwaW(teraz)) return d.punktId;
  }
  return moje.firstOrNull?.punktId;
}

/// Otwarte teraz punkty (trwa dyżur), z ich godziną zamknięcia.
Map<String, DateTime> otwartePunkty(Iterable<Zdarzenie> zdarzenia, DateTime teraz) {
  final wynik = <String, DateTime>{};
  for (final d in dyzuryOtwarte(zdarzenia)) {
    if (!d.trwaW(teraz)) continue;
    final dotychczas = wynik[d.punktId];
    if (dotychczas == null || d.koniec.isAfter(dotychczas)) wynik[d.punktId] = d.koniec;
  }
  return wynik;
}
