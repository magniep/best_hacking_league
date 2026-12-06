// Wybór apteki i automat apteki (finalny_plan.md, rozdział 4) na danych demo:
// zgłoszenie Letrox 75 do P04, gotowe są Grochów (P10, bliżej) i Kabaty (P01).

import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/automat_apteki.dart';
import 'package:pomoc_sasiedzka/logika/planer.dart';
import 'package:pomoc_sasiedzka/logika/wybor_apteki.dart';

final _dzien = DateTime(2026, 12, 6);
DateTime _o(int h, [int m = 0]) => DateTime(2026, 12, 6, h, m);
final _punkty = {for (final p in punktyDemo) p.id: p};
final _demo = zdarzeniaDemo(_dzien);
final _dyzury = [for (final z in _demo) if (z.typ == TypZdarzenia.dyzur) Dyzur.zZdarzenia(z)];
const _apteka = 'urzadzenie-apteki';

/// Planer, który zawsze znajduje trasę (albo nigdy). Prawdziwy CSA to zadanie B1.
class _Planer implements Planer {
  const _Planer(this.jest);
  final bool jest;

  @override
  PlanTrasy? zaplanuj({
    required String zPunktu,
    required String doPunktu,
    required DateTime od,
    required List<Rutyna> rutyny,
    required List<Dyzur> dyzury,
    WykluczKurs? wyklucz,
  }) {
    if (!jest) return null;
    final r = Rutyna(id: 'r', autor: 'k', nazwa: 'k', zPunktu: zPunktu, doPunktu: doPunktu, dni: const [7], odjazd: 0, przyjazd: 60);
    return PlanTrasy([OdcinekPlanu(rutyna: r, odjazd: od, przyjazd: od.add(const Duration(hours: 1)))]);
  }
}

Zdarzenie _zlecenie({int ilosc = 1, String dawka = '75 µg', DateTime? kiedy, bool pilne = false}) => Zdarzenie.nowe(
      autor: 'zglaszajacy',
      teraz: kiedy ?? _o(10),
      tresc: TrescZlecenie(
        kategoria: Kategoria.leki,
        nazwa: 'lewotyroksyna $dawka',
        dom: _punkty['P04']!.polozenie,
        punktDocelowy: 'P04',
        idLeku: 'lewotyroksyna',
        dawka: dawka,
        ilosc: ilosc,
        pilne: pilne,
      ),
    );

Zdarzenie _gotowosc(Zdarzenie zlecenie, String aptekaId, DateTime kiedy, {String autor = _apteka}) => Zdarzenie.nowe(
      autor: autor,
      teraz: kiedy,
      idZgloszenia: zlecenie.id,
      tresc: TrescOferta(ilosc: 1, punktId: aptekaId),
    );

Zdarzenie _nadane(Zdarzenie zlecenie, String punktId, DateTime kiedy) => Zdarzenie.nowe(
      autor: 'farmaceuta-$punktId',
      teraz: kiedy,
      idZgloszenia: zlecenie.id,
      tresc: TrescPrzekazane(punktId: punktId, kodPaczki: '$punktId-K7B'),
    );

Zdarzenie _rezygnacja(Zdarzenie co, DateTime kiedy) =>
    Zdarzenie.nowe(autor: co.autor, teraz: kiedy, idZgloszenia: co.idZgloszenia, tresc: TrescRezygnacja(idZdarzenia: co.id));

bool _zglosic(Zdarzenie zlecenie, String aptekaId, List<Zdarzenie> inne,
        {DateTime? teraz, List<PozycjaInwentarza>? inwentarz, bool trasa = true}) =>
    czyZglosicGotowosc(
      zlecenie: zlecenie,
      aptekaId: aptekaId,
      inwentarz: inwentarz ?? inwentarzDemo[aptekaId]!,
      zdarzenia: [..._demo, zlecenie, ...inne],
      punkty: _punkty,
      rutyny: const [],
      dyzury: _dyzury,
      planer: _Planer(trasa),
      teraz: teraz ?? _o(10),
    );

