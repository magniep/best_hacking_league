// WSPÓLNY KONTRAKT (osoba 2 → wszyscy).
//
// Magazyn trzyma zbiór zdarzeń. Dodanie zdarzenia, które już jest (to samo `id`),
// nic nie zmienia, więc synchronizację można powtarzać bez skutków ubocznych.

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'waznosc.dart';
import 'zdarzenie.dart';

/// Zbiór zdarzeń urządzenia. Na demo jedyna implementacja to `MagazynWPamieci`
/// (restart aplikacji kasuje dane).
abstract class MagazynZdarzen {
  /// Dodaje zdarzenie. Zwraca false, jeśli już było (to samo `id`).
  Future<bool> dodaj(Zdarzenie z);

  /// Dodaje wiele zdarzeń (np. po synchronizacji). Zwraca liczbę nowych.
  /// Przeterminowanych (dane/waznosc.dart) nie przyjmuje, gdy magazyn ma zegar.
  Future<int> dodajWiele(Iterable<Zdarzenie> zdarzenia);

  Future<List<Zdarzenie>> wszystkie();

  /// ID wszystkich zdarzeń: krok 2 wymiany („pełne listy ID”).
  Set<String> identyfikatory();

  /// Skrót bazy: krok 1 wymiany. Równe skróty = te same dane, nie trzeba się łączyć.
  String skrot();

  /// Usuwa przeterminowane zdarzenia (reguły w dane/waznosc.dart).
  /// Zwraca liczbę usuniętych.
  Future<int> usunPrzeterminowane(DateTime teraz);

  /// Sygnał „coś się zmieniło” dla logiki i UI.
  Stream<void> get zmiany;
}

/// Skrót zbioru ID: SHA-256 z posortowanych ID. Nie zależy od kolejności dodawania,
/// więc dwa urządzenia z tymi samymi zdarzeniami mają ten sam skrót.
String skrotZbioru(Iterable<String> identyfikatory) {
  final posortowane = identyfikatory.toList()..sort();
  return sha256.convert(utf8.encode(posortowane.join('\n'))).toString();
}

/// Magazyn w pamięci: atrapa do testów i do pracy, zanim powstanie SQLite.
class MagazynWPamieci implements MagazynZdarzen {
  /// [teraz]: zegar aplikacji (z przesunięciem demo). Bez niego magazyn przyjmuje
  /// wszystko, także przeterminowane (testy ze stałymi datami).
  MagazynWPamieci({this.teraz});

  final DateTime Function()? teraz;
  final Map<String, Zdarzenie> _zdarzenia = {};
  final StreamController<void> _zmiany = StreamController<void>.broadcast();

  @override
  Future<bool> dodaj(Zdarzenie z) async => await dodajWiele([z]) == 1;

  @override
  Future<int> dodajWiele(Iterable<Zdarzenie> zdarzenia) async {
    final nowe = <String>{};
    for (final z in zdarzenia) {
      if (_zdarzenia.containsKey(z.id)) continue;
      _zdarzenia[z.id] = z;
      nowe.add(z.id);
    }
    // Przeterminowane od sąsiada (który jeszcze nie posprzątał) od razu wypadają,
    // inaczej wracałyby przy każdej wymianie. Starych tu nie ruszamy.
    final zegar = teraz;
    if (zegar != null && nowe.isNotEmpty) {
      for (final id in doUsuniecia(_zdarzenia.values, zegar()).intersection(nowe)) {
        _zdarzenia.remove(id);
        nowe.remove(id);
      }
    }
    if (nowe.isNotEmpty) _zmiany.add(null);
    return nowe.length;
  }

  @override
  Future<List<Zdarzenie>> wszystkie() async => List.unmodifiable(_zdarzenia.values);

  @override
  Set<String> identyfikatory() => Set.unmodifiable(_zdarzenia.keys);

  @override
  String skrot() => skrotZbioru(_zdarzenia.keys);

  @override
  Future<int> usunPrzeterminowane(DateTime teraz) async {
    final usuwane = doUsuniecia(_zdarzenia.values, teraz);
    for (final id in usuwane) {
      _zdarzenia.remove(id);
    }
    if (usuwane.isNotEmpty) _zmiany.add(null);
    return usuwane.length;
  }

  @override
  Stream<void> get zmiany => _zmiany.stream;
}
