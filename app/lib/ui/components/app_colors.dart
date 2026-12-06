import 'package:flutter/material.dart';

/// Stałe kolory aplikacji. Komponenty i ekrany biorą kolory stąd,
/// żeby zmiana odcienia była zmianą jednej linijki.
abstract final class AppColors {
  /// Bordowy akcent: przycisk „Potrzebuję pomocy” i serduszka.
  static const bordowy = Color(0xFF8E1B2E);

  /// Etykiety kategorii na kartach paczek: leki są bordowe.
  static const zywnosc = Color(0xFF2E7D4F);
  static const higiena = Color(0xFF2F6DB5);

  static const tlo = Colors.black;
  static const bialy = Colors.white;

  /// Niewybrana opcja, tło kart na czarnym tle.
  static const ciemnoszary = Color(0xFF2B2B2B);

  /// Obwódki i mało ważny tekst.
  static const szary = Color(0xFF6E6E6E);
  static const jasnoszary = Color(0xFFBDBDBD);
}
