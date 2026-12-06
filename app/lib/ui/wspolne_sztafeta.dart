// Drobne wspólne rzeczy ekranów sztafety (kurier, dyżurny).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/magazyn_zdarzen.dart';
import '../dane/model.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import 'components/app_colors.dart';
import 'zapis.dart';

String nazwaPunktu(String id) => punktyDemo.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? id;

String hhmm(DateTime t) => godzinaZMinut(t.hour * 60 + t.minute);

/// „dziś 12:15”, „jutro 9:00”, „pt. 16:00”.
String kiedy(DateTime t, DateTime teraz) {
  final dni = DateTime(t.year, t.month, t.day).difference(DateTime(teraz.year, teraz.month, teraz.day)).inDays;
  final dzien = switch (dni) {
    0 => 'dziś',
    1 => 'jutro',
    _ => nazwyDniKrotkie[t.weekday - 1],
  };
  return '$dzien o ${hhmm(t)}';
}

/// Zapisuje zdarzenie (autor i czas z providerów) i pokazuje krótkie potwierdzenie.
/// W odróżnieniu od `zapiszIWroc` zostaje na tym samym ekranie.
Future<void> zapiszZdarzenie(
  BuildContext context, {
  required Tresc tresc,
  required String potwierdzenie,
  String? idZgloszenia,
}) async {
  await zapiszZdarzenieJako(
    context,
    autor: context.read<Urzadzenie>().id,
    teraz: context.read<Zegar>().teraz(),
    tresc: tresc,
    potwierdzenie: potwierdzenie,
    idZgloszenia: idZgloszenia,
  );
}

/// Jak [zapiszZdarzenie], ale z podanym autorem i czasem. Potrzebne np. przy
/// wycofaniu GOTOWOŚCI apteki, którą automat podpisał `Urzadzenie.wlasneId`.
Future<void> zapiszZdarzenieJako(
  BuildContext context, {
  required String autor,
  required DateTime teraz,
  required Tresc tresc,
  required String potwierdzenie,
  String? idZgloszenia,
}) async {
  final magazyn = context.read<MagazynZdarzen>();
  final komunikaty = ScaffoldMessenger.of(context);
  await magazyn.dodaj(Zdarzenie.nowe(autor: autor, tresc: tresc, idZgloszenia: idZgloszenia, teraz: teraz));
  komunikaty.showSnackBar(SnackBar(
    backgroundColor: Colors.white,
    duration: const Duration(seconds: 4),
    content: Text(
      potwierdzenie,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.black),
    ),
  ));
}

/// Ciemna karta z nagłówkiem, treścią i przyciskami pod spodem.
class KartaSztafety extends StatelessWidget {
  const KartaSztafety({
    super.key,
    required this.naglowek,
    required this.tytul,
    this.opis,
    this.akcje = const [],
    this.wyroznij = false,
  });

  /// Mały szary napis nad tytułem, np. „Twój kurs”.
  final String naglowek;
  final String tytul;
  final String? opis;
  final List<Widget> akcje;

  /// Biała gruba obwódka: wymaga reakcji.
  final bool wyroznij;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.ciemnoszary,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: wyroznij ? AppColors.bialy : Colors.transparent, width: 2.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(naglowek, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.jasnoszary)),
          const SizedBox(height: 6),
          Text(tytul, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.bialy)),
          if (opis != null) ...[
            const SizedBox(height: 6),
            Text(opis!, style: const TextStyle(fontSize: 18, color: AppColors.jasnoszary)),
          ],
          if (akcje.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: akcje),
          ],
        ],
      ),
    );
  }
}

/// Spokojny tekst, gdy lista jest pusta.
class PustaLista extends StatelessWidget {
  const PustaLista(this.tekst, {super.key});

  final String tekst;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(tekst, style: const TextStyle(fontSize: 20, color: AppColors.szary)),
      );
}
