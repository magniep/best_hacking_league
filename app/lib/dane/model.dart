// WSPÓLNY KONTRAKT: klasy domenowe używane przez logikę, mapę i ekrany.

import 'package:latlong2/latlong.dart';

import 'zdarzenie.dart';

/// Punkt przekazania. Pola jak w kontrakcie mapy (map/README.md).
class PunktPrzekazania {
  final String id;
  final String name;

  /// parafia, dom_kultury, apteka, sklep, biblioteka, inne
  final String category;
  final String address;
  final LatLng polozenie;

  /// Czy teraz trwa czyjś dyżur. Liczy go logika z DYŻURÓW i PUNKT_PUSTY.
  final bool open;

  /// "HH:MM", null gdy zamknięty.
  final String? openUntil;

  const PunktPrzekazania({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.polozenie,
    this.open = false,
    this.openUntil,
  });

  PunktPrzekazania zeStanem({required bool open, String? openUntil}) => PunktPrzekazania(
        id: id,
        name: name,
        category: category,
        address: address,
        polozenie: polozenie,
        open: open,
        openUntil: open ? openUntil : null,
      );
}

/// Pozycja inwentarza apteki albo magazynu punktu (finalny_plan.md, rozdział 4).
/// Inwentarz zostaje na urządzeniu punktu, nie jest zdarzeniem.
class PozycjaInwentarza {
  /// Lek ze słownika (`lista_lekow.dart`): substancja czynna. Przy żywności
  /// i higienie: pozycja z `lista_artykulow.dart`.
  final String idLeku;

  /// Dawka w tym samym zapisie co w zgłoszeniu, np. „75 µg”.
  /// Przy żywności i higienie pusty napis.
  final String dawka;

  final int ilosc;

  final Kategoria kategoria;

  const PozycjaInwentarza({
    required this.idLeku,
    required this.dawka,
    required this.ilosc,
    this.kategoria = Kategoria.leki,
  });

  String get klucz => '$idLeku|$dawka';

  /// „lewotyroksyna 75 µg” albo „woda 1,5 l”.
  String get nazwa => dawka.isEmpty ? idLeku : '$idLeku $dawka';

  PozycjaInwentarza zIloscia(int ilosc) =>
      PozycjaInwentarza(idLeku: idLeku, dawka: dawka, ilosc: ilosc, kategoria: kategoria);
}

/// Rutyna jako kurs w rozkładzie jazdy (wejście planera CSA).
class Rutyna {
  /// ID zdarzenia RUTYNA.
  final String id;

  /// ID urządzenia kuriera.
  final String autor;
  final String nazwa;
  final String zPunktu;
  final String doPunktu;

  /// 1 = poniedziałek … 7 = niedziela.
  final List<int> dni;

  /// Minuty od północy.
  final int odjazd;
  final int przyjazd;

  const Rutyna({
    required this.id,
    required this.autor,
    required this.nazwa,
    required this.zPunktu,
    required this.doPunktu,
    required this.dni,
    required this.odjazd,
    required this.przyjazd,
  });

  factory Rutyna.zZdarzenia(Zdarzenie z) {
    final t = z.tresc as TrescRutyna;
    return Rutyna(
      id: z.id,
      autor: z.autor,
      nazwa: t.nazwa,
      zPunktu: t.zPunktu,
      doPunktu: t.doPunktu,
      dni: t.dni,
      odjazd: t.odjazd,
      przyjazd: t.przyjazd,
    );
  }

  bool jezdziW(DateTime dzien) => dni.contains(dzien.weekday);

  /// Konkretny odjazd danego dnia.
  DateTime odjazdW(DateTime dzien) => _godzina(dzien, odjazd);
  DateTime przyjazdW(DateTime dzien) => _godzina(dzien, przyjazd);
}

class Dyzur {
  /// ID zdarzenia DYŻUR.
  final String id;
  final String autor;
  final String punktId;
  final DateTime poczatek;
  final DateTime koniec;

  const Dyzur({
    required this.id,
    required this.autor,
    required this.punktId,
    required this.poczatek,
    required this.koniec,
  });

  factory Dyzur.zZdarzenia(Zdarzenie z) {
    final t = z.tresc as TrescDyzur;
    return Dyzur(
      id: z.id,
      autor: z.autor,
      punktId: t.punktId,
      poczatek: t.poczatek,
      koniec: t.koniec,
    );
  }

  bool trwaW(DateTime t) => !t.isBefore(poczatek) && t.isBefore(koniec);
}

/// "HH:MM" -> minuty od północy.
int minutyZGodziny(String hhmm) {
  final czesci = hhmm.split(':');
  return int.parse(czesci[0]) * 60 + int.parse(czesci[1]);
}

/// Minuty od północy -> "HH:MM".
String godzinaZMinut(int minuty) =>
    '${(minuty ~/ 60).toString().padLeft(2, '0')}:${(minuty % 60).toString().padLeft(2, '0')}';

DateTime _godzina(DateTime dzien, int minuty) =>
    DateTime(dzien.year, dzien.month, dzien.day, minuty ~/ 60, minuty % 60);
