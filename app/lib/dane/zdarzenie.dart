// WSPÓLNY KONTRAKT. Zmiana tego pliku dotyka wszystkich: najpierw ustalcie ją z resztą.
//
// Wszystkie dane aplikacji to lista małych, niezmiennych zdarzeń. Zdarzeń się
// nie zmienia ani nie nadpisuje: stan zgłoszenia liczy się z ich listy,
// a połączenie danych dwóch urządzeń to suma zbiorów (po `id`).

import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

enum TypZdarzenia {
  /// Ktoś regularnie jeździ z punktu A do punktu B o danej godzinie.
  rutyna,

  /// Wolontariusz ma zmianę w punkcie przekazania (punkt jest wtedy otwarty).
  dyzur,

  /// Zgłoszenie: „potrzebuję X do domu” (od kogokolwiek albo z punktu A).
  zlecenie,

  /// GOTOWOŚĆ apteki: „mam ten lek i mogę go nadać” (odpowiedź na zlecenie).
  /// Tworzy ją sama aplikacja apteki (finalny_plan.md, rozdział 4).
  oferta,

  /// Kurier: „biorę odcinek z punktu A do punktu B, odbiorę o godzinie T”.
  biore,

  /// Dyżurny wydał paczkę z punktu kurierowi danego kursu.
  odebrane,

  /// Dyżurny przyjął paczkę do punktu. W aptece: farmaceuta nadał paczkę.
  przekazane,

  /// Dyżurny punktu docelowego wydał paczkę zgłaszającemu na hasło. Zamyka zgłoszenie.
  dostarczone,

  /// Zgłoszenie anulowane. Zamyka zgłoszenie.
  anulowane,

  /// Cofnięcie własnego zdarzenia: BIORĘ („nie dam rady”), OFERTY albo RUTYNY
  /// (usunięcie rutyny; edycja to rezygnacja ze starej i nowa rutyna).
  rezygnacja,

  /// „W punkcie nikogo nie ma” – punkt traktujemy jako zamknięty.
  punktPusty,
}

/// Kategoria zgłoszenia. W formularzu są do wyboru trzy: leki, jedzenie (żywność)
/// i higiena; pozostałe zostały ze starszej wersji (patrz `logika/kategorie.dart`).
/// Nowe wartości dopisujemy NA KOŃCU.
enum Kategoria { leki, woda, jedzenie, dziecko, inne, higiena }

/// Priorytety wymiany: wyższy jedzie pierwszy przy spotkaniu urządzeń.
abstract final class Priorytet {
  static const zwykly = 0;
  static const pilny = 1;

  /// Zamknięcia (DOSTARCZONE, ANULOWANE) i PRZEKAZANE najpierw: nikt nie jedzie
  /// na próżno, a dalsze apteki szybko widzą, że lek już nadano, i się wycofują.
  static const zamkniecie = 2;
}

/// Jedno niezmienne zdarzenie: nagłówek (ID, autor, czasy, priorytet) i `tresc`.
class Zdarzenie {
  /// Unikalne ID zdarzenia (UUID; w danych demo stałe `demo-...`).
  final String id;
  final TypZdarzenia typ;

  /// Losowe ID urządzenia, które utworzyło zdarzenie. Potrzebne do reguły
  /// zwycięzcy („przy remisie mniejsze ID”) i do kolejki chętnych.
  final String autor;

  /// Którego zgłoszenia dotyczy. Dla ZLECENIA równe jego własnemu `id`.
  /// Dla zdarzeń niezwiązanych ze zgłoszeniem (RUTYNA, DYŻUR, PUNKT_PUSTY) null.
  final String? idZgloszenia;

  final Tresc tresc;
  final DateTime utworzono;

  /// Po tym czasie urządzenie samo usuwa zdarzenie.
  final DateTime wazneDo;
  final int priorytet;

  Zdarzenie({
    required this.id,
    required this.autor,
    required this.tresc,
    required this.utworzono,
    required this.wazneDo,
    this.idZgloszenia,
    int? priorytet,
  })  : typ = tresc.typ,
        priorytet = priorytet ?? domyslnyPriorytet(tresc);

