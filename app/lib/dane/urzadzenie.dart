import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

/// To urządzenie. `id` trafia do pola `autor` każdego zdarzenia, które tu powstaje.
///
/// Na demo laptop może „grać” osobę z danych demo (ekran „Kim jestem”: Anna,
/// dyżurny P02, apteka P10…). Wtedy `id` to jej ID z danych demo, np. `demo-anna`,
/// więc powiadomienia o jej kursach trafiają na ten laptop.
///
/// Na razie losowe przy każdym uruchomieniu; po dodaniu SQLite powinno być
/// zapisane na stałe.
class Urzadzenie extends ChangeNotifier {
  Urzadzenie(this.wlasneId) : _id = wlasneId;

  factory Urzadzenie.losowe() => Urzadzenie(const Uuid().v4());

  /// Losowe ID tego urządzenia (gdy nikogo nie gra).
  final String wlasneId;

  String _id;
  String? _nazwa;

  String get id => _id;

  /// Kogo gra to urządzenie, np. „Anna” albo „Dyżurny: Parafia – Wierzbno”.
  /// Null = samo urządzenie.
  String? get nazwa => _nazwa;

  void ustaw(String id, String nazwa) {
    _id = id;
    _nazwa = nazwa;
    notifyListeners();
  }

  void przywrocWlasne() {
    _id = wlasneId;
    _nazwa = null;
    notifyListeners();
  }
}
