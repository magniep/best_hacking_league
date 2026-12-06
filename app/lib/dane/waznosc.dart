// Kiedy zdarzenie znika z bazy (finalny_plan.md, rozdział 5: rutyna, której
// autor przestał używać aplikacji, znika z rozkładu po tygodniu). Czysta
// funkcja bez Fluttera: te same reguły przy sprzątaniu magazynu i przy
// odbiorze od sąsiadów, więc żadne urządzenie nie odsyła tego, co inne usunęło.
//
// Reguły:
// 1. Zdarzenie bez zgłoszenia (rutyna, dyżur…) znika po swoim `wazneDo`.
// 2. REZYGNACJA zostaje, dopóki jest w bazie zdarzenie, które wycofuje:
//    inaczej „usunięta” rutyna wróciłaby do rozkładu.
// 3. Zdarzenia jednego zgłoszenia znikają razem, nigdy pojedynczo (inaczej
//    paczka „cofnęłaby się” na osi czasu albo zniknęła z „Do wydania”):
//    - zamknięte (odebrane, anulowane): gdy minęły terminy wszystkich,
//    - otwarte, nic nie nadano: gdy minął termin zgłoszenia,
//    - otwarte, paczka w drodze: dopiero po [maksCzasPaczki] od zgłoszenia,
//    - bez samego zgłoszenia (nie dotarło): gdy minęły terminy wszystkich.

import 'zdarzenie.dart';

/// Najdłużej trzymamy zgłoszenie, którego paczka utknęła w drodze.
const maksCzasPaczki = Duration(days: 14);

/// ID zdarzeń, które w chwili [teraz] mają zniknąć z bazy.
Set<String> doUsuniecia(Iterable<Zdarzenie> zdarzenia, DateTime teraz) {
  final lista = zdarzenia.toList();
  final wynik = <String>{};

  // Zdarzenia zgłoszeń: całymi grupami.
  final grupy = <String, List<Zdarzenie>>{};
  for (final z in lista) {
    final id = z.idZgloszenia;
    if (id != null) (grupy[id] ??= []).add(z);
  }
  for (final MapEntry(key: id, value: grupa) in grupy.entries) {
    if (_usunGrupe(id, grupa, teraz)) wynik.addAll(grupa.map((z) => z.id));
  }

  // Pojedyncze: najpierw zwykłe, potem rezygnacje (cel mógł właśnie zniknąć).
  final pojedyncze = [for (final z in lista) if (z.idZgloszenia == null && z.przeterminowane(teraz)) z];
  for (final z in pojedyncze) {
    if (z.tresc is! TrescRezygnacja) wynik.add(z.id);
  }
  final obecne = {for (final z in lista) z.id};
  for (final z in pojedyncze) {
    if (z.tresc case TrescRezygnacja(:final idZdarzenia)) {
      final celJest = idZdarzenia != null && obecne.contains(idZdarzenia) && !wynik.contains(idZdarzenia);
      if (!celJest) wynik.add(z.id);
    }
  }
  return wynik;
}

bool _usunGrupe(String idZgloszenia, List<Zdarzenie> grupa, DateTime teraz) {
  final wszystkieMinely = grupa.every((z) => z.przeterminowane(teraz));
  final zlecenie = grupa.where((z) => z.id == idZgloszenia && z.tresc is TrescZlecenie).firstOrNull;
  final zamkniete = grupa.any((z) => z.tresc is TrescDostarczone || z.tresc is TrescAnulowane);
  if (zlecenie == null || zamkniete) return wszystkieMinely;
  final nadane = grupa.any((z) => z.tresc is TrescPrzekazane);
  if (!nadane) return zlecenie.przeterminowane(teraz);
  return !teraz.isBefore(zlecenie.utworzono.add(maksCzasPaczki));
}