  /// Nowe zdarzenie z losowym ID i bieżącym czasem.
  factory Zdarzenie.nowe({
    required String autor,
    required Tresc tresc,
    String? idZgloszenia,
    DateTime? teraz,
    Duration? waznosc,
  }) {
    final czas = teraz ?? DateTime.now();
    final id = const Uuid().v4();
    return Zdarzenie(
      id: id,
      autor: autor,
      tresc: tresc,
      utworzono: czas,
      wazneDo: czas.add(waznosc ?? domyslnaWaznosc(tresc.typ)),
      // Zlecenie samo jest zgłoszeniem: jego ID to ID zgłoszenia.
      idZgloszenia: tresc is TrescZlecenie ? id : idZgloszenia,
    );
  }

  bool przeterminowane(DateTime teraz) => !teraz.isBefore(wazneDo);

  Map<String, dynamic> toJson() => {
        'id': id,
        'typ': typ.name,
        'autor': autor,
        'idZgloszenia': idZgloszenia,
        'tresc': tresc.toJson(),
        'utworzono': _czasDoJson(utworzono),
        'wazneDo': _czasDoJson(wazneDo),
        'priorytet': priorytet,
      };

  factory Zdarzenie.fromJson(Map<String, dynamic> j) {
    final typ = TypZdarzenia.values.byName(j['typ'] as String);
    return Zdarzenie(
      id: j['id'] as String,
      autor: j['autor'] as String,
      idZgloszenia: j['idZgloszenia'] as String?,
      tresc: Tresc.fromJson(typ, j['tresc'] as Map<String, dynamic>),
      utworzono: _czasZJson(j['utworzono']),
      wazneDo: _czasZJson(j['wazneDo']),
      priorytet: j['priorytet'] as int?,
    );
  }

  @override
  bool operator ==(Object other) => other is Zdarzenie && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Zdarzenie(${typ.name}, $id)';
}

Duration domyslnaWaznosc(TypZdarzenia typ) => switch (typ) {
      // 7 dni: rutyna, której autor przestał używać aplikacji, znika z rozkładu
      // po tygodniu. Aktywna aplikacja sama ją odnawia (finalny_plan.md, rozdział 5).
      TypZdarzenia.rutyna => const Duration(days: 7),
      TypZdarzenia.dyzur => const Duration(days: 7),
      TypZdarzenia.zlecenie => const Duration(hours: 48),
      // Tyle co rutyna i dyżur, które wycofuje (dane/waznosc.dart i tak trzyma
      // rezygnację, dopóki jej cel jest w bazie).
      TypZdarzenia.rezygnacja => const Duration(days: 7),
      _ => const Duration(hours: 72),
    };

int domyslnyPriorytet(Tresc tresc) => switch (tresc) {
      TrescDostarczone() || TrescAnulowane() || TrescPrzekazane() => Priorytet.zamkniecie,
      TrescZlecenie(pilne: true) => Priorytet.pilny,
      _ => Priorytet.zwykly,
    };

// ---------------------------------------------------------------------------
// Treść zdarzenia: osobna klasa dla każdego typu.
// Nowe pola dopisujemy jako OPCJONALNE, żeby stare zdarzenia dalej się wczytywały.
// ---------------------------------------------------------------------------

/// Treść zdarzenia; podklasa wyznacza `typ` (np. `TrescZlecenie`, `TrescBiore`).
sealed class Tresc {
  const Tresc();

  TypZdarzenia get typ;
  Map<String, dynamic> toJson();

  static Tresc fromJson(TypZdarzenia typ, Map<String, dynamic> j) => switch (typ) {
        TypZdarzenia.rutyna => TrescRutyna.fromJson(j),
        TypZdarzenia.dyzur => TrescDyzur.fromJson(j),
        TypZdarzenia.zlecenie => TrescZlecenie.fromJson(j),
        TypZdarzenia.oferta => TrescOferta.fromJson(j),
        TypZdarzenia.biore => TrescBiore.fromJson(j),
        TypZdarzenia.odebrane => TrescOdebrane.fromJson(j),
        TypZdarzenia.przekazane => TrescPrzekazane.fromJson(j),
        TypZdarzenia.dostarczone => TrescDostarczone.fromJson(j),
        TypZdarzenia.anulowane => TrescAnulowane.fromJson(j),
        TypZdarzenia.rezygnacja => TrescRezygnacja.fromJson(j),
        TypZdarzenia.punktPusty => TrescPunktPusty.fromJson(j),
      };
}

/// Rutyna to „kurs” w rozkładzie jazdy dla planera (CSA).
/// Godziny jako minuty od północy (np. 12:15 = 735), żeby planer liczył prosto.
class TrescRutyna extends Tresc {
  /// Opis do wyświetlenia, np. „Anna, do pracy”.
  final String nazwa;
  final String zPunktu;
  final String doPunktu;

