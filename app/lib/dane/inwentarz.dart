// Inwentarz apteki albo magazynu punktu: co punkt ma na stanie (finalny_plan.md,
// rozdział 4). Apteka trzyma leki, pozostałe punkty żywność i higienę.
//
// Inwentarz NIE jest zdarzeniem i nie krąży po sieci: zostaje na urządzeniu
// apteki. W danych pojawi się tylko GOTOWOŚĆ do konkretnego zgłoszenia
// (zdarzenie OFERTA), gdy dojdzie logika wyboru apteki. Rezerwacje będą
// liczone z tych zdarzeń, więc tu trzymamy tylko stan.
//
// Na demo w pamięci, jak magazyn zdarzeń: znika po zamknięciu aplikacji.

import 'package:flutter/foundation.dart';

import 'model.dart';

class Inwentarz extends ChangeNotifier {
  /// ID punktu (apteki albo magazynu) -> (klucz pozycji -> pozycja).
  final Map<String, Map<String, PozycjaInwentarza>> _apteki = {};

  List<PozycjaInwentarza> pozycje(String aptekaId) =>
      (_apteki[aptekaId]?.values.toList() ?? <PozycjaInwentarza>[])..sort((a, b) => a.klucz.compareTo(b.klucz));

  /// Dodaje opakowania do stanu (ten sam lek i dawka sumują się).
  void dodaj(String aptekaId, PozycjaInwentarza nowa) {
    final apteka = _apteki.putIfAbsent(aptekaId, () => {});
    final stara = apteka[nowa.klucz];
    apteka[nowa.klucz] = nowa.zIloscia((stara?.ilosc ?? 0) + nowa.ilosc);
    notifyListeners();
  }

  /// „Skończył się”: usuwa pozycję ze stanu.
  void skonczylSie(String aptekaId, String klucz) {
    if (_apteki[aptekaId]?.remove(klucz) != null) notifyListeners();
  }

  /// Apteki, dla których to urządzenie prowadzi inwentarz (i w których imieniu
  /// automat wysyła GOTOWOŚĆ).
  Map<String, List<PozycjaInwentarza>> migawka() => {
        for (final e in _apteki.entries)
          if (e.value.isNotEmpty) e.key: pozycje(e.key),
      };

  /// Punkty (apteki i magazyny), których inwentarz to urządzenie kiedykolwiek
  /// prowadziło, także gdy wszystko już się skończyło. Od tego zależy, czy
  /// ekran startowy pokazuje przycisk „Apteka” albo „Magazyn punktu”.
  Set<String> get punkty => _apteki.keys.toSet();

  /// Dodaje wiele pozycji naraz (np. inwentarz demo przy starcie).
  void dodajWiele(String aptekaId, Iterable<PozycjaInwentarza> nowe) {
    for (final p in nowe) {
      final apteka = _apteki.putIfAbsent(aptekaId, () => {});
      apteka[p.klucz] = p.zIloscia((apteka[p.klucz]?.ilosc ?? 0) + p.ilosc);
    }
    notifyListeners();
  }

  /// Zdejmuje opakowania ze stanu (paczka nadana). Pozycja z zerem znika.
  void zdejmij(String aptekaId, String idLeku, String dawka, int ilosc) {
    final apteka = _apteki[aptekaId];
    final klucz = '$idLeku|$dawka';
    final stara = apteka?[klucz];
    if (apteka == null || stara == null) return;
    final zostaje = stara.ilosc - ilosc;
    if (zostaje > 0) {
      apteka[klucz] = stara.zIloscia(zostaje);
    } else {
      apteka.remove(klucz);
    }
    notifyListeners();
  }

  /// Ile opakowań danego leku w danej dawce ma apteka.
  int ile(String aptekaId, String idLeku, String dawka) => _apteki[aptekaId]?['$idLeku|$dawka']?.ilosc ?? 0;
}
