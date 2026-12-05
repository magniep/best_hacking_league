import 'package:uuid/uuid.dart';

/// To urządzenie. `id` trafia do pola `autor` każdego zdarzenia, które tu powstaje.
/// Na razie losowe przy każdym uruchomieniu; po dodaniu SQLite powinno być
/// zapisane na stałe.
class Urzadzenie {
  final String id;

  const Urzadzenie(this.id);

  factory Urzadzenie.losowe() => Urzadzenie(const Uuid().v4());
}