void main() {
  group('Odległość i czas czekania', () {
    test('Grochów i Kabaty do P04: ok. 8,4 i 16,3 km (jak w planie)', () {
      final p04 = _punkty['P04']!.polozenie;
      expect(odlegloscKm(_punkty['P10']!.polozenie, p04), closeTo(8.4, 0.3));
      expect(odlegloscKm(_punkty['P01']!.polozenie, p04), closeTo(16.3, 0.3));
    });

    test('5 min na km, najwyżej 1 h', () {
      expect(czasCzekania(8.4), const Duration(minutes: 42));
      expect(czasCzekania(16.3), const Duration(hours: 1));
      expect(czasCzekania(0), Duration.zero);
    });
  });

  group('czyZglosicGotowosc', () {
    final z = _zlecenie();

    test('dyżur, lek i trasa: tak', () {
      expect(_zglosic(z, 'P10', []), isTrue);
      expect(_zglosic(z, 'P01', []), isTrue);
    });

    test('poza dyżurem apteki: nie', () {
      expect(_zglosic(z, 'P10', [], teraz: _o(21)), isFalse);
    });

    test('inna dawka albo za mało opakowań: nie', () {
      expect(_zglosic(_zlecenie(dawka: '50 µg'), 'P10', []), isFalse);
      expect(_zglosic(_zlecenie(ilosc: 3), 'P10', []), isFalse);
    });

    test('brak trasy do punktu docelowego: nie', () {
      expect(_zglosic(z, 'P10', [], trasa: false), isFalse);
    });

    test('punkt, który nie jest apteką: nie', () {
      expect(_zglosic(z, 'P02', [], inwentarz: inwentarzDemo['P10']), isFalse);
    });

    test('raz już zgłoszona (także wycofana po „Nie mam”): nie drugi raz', () {
      final g = _gotowosc(z, 'P10', _o(10));
      expect(_zglosic(z, 'P10', [g]), isFalse);
      expect(_zglosic(z, 'P10', [g, _rezygnacja(g, _o(10, 5))]), isFalse);
    });

    test('ktoś już nadał albo zgłoszenie zamknięte: nie', () {
      expect(_zglosic(z, 'P10', [_nadane(z, 'P01', _o(10, 30))]), isFalse);
      final anulowane = Zdarzenie.nowe(autor: 'zglaszajacy', teraz: _o(10), idZgloszenia: z.id, tresc: const TrescAnulowane());
      expect(_zglosic(z, 'P10', [anulowane]), isFalse);
    });

    test('rezerwacje: P10 ma 2 opakowania, dwie GOTOWOŚCI po 1 zajmują wszystko', () {
      final inne1 = _zlecenie(kiedy: _o(9));
      final inne2 = _zlecenie(kiedy: _o(9, 30));
      final zajete = [inne1, inne2, _gotowosc(inne1, 'P10', _o(9)), _gotowosc(inne2, 'P10', _o(9, 30))];
      expect(rezerwacje([..._demo, ...zajete], aptekaId: 'P10', idLeku: 'lewotyroksyna', dawka: '75 µg'), 2);
      expect(_zglosic(z, 'P10', zajete), isFalse);

      // Wycofanie jednej zwalnia rezerwację.
      final zwolnione = [...zajete, _rezygnacja(zajete[2], _o(9, 45))];
      expect(_zglosic(z, 'P10', zwolnione), isTrue);
    });
  });

  group('Terminy i stan GOTOWOŚCI', () {
    final z = _zlecenie();
    final p10 = _gotowosc(z, 'P10', _o(10), autor: 'grochow');
    final p01 = _gotowosc(z, 'P01', _o(10), autor: 'kabaty');

    test('przykład z planu: Grochów 10:42, Kabaty 11:00', () {
      final t = terminyAptek(zdarzenia: [z, p10, p01], idZgloszenia: z.id, punkty: _punkty);
      expect(t, {'P10': _o(10, 42), 'P01': _o(11)});
    });

    test('dalsza apteka czeka co najmniej do „termin bliższej + 15 min”', () {
      final wczesnaKabaty = _gotowosc(z, 'P01', _o(9, 30), autor: 'kabaty');
      final t = terminyAptek(zdarzenia: [z, p10, wczesnaKabaty], idZgloszenia: z.id, punkty: _punkty);
      expect(t['P01'], _o(10, 57));
    });

    StanGotowosci stan(Zdarzenie g, List<Zdarzenie> inne, DateTime teraz) =>
        stanGotowosci(gotowosc: g, zdarzenia: [z, p10, p01, ...inne], punkty: _punkty, teraz: teraz);

    test('przed terminem czeka, po terminie „Spakuj”', () {
      expect((stan(p10, [], _o(10, 30)) as CzekajDo).termin, _o(10, 42));
      expect(stan(p10, [], _o(10, 42)), isA<Spakuj>());
    });

    test('Grochów nadał: u niego „Nadane”, Kabaty się wycofują bez odkładania', () {
      final nadane = _nadane(z, 'P10', _o(10, 50));
      expect(stan(p10, [nadane], _o(10, 51)), isA<Nadane>());
      final k = stan(p01, [nadane], _o(10, 51)) as Wycofaj;
      expect((k.odlozNaPolke, k.juzWycofana), (false, false));
    });

    test('Kabaty dowiedziały się po swoim terminie: „Nie wysyłaj, odłóż na półkę”', () {
      final nadane = _nadane(z, 'P10', _o(10, 50));
      expect((stan(p01, [nadane], _o(11, 5)) as Wycofaj).odlozNaPolke, isTrue);
      // Po zapisaniu REZYGNACJI komunikat zostaje.
      final r = _rezygnacja(p01, _o(11, 5));
      final k = stan(p01, [nadane, r], _o(12)) as Wycofaj;
      expect((k.odlozNaPolke, k.juzWycofana), (true, true));
    });

    test('„Nie mam” w Grochowie: Kabaty nie czekają na niego dłużej', () {
      final nieMam = _rezygnacja(p10, _o(10, 43));
      final g = stan(p10, [nieMam], _o(10, 44)) as Wycofaj;
      expect((g.odlozNaPolke, g.juzWycofana), (false, true));
      expect(stan(p01, [nieMam], _o(11)), isA<Spakuj>());
    });
  });

  group('krokApteki', () {
    final z = _zlecenie();
    const ja = 'laptop-aptek';

    List<NoweZdarzenieApteki> krok(List<Zdarzenie> inne, DateTime teraz, {Map<String, List<PozycjaInwentarza>>? inwentarz}) =>
        krokApteki(
          zdarzenia: [..._demo, z, ...inne],
          ja: ja,
          inwentarz: inwentarz ?? inwentarzDemo,
          punkty: _punkty,
          planer: const _Planer(true),
          teraz: teraz,
        );

    Zdarzenie zapisz(NoweZdarzenieApteki n, DateTime kiedy) =>
        Zdarzenie.nowe(autor: ja, tresc: n.tresc, idZgloszenia: n.idZgloszenia, teraz: kiedy);

    test('bez inwentarza nic nie robi', () {
      expect(krok([], _o(10), inwentarz: {}), isEmpty);
    });

    test('nowe zgłoszenie: GOTOWOŚĆ za obie apteki, drugi krok już nic', () {
      final nowe = krok([], _o(10));
      expect(nowe.map((n) => (n.tresc as TrescOferta).punktId), ['P01', 'P10']);
      expect(nowe.every((n) => n.idZgloszenia == z.id), isTrue);
      expect(krok([for (final n in nowe) zapisz(n, _o(10))], _o(10, 1)), isEmpty);
    });

    test('Grochów nadał: automat wycofuje Kabaty jeden raz', () {
      final gotowosci = [for (final n in krok([], _o(10))) zapisz(n, _o(10))];
      final nadane = _nadane(z, 'P10', _o(10, 50));
      final wycofania = krok([...gotowosci, nadane], _o(10, 55));
      expect(wycofania, hasLength(1));
      final r = wycofania.single.tresc as TrescRezygnacja;
      expect(r.idZdarzenia, gotowosci.firstWhere((g) => (g.tresc as TrescOferta).punktId == 'P01').id);
      expect(krok([...gotowosci, nadane, zapisz(wycofania.single, _o(10, 55))], _o(11)), isEmpty);
    });

    test('dwa zgłoszenia na 2 opakowania z P10 po 2 szt.: tylko pilne dostaje GOTOWOŚĆ z P10', () {
      final zwykle = _zlecenie(ilosc: 2, kiedy: _o(9));
      final pilne = _zlecenie(ilosc: 2, kiedy: _o(9, 30), pilne: true);
      final nowe = krokApteki(
        zdarzenia: [..._demo, zwykle, pilne],
        ja: ja,
        inwentarz: {'P10': inwentarzDemo['P10']!},
        punkty: _punkty,
        planer: const _Planer(true),
        teraz: _o(10),
      );
      expect(nowe.single.idZgloszenia, pilne.id);
    });
  });
}
