import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dane/dane_demo.dart';
import 'dane/magazyn_zdarzen.dart';
import 'dane/urzadzenie.dart';
import 'logika/planer.dart';
import 'ui/ekran_startowy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Na razie magazyn w pamięci z danymi demo. Osoba 2 podmienia go na SQLite.
  final magazyn = MagazynWPamieci();
  await magazyn.dodajWiele(zdarzeniaDemo(DateTime.now()));

  runApp(
    MultiProvider(
      providers: [
        Provider<MagazynZdarzen>.value(value: magazyn),
        Provider<Urzadzenie>.value(value: Urzadzenie.losowe()),
        // Osoba 4 podmienia atrapę na planer CSA.
        Provider<Planer>.value(value: const PlanerBezPrzesiadek()),
      ],
      child: const Aplikacja(),
    ),
  );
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
