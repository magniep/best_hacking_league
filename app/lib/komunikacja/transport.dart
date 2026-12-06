// WSPÓLNY KONTRAKT (osoba 1 → osoba 2).
//
// Transport ukrywa sposób przesyłania. Wymiana wygląda tak samo z każdym
// partnerem (inny laptop, telefon, serwer):
//   1. skrót bazy (MagazynZdarzen.skrot),
//   2. jeśli różny: pełne listy ID (MagazynZdarzen.identyfikatory),
//   3. brakujące zdarzenia, w kolejności malejącego `priorytet`
//      (zamknięcia pierwsze, potem pilne).
//
// Jedyna implementacja: BluetoothTransport (bluetooth_transport.dart), czyli
// laptopy z Linuksem przez pomost w Pythonie; ten sam pomost umie też TCP
// (testy w test/pomost_test.dart). Poza prototypem, tylko w planie: telefony
// (Google Nearby Connections) i serwer, gdy wraca internet.

import '../dane/magazyn_zdarzen.dart';
import '../dane/zdarzenie.dart';

/// Sposób wymiany zdarzeń z innymi urządzeniami. Wymianę co kilka sekund
/// prowadzi `Synchronizator`.
abstract class Transport {
  /// Nazwa do paska synchronizacji, np. „Bluetooth”.
  String get nazwa;

  /// Zdarzenia odebrane od partnerów (już po wymianie).
  Stream<List<Zdarzenie>> get odebrane;

  /// Jedna wymiana z partnerami osiągalnymi w tej chwili.
  /// Wywoływana cyklicznie przez `Synchronizator` albo na żądanie
  /// (`Synchronizator.synchronizujTeraz`).
  Future<WynikSynchronizacji> synchronizuj(MagazynZdarzen magazyn);
}

/// Wynik jednej wymiany: ile zdarzeń wysłano i odebrano.
class WynikSynchronizacji {
  final int wyslane;
  final int odebrane;

  /// Skróty były równe: nie było czego wymieniać.
  final bool bezZmian;

  const WynikSynchronizacji({
    required this.wyslane,
    required this.odebrane,
    required this.bezZmian,
  });

  static const pusty = WynikSynchronizacji(wyslane: 0, odebrane: 0, bezZmian: true);
}
