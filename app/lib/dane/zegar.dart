// Zegar aplikacji z przesunięciem na potrzeby demo (finalny_plan.md, rozdział 8).
//
// Na scenie nie da się czekać godziny, aż minie czas oczekiwania apteki albo
// odjedzie kurier, więc przycisk „+15 min” przesuwa czas aplikacji do przodu.
// Wszystko, co zależy od „teraz” (nowe zdarzenia, ramka „Moje zadanie”, planer),
// bierze czas stąd, a nie z DateTime.now().
//
// Każdy laptop ma własny zegar: na demo trzeba przesunąć go na każdym tak samo.
// Czas ostatniej wymiany Bluetooth zostaje prawdziwy.

import 'package:flutter/foundation.dart';

class Zegar extends ChangeNotifier {
  Zegar({DateTime Function()? zrodlo}) : _zrodlo = zrodlo ?? DateTime.now;

  final DateTime Function() _zrodlo;
  Duration _przesuniecie = Duration.zero;

  Duration get przesuniecie => _przesuniecie;

  DateTime teraz() => _zrodlo().add(_przesuniecie);

  void przesun(Duration o) {
    _przesuniecie += o;
    notifyListeners();
  }

  void wyzeruj() {
    if (_przesuniecie == Duration.zero) return;
    _przesuniecie = Duration.zero;
    notifyListeners();
  }
}
