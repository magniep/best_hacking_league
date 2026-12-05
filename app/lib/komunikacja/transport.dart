// WSPÓLNY KONTRAKT (osoba 1 → osoba 2).
//
// Transport ukrywa sposób przesyłania. Wymiana wygląda tak samo z każdym
// partnerem (inny laptop, telefon, serwer):
//   1. skrót bazy (MagazynZdarzen.skrot),
//   2. jeśli różny: pełne listy ID (MagazynZdarzen.identyfikatory),
//   3. brakujące zdarzenia, w kolejności malejącego `priorytet`
//      (zamknięcia pierwsze, potem pilne).
//
// Implementacje (osoba 1):
//   LanTransport    – laptopy w sieci lokalnej + przycisk „laptopy są blisko”,
//   ServerTransport – serwer, gdy wraca internet,
//   NearbyTransport – telefony (poza demo),
//   FakeTransport   – testy w jednym procesie.

import '../dane/magazyn_zdarzen.dart';
import '../dane/zdarzenie.dart';

abstract class Transport {
  /// Nazwa do paska synchronizacji, np. „Sieć lokalna” albo „Serwer 2”.
  String get nazwa;

  /// Zdarzenia odebrane od partnerów (już po wymianie).
  Stream<List<Zdarzenie>> get odebrane;

  /// Jedna wymiana z partnerami osiągalnymi w tej chwili.
  /// Wywoływana z przycisku „Synchronizuj teraz” / „laptopy są blisko”
  /// albo cyklicznie.
  Future<WynikSynchronizacji> synchronizuj(MagazynZdarzen magazyn);
}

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
