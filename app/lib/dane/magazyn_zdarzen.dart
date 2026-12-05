// WSPÓLNY KONTRAKT (osoba 2 → wszyscy).
//
// Magazyn trzyma zbiór zdarzeń. Dodanie zdarzenia, które już jest (to samo `id`),
// nic nie zmienia, więc synchronizację można powtarzać bez skutków ubocznych.

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'zdarzenie.dart';

abstract class MagazynZdarzen {
  /// Dodaje zdarzenie. Zwraca false, jeśli już było (to samo `id`).
  Future<bool> dodaj(Zdarzenie z);

  /// Dodaje wiele zdarzeń (np. po synchronizacji). Zwraca liczbę nowych.
  Future<int> dodajWiele(Iterable<Zdarzenie> zdarzenia);

  Future<List<Zdarzenie>> wszystkie();

  /// ID wszystkich zdarzeń: krok 2 wymiany („pełne listy ID”).
  Set<String> identyfikatory();

  /// Skrót bazy: krok 1 wymiany. Równe skróty = te same dane, nie trzeba się łączyć.
  String skrot();

  /// Usuwa przeterminowane zdarzenia. Zwraca liczbę usuniętych.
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
  final Map<String, Zdarzenie> _zdarzenia = {};
  final StreamController<void> _zmiany = StreamController<void>.broadcast();

  @override
  Future<bool> dodaj(Zdarzenie z) async {
    if (_zdarzenia.containsKey(z.id)) return false;
    _zdarzenia[z.id] = z;
    _zmiany.add(null);
    return true;
  }

  @override
  Future<int> dodajWiele(Iterable<Zdarzenie> zdarzenia) async {
    var nowe = 0;
    for (final z in zdarzenia) {
      if (_zdarzenia.containsKey(z.id)) continue;
      _zdarzenia[z.id] = z;
      nowe++;
    }
    if (nowe > 0) _zmiany.add(null);
    return nowe;
  }

  @override
  Future<List<Zdarzenie>> wszystkie() async => List.unmodifiable(_zdarzenia.values);

  @override
  Set<String> identyfikatory() => Set.unmodifiable(_zdarzenia.keys);

  @override
  String skrot() => skrotZbioru(_zdarzenia.keys);

  @override
  Future<int> usunPrzeterminowane(DateTime teraz) async {
    final doUsuniecia =
        _zdarzenia.values.where((z) => z.przeterminowane(teraz)).map((z) => z.id).toList();
    for (final id in doUsuniecia) {
      _zdarzenia.remove(id);
    }
    if (doUsuniecia.isNotEmpty) _zmiany.add(null);
    return doUsuniecia.length;
  }

  @override
  Stream<void> get zmiany => _zmiany.stream;
}
