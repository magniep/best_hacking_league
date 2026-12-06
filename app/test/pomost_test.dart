// Wymiana przez prawdziwy pomost (pomost/pomost_bluetooth.py), ale po TCP na
// localhost zamiast Bluetootha: dwa procesy pomostu, dwa magazyny w pamięci.
// Sprawdza całą drogę aplikacja -> pomost -> pomost -> aplikacja poza samym radiem.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pomoc_sasiedzka/dane/magazyn_zdarzen.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/komunikacja/bluetooth_transport.dart';

const _skrypt = 'pomost/pomost_bluetooth.py';
final _teraz = DateTime(2026, 12, 6, 10, 0);

Future<int> _wolnyPort() async {
  final gniazdo = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = gniazdo.port;
  await gniazdo.close();
  return port;
}

BluetoothTransport _transport(int port, int portSasiada) => BluetoothTransport(
      sciezkaSkryptu: _skrypt,
      argumenty: ['--bez-bluetooth', '--tcp-port', '$port', '--sasiedzi', 'tcp:127.0.0.1:$portSasiada'],
    );

Zdarzenie _zlecenie(String lek) => Zdarzenie.nowe(
      autor: 'laptop-a',
      teraz: _teraz,
      tresc: TrescZlecenie(kategoria: Kategoria.leki, nazwa: lek, dom: const LatLng(52.2, 21.0), adres: 'ul. Testowa 1'),
    );

void main() {
  test('dwa laptopy wymieniają zdarzenia w obie strony i mają ten sam skrót', () async {
    final portA = await _wolnyPort();
    final portB = await _wolnyPort();
    final magazynA = MagazynWPamieci();
    final magazynB = MagazynWPamieci();
    final a = _transport(portA, portB);
    final b = _transport(portB, portA);
    addTearDown(a.zamknij);
    addTearDown(b.zamknij);

    final zamkniecie = Zdarzenie.nowe(autor: 'laptop-a', teraz: _teraz, tresc: const TrescDostarczone(punktId: 'P04'));
    await magazynA.dodajWiele([_zlecenie('insulina'), zamkniecie]);
    await magazynB.dodaj(Zdarzenie.nowe(
      autor: 'laptop-b',
      teraz: _teraz,
      tresc: const TrescMamNadmiar(nazwa: 'salbutamol', ilosc: 2),
    ));

    await a.uruchom(magazynA);
    await b.uruchom(magazynB);
    expect(a.blad, isNull);
    expect(a.sasiedzi.single.adres, 'tcp:127.0.0.1:$portB');

    final odebraneB = b.odebrane.first;
    final wynik = await a.synchronizuj(magazynA);

    expect(wynik.bezZmian, isFalse);
    expect(wynik.wyslane, 2);
    expect(wynik.odebrane, 1);
    expect(a.ostatniPartnerzy, hasLength(1));

    // Laptop B dostał oba zdarzenia, zamknięcie (wyższy priorytet) jako pierwsze.
    final uB = await odebraneB.timeout(const Duration(seconds: 5));
    expect(uB.map((z) => z.typ), [TypZdarzenia.dostarczone, TypZdarzenia.zlecenie]);
    expect((uB.last.tresc as TrescZlecenie).adres, 'ul. Testowa 1');

    expect(magazynA.identyfikatory(), hasLength(3));
    expect(magazynA.skrot(), magazynB.skrot());

    // Druga wymiana: skróty równe, nic nie idzie.
    final drugi = await a.synchronizuj(magazynA);
    expect(drugi.bezZmian, isTrue);
    expect(drugi.wyslane, 0);
    expect(drugi.odebrane, 0);

    // Nowe zdarzenie na B dociera do A, gdy to B zaczyna wymianę.
    await magazynB.dodaj(_zlecenie('adrenalina'));
    final trzeci = await b.synchronizuj(magazynB);
    expect(trzeci.wyslane, 1);
    expect(magazynA.identyfikatory(), hasLength(4));
    expect(magazynA.skrot(), magazynB.skrot());
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('brak sąsiada nie psuje aplikacji: wynik pusty, błąd zapisany', () async {
    final port = await _wolnyPort();
    final martwy = await _wolnyPort();
    final magazyn = MagazynWPamieci();
    final t = _transport(port, martwy);
    addTearDown(t.zamknij);
    await magazyn.dodaj(_zlecenie('insulina'));
    await t.uruchom(magazyn);

    final wynik = await t.synchronizuj(magazyn);
    expect(wynik.bezZmian, isTrue);
    expect(t.ostatniPartnerzy, isEmpty);
    expect(t.ostatnieBledy, hasLength(1));
    expect(magazyn.identyfikatory(), hasLength(1));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('zgłoszenie z trybu samodzielnego (laptop bez aplikacji) wczytuje się w aplikacji', () async {
    final portApki = await _wolnyPort();
    final portSkryptu = await _wolnyPort();
    final skrypt = await Process.start('python3', [
      '-B', _skrypt, '--samodzielnie', '--bez-bluetooth',
      '--tcp-port', '$portSkryptu', '--sasiedzi', 'tcp:127.0.0.1:$portApki',
    ]);
    addTearDown(skrypt.kill);
    skrypt.stdin.writeln('potrzebuje insulina | ul. Mickiewicza 27 m. 3');
    skrypt.stdin.writeln('mam salbutamol 2');
    await skrypt.stdin.flush();

    final magazyn = MagazynWPamieci();
    final t = _transport(portApki, portSkryptu);
    addTearDown(t.zamknij);
    await t.uruchom(magazyn);

    // Skrypt potrzebuje chwili na start serwera; próbujemy do skutku.
    for (var i = 0; i < 20 && magazyn.identyfikatory().length < 2; i++) {
      t.wymusNastepna = true;
      await t.synchronizuj(magazyn);
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }

    final zdarzenia = await magazyn.wszystkie();
    final zlecenie = zdarzenia.map((z) => z.tresc).whereType<TrescZlecenie>().single;
    expect(zlecenie.nazwa, 'insulina');
    expect(zlecenie.adres, 'ul. Mickiewicza 27 m. 3');
    final nadmiar = zdarzenia.map((z) => z.tresc).whereType<TrescMamNadmiar>().single;
    expect((nadmiar.nazwa, nadmiar.ilosc), ('salbutamol', 2));
    final z = zdarzenia.firstWhere((z) => z.typ == TypZdarzenia.zlecenie);
    expect(z.idZgloszenia, z.id);
    expect(z.wazneDo.isAfter(DateTime.now()), isTrue);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('brak Pythona: aplikacja działa dalej bez wymiany', () async {
    final magazyn = MagazynWPamieci();
    final t = BluetoothTransport(sciezkaSkryptu: _skrypt, python: 'nie-ma-takiego-programu');
    addTearDown(t.zamknij);
    await t.uruchom(magazyn);
    expect(t.dziala, isFalse);
    expect(t.blad, isNotNull);
    expect((await t.synchronizuj(magazyn)).bezZmian, isTrue);
  });
}
