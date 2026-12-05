import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dane/dane_demo.dart';
import 'dane/magazyn_zdarzen.dart';
import 'logika/planer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Na razie magazyn w pamięci z danymi demo. Osoba 2 podmienia go na SQLite.
  final magazyn = MagazynWPamieci();
  await magazyn.dodajWiele(zdarzeniaDemo(DateTime.now()));

  runApp(
    MultiProvider(
      providers: [
        Provider<MagazynZdarzen>.value(value: magazyn),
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

/// Tymczasowy ekran: pokazuje, że szkielet działa. Osoba 3 zastępuje go swoimi ekranami.
class EkranStartowy extends StatelessWidget {
  const EkranStartowy({super.key});

  @override
  Widget build(BuildContext context) {
    final magazyn = context.read<MagazynZdarzen>();
    return Scaffold(
      appBar: AppBar(title: const Text('Pomoc sąsiedzka – szkielet')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Punkty przekazania: ${punktyDemo.length}'),
            Text('Zdarzenia w magazynie: ${magazyn.identyfikatory().length}'),
            const SizedBox(height: 8),
            SelectableText('Skrót bazy: ${magazyn.skrot().substring(0, 12)}…'),
          ],
        ),
      ),
    );
  }
}
