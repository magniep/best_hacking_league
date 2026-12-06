// Uruchamia automat apteki (logika/automat_apteki.dart) w tle: po każdej zmianie
// w magazynie, w inwentarzu i na zegarze demo oraz co 30 s. Nowe GOTOWOŚCI
// i wycofania zapisuje w magazynie, a stamtąd idą dalej przez Bluetooth.

import 'dart:async';

import '../logika/automat_apteki.dart';
import '../logika/planer.dart';
import 'inwentarz.dart';
import 'magazyn_zdarzen.dart';
import 'model.dart';
import 'zdarzenie.dart';
import 'zegar.dart';

class AutomatAptekiWTle {
  AutomatAptekiWTle({
    required this.magazyn,
    required this.inwentarz,
    required this.zegar,
    required this.planer,
    required this.ja,
    required this.punkty,
  });

  final MagazynZdarzen magazyn;
  final Inwentarz inwentarz;
  final Zegar zegar;
  final Planer planer;

  /// ID tego urządzenia: autor GOTOWOŚCI.
  final String ja;
  final Map<String, PunktPrzekazania> punkty;

  StreamSubscription<void>? _subskrypcja;
  Timer? _timer;
  bool _trwa = false;
  bool _jeszczeRaz = false;

  void start() {
    _subskrypcja = magazyn.zmiany.listen((_) => krok());
    inwentarz.addListener(krok);
    zegar.addListener(krok);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => krok());
    krok();
  }

  void stop() {
    _subskrypcja?.cancel();
    inwentarz.removeListener(krok);
    zegar.removeListener(krok);
    _timer?.cancel();
  }

  /// Jeden przebieg. Zmiany w trakcie przebiegu (także te, które sam zapisuje)
  /// uruchamiają jeszcze jeden, a nie kilka naraz.
  Future<void> krok() async {
    if (_trwa) {
      _jeszczeRaz = true;
      return;
    }
    _trwa = true;
    try {
      do {
        _jeszczeRaz = false;
        final teraz = zegar.teraz();
        final nowe = krokApteki(
          zdarzenia: await magazyn.wszystkie(),
          ja: ja,
          inwentarz: inwentarz.migawka(),
          punkty: punkty,
          planer: planer,
          teraz: teraz,
        );
        await magazyn.dodajWiele([
          for (final n in nowe) Zdarzenie.nowe(autor: ja, tresc: n.tresc, idZgloszenia: n.idZgloszenia, teraz: teraz),
        ]);
      } while (_jeszczeRaz);
    } finally {
      _trwa = false;
    }
  }
}
