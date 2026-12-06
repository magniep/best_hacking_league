// Transport przez Bluetooth między laptopami z Linuksem.
//
// Dart nie ma gniazd Bluetooth, więc wymianę prowadzi skrypt
// `pomost/pomost_bluetooth.py`, uruchamiany tu jako proces potomny.
// Rozmowa ze skryptem to linie JSON na stdin/stdout:
//
//   aplikacja -> pomost   {"cmd":"stan","zdarzenia":[...]}        aktualny zbiór zdarzeń
//                         {"cmd":"synchronizuj","id":7,"wymus":true}
//   pomost -> aplikacja   {"typ":"gotowy","bluetooth":true,"sasiedzi":[...]}
//                         {"typ":"odebrane","od":"...","zdarzenia":[...]}
//                         {"typ":"wynik","id":7,"wyslane":2,"odebrane":1,...}
//
// Ten sam pomost umie też TCP (adresy `tcp:host:port`), co służy do testów
// na jednym komputerze i jako plan B przez sieć lokalną.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../dane/magazyn_zdarzen.dart';
import '../dane/zdarzenie.dart';
import 'transport.dart';

/// Urządzenie (adres Bluetooth albo `tcp:host:port`), z którym pomost się wymienia.
class Sasiad {
  final String adres;
  final String nazwa;
  const Sasiad(this.adres, this.nazwa);
}

/// `Transport` przez Bluetooth (pomost w Pythonie, opis na górze pliku).
class BluetoothTransport implements Transport {
  BluetoothTransport({
    required this.sciezkaSkryptu,
    this.argumenty = const [],
    this.python = 'python3',
  });

  final String sciezkaSkryptu;

  /// Dodatkowe opcje pomostu, np. `--sasiedzi`, `--tcp-port`, `--bez-bluetooth`.
  final List<String> argumenty;
  final String python;

  Process? _proces;
  MagazynZdarzen? _magazyn;
  StreamSubscription<void>? _zmiany;
  final _odebrane = StreamController<List<Zdarzenie>>.broadcast();
  final _gotowy = Completer<void>();
  final Map<int, Completer<WynikSynchronizacji>> _czekajace = {};
  int _numer = 0;

  /// Czy pomost otworzył serwer Bluetooth na tym komputerze.
  bool bluetoothDziala = false;

  /// Powód, dla którego Bluetooth nie działa (brak adaptera, brak Pythona…).
  String? blad;

  /// Sparowane urządzenia, z którymi pomost próbuje się wymieniać.
  List<Sasiad> sasiedzi = const [];

  /// Z kim udała się ostatnia wymiana i co się nie udało.
  List<String> ostatniPartnerzy = const [];
  List<String> ostatnieBledy = const [];

  /// Następna wymiana spróbuje także urządzeń, które ostatnio odmówiły.
  bool wymusNastepna = false;

  @override
  String get nazwa => 'Bluetooth';

  @override
  Stream<List<Zdarzenie>> get odebrane => _odebrane.stream;

  bool get dziala => _proces != null;

  /// Uruchamia pomost i podłącza go do magazynu. Nie rzuca wyjątków:
  /// gdy coś się nie uda, [blad] mówi co, a aplikacja działa dalej bez wymiany.
  Future<void> uruchom(MagazynZdarzen magazyn) async {
    _magazyn = magazyn;
    try {
      final proces = await Process.start(python, ['-B', sciezkaSkryptu, ...argumenty]);
      _proces = proces;
      unawaited(_czytaj(proces));
      proces.stderr.transform(utf8.decoder).listen(stderr.write);
      unawaited(proces.exitCode.then((kod) {
        _proces = null;
        blad ??= 'pomost zakończył pracę (kod $kod)';
        for (final c in _czekajace.values) {
          if (!c.isCompleted) c.complete(WynikSynchronizacji.pusty);
        }
        _czekajace.clear();
        if (!_gotowy.isCompleted) _gotowy.complete();
      }));
      await _gotowy.future.timeout(const Duration(seconds: 8), onTimeout: () {
        blad ??= 'pomost nie odpowiedział';
      });
      _zmiany = magazyn.zmiany.listen((_) => _wyslijStan());
      await _wyslijStan();
    } on ProcessException catch (e) {
      blad = 'nie udało się uruchomić $python: ${e.message}';
    }
  }

