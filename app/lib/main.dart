import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';

import 'dane/automat_apteki_w_tle.dart';
import 'dane/dane_demo.dart';
import 'dane/inwentarz.dart';
import 'dane/magazyn_zdarzen.dart';
import 'dane/urzadzenie.dart';
import 'dane/zegar.dart';
import 'komunikacja/bluetooth_transport.dart';
import 'komunikacja/synchronizator.dart';
import 'logika/planer.dart';
import 'ui/ekran_startowy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Zegar demo (przesunięcie „+15 min”); od niego liczą się też terminy ważności.
  final zegar = Zegar();

  // Na demo magazyn w pamięci z danymi demo (patrz „Trzymanie danych” w README).
  // Przeterminowanych zdarzeń od sąsiadów nie przyjmuje (dane/waznosc.dart).
  final magazyn = MagazynWPamieci(teraz: zegar.teraz);
  await magazyn.dodajWiele(zdarzeniaDemo(DateTime.now()));

  // Apteki i magazyny, w których imieniu działa ten laptop: POMOC_APTEKI=P01,P10
  // (P06 to magazyn żywności i higieny). Dostają inwentarz demo, a automat
  // wysyła za nie GOTOWOŚĆ.
  final inwentarz = Inwentarz();
  for (final id in (Platform.environment['POMOC_APTEKI'] ?? '').split(',').map((s) => s.trim())) {
    if (inwentarzDemo[id] case final pozycje?) inwentarz.dodajWiele(id, pozycje);
  }

  final transport = await _uruchomBluetooth(magazyn);
  // Co 10 s: sprzątanie przeterminowanych i wymiana z sąsiadami.
  final synchronizator = Synchronizator(magazyn: magazyn, transport: transport, teraz: zegar.teraz)..start();

  final urzadzenie = Urzadzenie.losowe();
  // CSA z dyżurami (osoba B). Awaryjnie: const PlanerBezPrzesiadek().
  const Planer planer = PlanerCsa();
  // GOTOWOŚĆ i wycofania aptek z POMOC_APTEKI, bez udziału farmaceuty.
  AutomatAptekiWTle(
    magazyn: magazyn,
    inwentarz: inwentarz,
    zegar: zegar,
    planer: planer,
    // Stałe ID urządzenia, nie osoba z „Kim jestem”: GOTOWOŚCI tego laptopa
    // mają jednego autora, nawet gdy w trakcie demo przełączymy rolę.
    // Ekran farmaceuty filtruje GOTOWOŚCI też po `urzadzenie.wlasneId`.
    ja: urzadzenie.wlasneId,
    punkty: {for (final p in punktyDemo) p.id: p},
  ).start();

  runApp(
    MultiProvider(
      providers: [
        Provider<MagazynZdarzen>.value(value: magazyn),
        // Zmienne: ekran „Kim jestem” przełącza, kogo gra ten laptop na demo.
        ChangeNotifierProvider<Urzadzenie>.value(value: urzadzenie),
        Provider<Planer>.value(value: planer),
        ChangeNotifierProvider<Synchronizator>.value(value: synchronizator),
        // Zegar demo: „+15 min” na ekranie startowym.
        ChangeNotifierProvider<Zegar>.value(value: zegar),
        // Inwentarz apteki: tylko lokalnie, nie jest synchronizowany.
        ChangeNotifierProvider<Inwentarz>.value(value: inwentarz),
      ],
      child: const Aplikacja(),
    ),
  );
}

/// Wymiana przez Bluetooth działa na Linuksie (gniazda RFCOMM w Pythonie).
/// Skrypt pomostu jest zasobem aplikacji; wypakowujemy go do pliku tymczasowego,
/// żeby dało się go uruchomić także ze zbudowanej aplikacji.
///
/// Zmienne środowiskowe (opcjonalne):
///   POMOC_SASIEDZI=AA:BB:CC:DD:EE:FF,tcp:192.168.1.5:4000   z kim się wymieniać
///   POMOC_TCP_PORT=4000                                      serwer w sieci lokalnej
///   POMOC_BEZ_BLUETOOTH=1                                    tylko TCP
Future<BluetoothTransport?> _uruchomBluetooth(MagazynZdarzen magazyn) async {
  if (!Platform.isLinux) return null;
  try {
    final kod = await rootBundle.loadString('pomost/pomost_bluetooth.py');
    final plik = File('${Directory.systemTemp.path}/pomoc_sasiedzka_pomost_$pid.py');
    await plik.writeAsString(kod);

    final srodowisko = Platform.environment;
    final transport = BluetoothTransport(
      sciezkaSkryptu: plik.path,
      argumenty: [
        if (srodowisko['POMOC_SASIEDZI'] case final sasiedzi?) ...['--sasiedzi', sasiedzi],
        if (srodowisko['POMOC_TCP_PORT'] case final port?) ...['--tcp-port', port],
        if (srodowisko['POMOC_BEZ_BLUETOOTH'] == '1') '--bez-bluetooth',
      ],
    );
    await transport.uruchom(magazyn);
    return transport;
  } catch (e) {
    stderr.writeln('Bluetooth nie wystartował: $e');
    return null;
  }
}

class Aplikacja extends StatelessWidget {
  const Aplikacja({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pomoc sąsiedzka',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1B7F3B),
        useMaterial3: true,
      ),
      home: const EkranStartowy(),
    );
  }
}