  /// Dni tygodnia jak w `DateTime.weekday`: 1 = poniedziałek … 7 = niedziela.
  final List<int> dni;
  final int odjazd;
  final int przyjazd;

  const TrescRutyna({
    required this.nazwa,
    required this.zPunktu,
    required this.doPunktu,
    required this.dni,
    required this.odjazd,
    required this.przyjazd,
  });

  @override
  TypZdarzenia get typ => TypZdarzenia.rutyna;

  @override
  Map<String, dynamic> toJson() => {
        'nazwa': nazwa,
        'zPunktu': zPunktu,
        'doPunktu': doPunktu,
        'dni': dni,
        'odjazd': odjazd,
        'przyjazd': przyjazd,
      };

  factory TrescRutyna.fromJson(Map<String, dynamic> j) => TrescRutyna(
        nazwa: j['nazwa'] as String,
        zPunktu: j['zPunktu'] as String,
        doPunktu: j['doPunktu'] as String,
        dni: (j['dni'] as List).cast<int>(),
        odjazd: j['odjazd'] as int,
        przyjazd: j['przyjazd'] as int,
      );
}

class TrescDyzur extends Tresc {
  final String punktId;
  final DateTime poczatek;
  final DateTime koniec;

  const TrescDyzur({required this.punktId, required this.poczatek, required this.koniec});

  @override
  TypZdarzenia get typ => TypZdarzenia.dyzur;

  @override
  Map<String, dynamic> toJson() => {
        'punktId': punktId,
        'poczatek': _czasDoJson(poczatek),
        'koniec': _czasDoJson(koniec),
      };

  factory TrescDyzur.fromJson(Map<String, dynamic> j) => TrescDyzur(
        punktId: j['punktId'] as String,
        poczatek: _czasZJson(j['poczatek']),
        koniec: _czasZJson(j['koniec']),
      );
}

/// Zgłoszenie w 3 krokach: kategoria, nazwa, dom zamawiającego (zaznaczony na mapie).
class TrescZlecenie extends Tresc {
  final Kategoria kategoria;

  /// Nazwa do wyświetlenia, np. „lewotyroksyna 75 µg”.
  final String nazwa;

  /// Okolica domu zamawiającego (najwyżej z dokładnością do budynku). Do czasu
  /// wyboru na mapie: położenie punktu docelowego. Dokładnego adresu nie zapisujemy.
  final LatLng dom;

  /// Punkt startowy przy zleceniu A→B. Null = „chcę od kogokolwiek”
  /// (punkt startowy wyznacza dopiero wybrana oferta dawcy: „zaniosę tutaj”).
  final String? zPunktu;

  /// Kod napisany markerem na paczce, np. „K7-B2”. Przy „od kogokolwiek”
  /// nadaje go dawca w zdarzeniu PRZEKAZANE.
  final String? kodPaczki;
  final bool pilne;

  /// Punkt przekazania przy domu: tu paczka ma dotrzeć i tu ją odbiera
  /// zgłaszający na hasło. Zapisany na stałe, żeby każdy telefon liczył to samo.
  final String? punktDocelowy;

  /// Lek ze słownika (`lista_lekow.dart`): substancja czynna. Przy żywności
  /// i higienie: pozycja z `lista_artykulow.dart`, np. „woda 1,5 l”.
  final String? idLeku;

  /// Dawka, np. „75 µg”. Razem z `idLeku` służy do dopasowania z inwentarzem.
  /// Przy żywności i higienie null (w inwentarzu pusty napis).
  final String? dawka;

  /// Liczba opakowań.
  final int ilosc;

  /// Odbiorca nie może sam przyjść do punktu: dyżurny szuka kogoś z jego klatki.
  final bool nieMogeWyjsc;

  /// Zgłoszenie złożone za kogoś (sąsiad, dyżurny przepisujący kartkę).
  final bool wImieniu;

  /// SHA-256 z hasła odbioru. Samo hasło zna tylko zgłaszający.
  final String? skrotHasla;

  const TrescZlecenie({
    required this.kategoria,
    required this.nazwa,
    required this.dom,
    this.zPunktu,
    this.kodPaczki,
    this.pilne = false,
    this.punktDocelowy,
    this.idLeku,
    this.dawka,
    this.ilosc = 1,
    this.nieMogeWyjsc = false,
    this.wImieniu = false,
    this.skrotHasla,
  });

