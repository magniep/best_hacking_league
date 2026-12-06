import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';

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

  // Na demo magazyn w pamięci z danymi demo (patrz „Trzymanie danych” w README).
  final magazyn = MagazynWPamieci();
  await magazyn.dodajWiele(zdarzeniaDemo(DateTime.now()));

  final transport = await _uruchomBluetooth(magazyn);
  final synchronizator = Synchronizator(magazyn: magazyn, transport: transport)..start();

  runApp(
    MultiProvider(
      providers: [
        Provider<MagazynZdarzen>.value(value: magazyn),
        // Zmienne: ekran „Kim jestem” przełącza, kogo gra ten laptop na demo.
        ChangeNotifierProvider<Urzadzenie>(create: (_) => Urzadzenie.losowe()),
        // CSA z dyżurami (osoba B). Awaryjnie: const PlanerBezPrzesiadek().
        Provider<Planer>.value(value: const PlanerCsa()),
        ChangeNotifierProvider<Synchronizator>.value(value: synchronizator),
        // Zegar demo: „+15 min” na ekranie startowym.
        ChangeNotifierProvider<Zegar>(create: (_) => Zegar()),
        // Inwentarz apteki: tylko lokalnie, nie jest synchronizowany.
        ChangeNotifierProvider<Inwentarz>(create: (_) => Inwentarz()),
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