  Future<void> _czytaj(Process proces) async {
    final linie = proces.stdout.transform(utf8.decoder).transform(const LineSplitter());
    // `await for` obsługuje linie po kolei: odebrane zdarzenia są już
    // w magazynie, zanim przyjdzie wynik wymiany.
    await for (final linia in linie) {
      if (linia.trim().isEmpty) continue;
      try {
        await _obsluz(jsonDecode(linia) as Map<String, dynamic>);
      } catch (e) {
        stderr.writeln('BluetoothTransport: zła linia od pomostu: $e');
      }
    }
  }

  Future<void> _obsluz(Map<String, dynamic> w) async {
    switch (w['typ']) {
      case 'gotowy':
        bluetoothDziala = w['bluetooth'] as bool? ?? false;
        blad = w['blad'] as String?;
        sasiedzi = [
          for (final s in (w['sasiedzi'] as List? ?? const []))
            Sasiad((s as Map)['adres'] as String, s['nazwa'] as String),
        ];
        if (!_gotowy.isCompleted) _gotowy.complete();
      case 'odebrane':
        final zdarzenia = <Zdarzenie>[];
        for (final j in (w['zdarzenia'] as List? ?? const [])) {
          try {
            zdarzenia.add(Zdarzenie.fromJson((j as Map).cast<String, dynamic>()));
          } catch (e) {
            // Zdarzenie w nieznanym formacie (np. nowszy typ) pomijamy, reszta wchodzi.
            stderr.writeln('BluetoothTransport: pominięto zdarzenie: $e');
          }
        }
        final magazyn = _magazyn;
        if (magazyn == null || zdarzenia.isEmpty) return;
        final znane = magazyn.identyfikatory();
        final nowe = [for (final z in zdarzenia) if (!znane.contains(z.id)) z];
        await magazyn.dodajWiele(nowe);
        if (nowe.isNotEmpty) _odebrane.add(nowe);
      case 'wynik':
        ostatniPartnerzy = (w['partnerzy'] as List? ?? const []).cast<String>();
        ostatnieBledy = (w['bledy'] as List? ?? const []).cast<String>();
        _czekajace.remove(w['id'])?.complete(WynikSynchronizacji(
              wyslane: w['wyslane'] as int? ?? 0,
              odebrane: w['odebrane'] as int? ?? 0,
              bezZmian: w['bezZmian'] as bool? ?? true,
            ));
    }
  }

  void _wyslij(Map<String, dynamic> polecenie) {
    try {
      _proces?.stdin.writeln(jsonEncode(polecenie));
    } catch (_) {
      // Pomost właśnie się zamknął; zauważy to obsługa exitCode.
    }
  }

  Future<void> _wyslijStan() async {
    final magazyn = _magazyn;
    if (magazyn == null || _proces == null) return;
    final zdarzenia = await magazyn.wszystkie();
    _wyslij({'cmd': 'stan', 'zdarzenia': [for (final z in zdarzenia) z.toJson()]});
  }

  @override
  Future<WynikSynchronizacji> synchronizuj(MagazynZdarzen magazyn) async {
    if (_proces == null) return WynikSynchronizacji.pusty;
    _magazyn = magazyn;
    await _wyslijStan();
    final numer = ++_numer;
    final wynik = Completer<WynikSynchronizacji>();
    _czekajace[numer] = wynik;
    _wyslij({'cmd': 'synchronizuj', 'id': numer, 'wymus': wymusNastepna});
    wymusNastepna = false;
    return wynik.future.timeout(const Duration(seconds: 40), onTimeout: () {
      _czekajace.remove(numer);
      return WynikSynchronizacji.pusty;
    });
  }

  Future<void> zamknij() async {
    await _zmiany?.cancel();
    final proces = _proces;
    _proces = null;
    if (proces != null) {
      // Zamknięcie stdin kończy pętlę pomostu.
      await proces.stdin.close().catchError((_) {});
      await proces.exitCode.timeout(const Duration(seconds: 3), onTimeout: () {
        proces.kill();
        return -1;
      });
    }
    await _odebrane.close();
  }
}