  bool get odKogokolwiek => zPunktu == null;

  @override
  TypZdarzenia get typ => TypZdarzenia.zlecenie;

  @override
  Map<String, dynamic> toJson() => {
        'kategoria': kategoria.name,
        'nazwa': nazwa,
        'dom': {'lat': dom.latitude, 'lon': dom.longitude},
        'zPunktu': zPunktu,
        'kodPaczki': kodPaczki,
        'pilne': pilne,
        'punktDocelowy': punktDocelowy,
        'idLeku': idLeku,
        'dawka': dawka,
        'ilosc': ilosc,
        'nieMogeWyjsc': nieMogeWyjsc,
        'wImieniu': wImieniu,
        'skrotHasla': skrotHasla,
      };

  factory TrescZlecenie.fromJson(Map<String, dynamic> j) {
    final dom = j['dom'] as Map<String, dynamic>;
    return TrescZlecenie(
      kategoria: Kategoria.values.byName(j['kategoria'] as String),
      nazwa: j['nazwa'] as String,
      dom: LatLng((dom['lat'] as num).toDouble(), (dom['lon'] as num).toDouble()),
      zPunktu: j['zPunktu'] as String?,
      kodPaczki: j['kodPaczki'] as String?,
      pilne: j['pilne'] as bool? ?? false,
      punktDocelowy: j['punktDocelowy'] as String?,
      idLeku: j['idLeku'] as String?,
      dawka: j['dawka'] as String?,
      ilosc: j['ilosc'] as int? ?? 1,
      nieMogeWyjsc: j['nieMogeWyjsc'] as bool? ?? false,
      wImieniu: j['wImieniu'] as bool? ?? false,
      skrotHasla: j['skrotHasla'] as String?,
    );
  }
}

/// GOTOWOŚĆ apteki do nadania leku dla zgłoszenia `idZgloszenia`. Termin czekania
/// liczy każda apteka sama ze swojego zegara, więc w zdarzeniu go nie ma.
/// Wycofanie: REZYGNACJA z ID tej oferty.
class TrescOferta extends Tresc {
  /// Ile opakowań apteka rezerwuje dla zgłoszenia.
  final int ilosc;

  /// ID punktu-apteki.
  final String punktId;

  const TrescOferta({required this.ilosc, required this.punktId});

  @override
  TypZdarzenia get typ => TypZdarzenia.oferta;

  @override
  Map<String, dynamic> toJson() => {'ilosc': ilosc, 'punktId': punktId};

  factory TrescOferta.fromJson(Map<String, dynamic> j) => TrescOferta(
        ilosc: j['ilosc'] as int,
        punktId: j['punktId'] as String,
      );
}

/// Kurier bierze jeden odcinek. Reguła zwycięzcy przy konflikcie:
/// wcześniejszy `odbior`, przy remisie mniejszy `autor`.
class TrescBiore extends Tresc {
  final String zPunktu;
  final String doPunktu;

  /// Planowana godzina odbioru paczki z `zPunktu`.
  final DateTime odbior;

  /// ID zdarzenia RUTYNA, w ramach której kurier jedzie (jeśli jest).
  final String? idRutyny;

  const TrescBiore({
    required this.zPunktu,
    required this.doPunktu,
    required this.odbior,
    this.idRutyny,
  });

  @override
  TypZdarzenia get typ => TypZdarzenia.biore;

  @override
  Map<String, dynamic> toJson() => {
        'zPunktu': zPunktu,
        'doPunktu': doPunktu,
        'odbior': _czasDoJson(odbior),
        'idRutyny': idRutyny,
      };

  factory TrescBiore.fromJson(Map<String, dynamic> j) => TrescBiore(
        zPunktu: j['zPunktu'] as String,
        doPunktu: j['doPunktu'] as String,
        odbior: _czasZJson(j['odbior']),
        idRutyny: j['idRutyny'] as String?,
      );
}

/// Dyżurny wydał paczkę z punktu kurierowi danego kursu. Tworzy je tylko dyżurny
/// punktu: punkt jest jedynym świadkiem ruchu paczki.
class TrescOdebrane extends Tresc {
  final String punktId;
  final String kodPaczki;

  /// ID rutyny (kursu), której kurierowi wydano paczkę.
  final String? idKursu;

  const TrescOdebrane({required this.punktId, required this.kodPaczki, this.idKursu});

