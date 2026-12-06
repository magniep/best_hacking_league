import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/urzadzenie.dart';
import '../dane/zegar.dart';
import '../logika/sztafeta.dart';
import 'components/app_colors.dart';
import 'components/option_button.dart';
import 'dyzurny_do_wydania.dart';
import 'dyzurny_w_punkcie.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// Ekran dyżurnego punktu: szkielet zakładek. Dyżurny jako jedyny zapisuje ruch
/// paczek (finalny_plan.md, rozdział 3). Każda zakładka jest w osobnym pliku:
///
/// | Zakładka   | Plik                       | Kto      |
/// |------------|----------------------------|----------|
/// | Przyjmij   | `dyzurny_przyjmij.dart`    | osoba A  |
/// | Do wydania | `dyzurny_do_wydania.dart`  | osoba B  |
/// | Odbiór     | `dyzurny_odbior.dart`      | osoba A  |
/// | W punkcie  | `dyzurny_w_punkcie.dart`   | osoba B  |
///
/// Punkt: ten, w którym urządzenie (albo osoba z „Kim jestem”) ma dziś dyżur.
/// Bez dyżuru można wybrać punkt ręcznie (na próby).
class EkranDyzurnego extends StatefulWidget {
  const EkranDyzurnego({super.key});

  @override
  State<EkranDyzurnego> createState() => _EkranDyzurnegoState();
}

class _EkranDyzurnegoState extends State<EkranDyzurnego> {
  String? _wybranyRecznie;

  @override
  Widget build(BuildContext context) {
    final ja = context.watch<Urzadzenie>().id;
    final teraz = context.watch<Zegar>().teraz();
    return ZdarzeniaBuilder(builder: (context, zdarzenia) {
      final punktId = _wybranyRecznie ?? mojPunkt(zdarzenia, autor: ja, teraz: teraz);
      return DefaultTabController(
        length: 4,
        initialIndex: 1,
        child: Scaffold(
          backgroundColor: AppColors.tlo,
          appBar: AppBar(
            backgroundColor: AppColors.tlo,
            foregroundColor: AppColors.bialy,
            surfaceTintColor: Colors.transparent,
            toolbarHeight: 72,
            iconTheme: const IconThemeData(size: 32, color: AppColors.bialy),
            title: Text(
              punktId == null ? 'Dyżurny' : 'Dyżurny: ${nazwaPunktu(punktId)}',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.bialy),
            ),
            bottom: punktId == null
                ? null
                : const TabBar(
                    labelColor: AppColors.bialy,
                    unselectedLabelColor: AppColors.jasnoszary,
                    indicatorColor: AppColors.bialy,
                    labelStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    unselectedLabelStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w400),
                    tabs: [
                      Tab(text: 'Przyjmij'),
                      Tab(text: 'Do wydania'),
                      Tab(text: 'Odbiór'),
                      Tab(text: 'W punkcie'),
                    ],
                  ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: punktId == null
                    ? _bezDyzuru()
                    : TabBarView(children: [
                        // Osoba A: podmienia na DyzurnyPrzyjmij(punktId: punktId).
                        const _Wkrotce('Przyjęcie paczki (kod → PRZEKAZANE): zakładka osoby A.'),
                        DyzurnyDoWydania(punktId: punktId),
                        // Osoba A: podmienia na DyzurnyOdbior(punktId: punktId).
                        const _Wkrotce('Wydanie odbiorcy na hasło (DOSTARCZONE): zakładka osoby A.'),
                        DyzurnyWPunkcie(punktId: punktId),
                      ]),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _bezDyzuru() => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Nie masz dziś dyżuru.',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.bialy),
          ),
          const SizedBox(height: 8),
          const Text(
            'Zapisz się w „Dyżur w punkcie” albo wybierz dyżurnego w „Kim jestem”. '
            'Na próby możesz też wybrać punkt tutaj:',
            style: TextStyle(fontSize: 18, color: AppColors.jasnoszary),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final p in punktyDemo)
              OptionButton(label: p.name, onPressed: () => setState(() => _wybranyRecznie = p.id)),
          ]),
        ],
      );
}

class _Wkrotce extends StatelessWidget {
  const _Wkrotce(this.tekst);

  final String tekst;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text(tekst, style: const TextStyle(fontSize: 20, color: AppColors.szary)),
      );
}
