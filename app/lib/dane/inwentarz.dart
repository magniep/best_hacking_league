// Inwentarz apteki: jakie leki apteka ma na stanie (finalny_plan.md, rozdział 4).
//
// Inwentarz NIE jest zdarzeniem i nie krąży po sieci: zostaje na urządzeniu
// apteki. W danych pojawi się tylko GOTOWOŚĆ do konkretnego zgłoszenia
// (zdarzenie OFERTA), gdy dojdzie logika wyboru apteki. Rezerwacje będą
// liczone z tych zdarzeń, więc tu trzymamy tylko stan.
//
// Na demo w pamięci, jak magazyn zdarzeń: znika po zamknięciu aplikacji.

import 'package:flutter/foundation.dart';

class PozycjaInwentarza {
  /// Lek ze słownika (`lista_lekow.dart`): substancja czynna.
  final String idLeku;

  /// Dawka w tym samym zapisie co w zgłoszeniu, np. „75 µg”.
  final String dawka;

  final int ilosc;

  const PozycjaInwentarza({required this.idLeku, required this.dawka, required this.ilosc});

  String get klucz => '$idLeku|$dawka';
}

class Inwentarz extends ChangeNotifier {
  /// ID punktu-apteki -> (klucz leku -> pozycja).
  final Map<String, Map<String, PozycjaInwentarza>> _apteki = {};

  List<PozycjaInwentarza> pozycje(String aptekaId) =>
      (_apteki[aptekaId]?.values.toList() ?? <PozycjaInwentarza>[])..sort((a, b) => a.klucz.compareTo(b.klucz));

  /// Dodaje opakowania do stanu (ten sam lek i dawka sumują się).
  void dodaj(String aptekaId, PozycjaInwentarza nowa) {
    final apteka = _apteki.putIfAbsent(aptekaId, () => {});
    final stara = apteka[nowa.klucz];
    apteka[nowa.klucz] = PozycjaInwentarza(
      idLeku: nowa.idLeku,
      dawka: nowa.dawka,
      ilosc: (stara?.ilosc ?? 0) + nowa.ilosc,
    );
    notifyListeners();
  }

  /// „Skończył się”: usuwa pozycję ze stanu.
  void skonczylSie(String aptekaId, String klucz) {
    if (_apteki[aptekaId]?.remove(klucz) != null) notifyListeners();
  }

  /// Ile opakowań danego leku w danej dawce ma apteka.
  int ile(String aptekaId, String idLeku, String dawka) => _apteki[aptekaId]?['$idLeku|$dawka']?.ilosc ?? 0;
}