  @override
  TypZdarzenia get typ => TypZdarzenia.odebrane;

  @override
  Map<String, dynamic> toJson() => {'punktId': punktId, 'kodPaczki': kodPaczki, 'idKursu': idKursu};

  factory TrescOdebrane.fromJson(Map<String, dynamic> j) => TrescOdebrane(
        punktId: j['punktId'] as String,
        kodPaczki: j['kodPaczki'] as String,
        idKursu: j['idKursu'] as String?,
      );
}

class TrescPrzekazane extends Tresc {
  final String punktId;
  final String kodPaczki;

  const TrescPrzekazane({required this.punktId, required this.kodPaczki});

  @override
  TypZdarzenia get typ => TypZdarzenia.przekazane;

  @override
  Map<String, dynamic> toJson() => {'punktId': punktId, 'kodPaczki': kodPaczki};

  factory TrescPrzekazane.fromJson(Map<String, dynamic> j) => TrescPrzekazane(
        punktId: j['punktId'] as String,
        kodPaczki: j['kodPaczki'] as String,
      );
}

class TrescDostarczone extends Tresc {
  final String punktId;

  const TrescDostarczone({required this.punktId});

  @override
  TypZdarzenia get typ => TypZdarzenia.dostarczone;

  @override
  Map<String, dynamic> toJson() => {'punktId': punktId};

  factory TrescDostarczone.fromJson(Map<String, dynamic> j) =>
      TrescDostarczone(punktId: j['punktId'] as String);
}

class TrescAnulowane extends Tresc {
  final String? powod;

  const TrescAnulowane({this.powod});

  @override
  TypZdarzenia get typ => TypZdarzenia.anulowane;

  @override
  Map<String, dynamic> toJson() => {'powod': powod};

  factory TrescAnulowane.fromJson(Map<String, dynamic> j) =>
      TrescAnulowane(powod: j['powod'] as String?);
}

/// Cofnięcie. Dwie postaci:
/// - `idZdarzenia`: cofnięcie własnego zdarzenia (RUTYNA, BIORĘ, OFERTA),
///   liczy się tylko od autora cofanego zdarzenia,
/// - `idKursu` + `dzien`: „Nie dam rady” na kurs bez wcześniejszego BIORĘ;
///   kurs (ID rutyny, dzień) wypada z obliczeń dla zgłoszenia `idZgloszenia`.
class TrescRezygnacja extends Tresc {
  final String? idZdarzenia;

  /// ID rutyny, której kurs dotyczy.
  final String? idKursu;

  /// Dzień kursu (północ czasu lokalnego).
  final DateTime? dzien;

  const TrescRezygnacja({this.idZdarzenia, this.idKursu, this.dzien})
      : assert(idZdarzenia != null || (idKursu != null && dzien != null));

  @override
  TypZdarzenia get typ => TypZdarzenia.rezygnacja;

  @override
  Map<String, dynamic> toJson() => {
        'idZdarzenia': idZdarzenia,
        'idKursu': idKursu,
        'dzien': dzien == null ? null : _czasDoJson(dzien!),
      };

  factory TrescRezygnacja.fromJson(Map<String, dynamic> j) => TrescRezygnacja(
        idZdarzenia: j['idZdarzenia'] as String?,
        idKursu: j['idKursu'] as String?,
        dzien: j['dzien'] == null ? null : _czasZJson(j['dzien']),
      );
}

/// „Nikogo nie ma” w punkcie o czasie `utworzono` zdarzenia.
class TrescPunktPusty extends Tresc {
  final String punktId;

  const TrescPunktPusty({required this.punktId});

  @override
  TypZdarzenia get typ => TypZdarzenia.punktPusty;

  @override
  Map<String, dynamic> toJson() => {'punktId': punktId};

  factory TrescPunktPusty.fromJson(Map<String, dynamic> j) =>
      TrescPunktPusty(punktId: j['punktId'] as String);
}

// Czas w JSON zawsze w UTC (ISO 8601), żeby urządzenia z różnymi ustawieniami
// porównywały go tak samo. Po odczycie wraca do czasu lokalnego: ekrany pokazują
// godziny lokalne, a `==` na DateTime rozróżnia UTC i czas lokalny.
// Do porównań momentów używajcie isBefore / isAfter / isAtSameMomentAs.
String _czasDoJson(DateTime t) => t.toUtc().toIso8601String();
DateTime _czasZJson(Object? s) => DateTime.parse(s as String).toLocal();
