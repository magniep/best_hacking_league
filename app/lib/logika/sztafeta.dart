// WSPÓLNY KONTRAKT (osoba B → osoba A): stan paczki ze zdarzeń dyżurnych.
// finalny_plan.md, rozdział 5 („Pojęcia”), docs/podzial-pracy.md („Punkty styku”).
//
// Ruch paczki zapisuje tylko dyżurny punktu:
//   PRZEKAZANE w X  -> paczka leży w punkcie X (w aptece: nadana),
//   ODEBRANE z X    -> paczkę ma kurier danego kursu, jedzie z X,
//   DOSTARCZONE     -> wydana zgłaszającemu na hasło, koniec.
//
// Tu jest też miejsce na resztę logiki osoby B (główny i rezerwowy kurier,
// zapowiedzi, „Do wydania”), jako czyste funkcje bez Fluttera.

import '../dane/zdarzenie.dart';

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
