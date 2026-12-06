// Pilnuje, żeby wymiana danych działa się sama, i trzyma jej stan dla ekranu.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../dane/magazyn_zdarzen.dart';
import '../dane/zdarzenie.dart';
import 'bluetooth_transport.dart';
import 'transport.dart';

/// Co `okres` (domyślnie 10 s) wymienia zdarzenia przez `transport`
/// i trzyma stan wymiany do pokazania na ekranie.
class Synchronizator extends ChangeNotifier {
  Synchronizator({required this.magazyn, this.transport, this.okres = const Duration(seconds: 10), this.teraz});

  final MagazynZdarzen magazyn;

  /// Zegar aplikacji. Gdy jest, przed każdą wymianą magazyn usuwa przeterminowane
  /// zdarzenia (dane/waznosc.dart), także bez transportu.
  final DateTime Function()? teraz;

  /// null = na tym komputerze nie ma jak się wymieniać (np. Windows).
  final Transport? transport;
  final Duration okres;

  Timer? _zegar;
  StreamSubscription<List<Zdarzenie>>? _odebrane;
  StreamSubscription<void>? _zmiany;

  bool trwa = false;

  /// Kiedy ostatnio udało się połączyć z drugim urządzeniem.
  DateTime? ostatniaWymiana;
  String? ostatniPartner;

  /// Ostatnio odebrane zdarzenia, najnowsze na początku (najwyżej 5).
  List<Zdarzenie> ostatnioOdebrane = const [];
  int lacznieOdebrane = 0;
  int lacznieWyslane = 0;

  int get liczbaZdarzen => magazyn.identyfikatory().length;

  /// Powód, dla którego wymiana w ogóle nie działa; null, gdy działa.
  String? get blad {
    final t = transport;
    if (t == null) return 'niedostępny na tym komputerze';
    if (t is BluetoothTransport) {
      if (!t.dziala) return t.blad ?? 'pomost nie działa';
      if (!t.bluetoothDziala && t.sasiedzi.isEmpty) return t.blad ?? 'brak adaptera Bluetooth';
      if (t.sasiedzi.isEmpty) return 'brak sparowanych urządzeń';
    }
    return null;
  }

  void start() {
    final t = transport;
    _zmiany = magazyn.zmiany.listen((_) => notifyListeners());
    if (t == null && teraz == null) return;
    _odebrane = t?.odebrane.listen((nowe) {
      lacznieOdebrane += nowe.length;
      ostatnioOdebrane = [...nowe.reversed, ...ostatnioOdebrane].take(5).toList();
      notifyListeners();
    });
    _zegar = Timer.periodic(okres, (_) => _wymiana(wymus: false));
    unawaited(_wymiana(wymus: true));
  }

  /// Wymiana od razu, także z urządzeniami, które ostatnio nie odpowiadały.
  Future<void> synchronizujTeraz() => _wymiana(wymus: true);

  Future<void> _wymiana({required bool wymus}) async {
    // Najpierw sprzątanie: nie wysyłamy sąsiadom tego, co i tak by odrzucili.
    final zegar = teraz;
    if (zegar != null) await magazyn.usunPrzeterminowane(zegar());
    final t = transport;
    if (t == null || trwa) return;
    trwa = true;
    notifyListeners();
    try {
      if (t is BluetoothTransport) t.wymusNastepna = wymus;
      final wynik = await t.synchronizuj(magazyn);
      lacznieWyslane += wynik.wyslane;
      final partnerzy = t is BluetoothTransport ? t.ostatniPartnerzy : const <String>[];
      if (partnerzy.isNotEmpty || !wynik.bezZmian) {
        ostatniaWymiana = DateTime.now();
        if (partnerzy.isNotEmpty) ostatniPartner = partnerzy.join(', ');
      }
    } finally {
      trwa = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _zegar?.cancel();
    _odebrane?.cancel();
    _zmiany?.cancel();
    super.dispose();
  }
}
