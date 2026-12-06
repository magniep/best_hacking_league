import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/inwentarz.dart';
import '../dane/urzadzenie.dart';
import 'components/app_colors.dart';
import 'components/big_choice_button.dart';
import 'components/option_button.dart';
import 'edytuj_rutyny_formularz.dart';
import 'ekran_apteki.dart';
import 'ekran_dyzurnego.dart';
import 'ekran_kuriera.dart';
import 'kim_jestem.dart';
import 'moje_zadanie.dart';
import 'os_czasu.dart';
import 'pomoc_w_punkcie_formularz.dart';
import 'potrzebuje_formularz.dart';
import 'stan_wymiany.dart';
import 'zegar_demo.dart';

class EkranStartowy extends StatelessWidget {
  const EkranStartowy({super.key});

  /// Odstęp między ramką zadania, dużymi przyciskami i „Moim panelem”.
  static const _odstepGrup = 16.0;

  /// Odstęp nad strefą demo i taki sam pod nią, do dolnej krawędzi
  /// (napis stanu wymiany ma własne 8 px pod tekstem).
  static const _odstepDemo = 22.0;

  /// Wysokość szarych przycisków w „Moim panelu”.
  static const _wysokoscPanelu = 48.0;

  void _otworz(BuildContext context, Widget strona) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => strona));
  }

  /// Jeden z głównych przycisków: równy udział w miejscu, które zostaje.
  Widget _przycisk(BigChoiceButton przycisk) => Expanded(
        child: Padding(padding: const EdgeInsets.only(top: 8), child: przycisk),
      );

  /// Przycisk w „Moim panelu”: rozciągnięty na całą wysokość wiersza.
  Widget _wPasku(BuildContext context, String label, Widget strona) => Expanded(
        child: OptionButton(label: label, dense: true, onPressed: () => _otworz(context, strona)),
      );

  @override
  Widget build(BuildContext context) {
    // Przycisk „Apteka” albo „Magazyn punktu” widzi tylko ten, kto prowadzi stan:
    // laptop ma inwentarz jakiegoś punktu albo w „Kim jestem” wybrano farmaceutę
    // lub dyżurnego z danych demo. Apteka ma leki, zwykły punkt żywność i higienę.
    final ja = context.watch<Urzadzenie>().id;
    final zInwentarzem = context.watch<Inwentarz>().punkty;
    final mojePunkty = punktyDemo.where((p) => zInwentarzem.contains(p.id) || idDyzurnegoDemo(p.id) == ja);
    final farmaceuta = mojePunkty.any((p) => p.category == 'apteka');
    final magazyn = mojePunkty.any((p) => p.category != 'apteka');
    return Scaffold(
      backgroundColor: AppColors.tlo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, _odstepDemo - 8),
              child: LayoutBuilder(
                  builder: (context, rozmiar) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Podział wysokości: zadanie 1/4, „Mój panel” i strefa demo (na samym dole)
                          // tyle, ile potrzebuje, a główne przyciski (zwykle trzy;
                          // farmaceuta ma dwa, dyżurny z magazynem cztery) dzielą równo
                          // całą resztę. Odstępy mieszczą się w swoich strefach.
                          SizedBox(height: rozmiar.maxHeight / 4, child: const MojeZadanie()),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: _odstepGrup - 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _przycisk(BigChoiceButton(
                                    title: 'Potrzebuję pomocy',
                                    subtitle: 'Brakuje mi niezbędnego leku, żywności albo środków higieny',
                                    color: AppColors.bordowy,
                                    onPressed: () => _otworz(context, const PotrzebujeFormularz()),
                                  )),
                                  if (farmaceuta || magazyn)
                                    _przycisk(BigChoiceButton(
                                      title: !magazyn ? 'Apteka' : (farmaceuta ? 'Apteka i magazyn' : 'Magazyn punktu'),
                                      subtitle: !magazyn
                                          ? 'Pakuję paczki z lekami i prowadzę stan apteki'
                                          : (farmaceuta
                                              ? 'Pakuję paczki i prowadzę stan: leki, żywność, higiena'
                                              : 'Pakuję paczki z żywnością i higieną, prowadzę stan magazynu'),
                                      heart: true,
                                      onPressed: () => _otworz(context, const EkranApteki()),
                                    )),
                                  // Laptop apteki stoi w aptece i nikogo nie wozi.
                                  if (!farmaceuta)
                                    _przycisk(BigChoiceButton(
                                      title: 'Moje rutyny',
                                      subtitle: 'Trasy, którymi regularnie jeżdżę i mogę przy okazji coś przewieźć',
                                      heart: true,
                                      onPressed: () => _otworz(context, const EdytujRutynyFormularz()),
                                    )),
                                  // Apteki mają dyżury (godziny otwarcia) w danych demo.
                                  if (!farmaceuta)
                                    _przycisk(BigChoiceButton(
                                      title: 'Dyżur w punkcie',
                                      subtitle: 'Zgłaszam się do pilnowania punktu paczkowego jako wolontariusz',
                                      heart: true,
                                      onPressed: () => _otworz(context, const PomocWPunkcieFormularz()),
                                    )),
                                ],
                              ),
                            ),
                          ),
                          // „Mój panel” (sztafeta, osoba B): zgłoszenia, kurier, dyżurny.
                          const Padding(
                            padding: EdgeInsets.only(top: _odstepGrup, bottom: 6),
                            child: Text(
                              'Mój panel:',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.jasnoszary),
                            ),
                          ),
                          SizedBox(
                            height: _wysokoscPanelu,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _wPasku(context, 'Zgłoszenia', const EkranOsiCzasu()),
                                const SizedBox(width: 8),
                                _wPasku(context, 'Kursy', const EkranKuriera()),
                                const SizedBox(width: 8),
                                _wPasku(context, 'Dyżur', const EkranDyzurnego()),
                              ],
                            ),
                          ),
                          // Strefa demo: większy odstęp od reszty, wszystko ściśnięte.
                          Padding(
                            padding: const EdgeInsets.only(top: _odstepDemo),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(
                                  height: 36,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Flexible(
                                        child: OptionButton(
                                          label: 'Kim jestem: ${context.watch<Urzadzenie>().nazwa ?? 'to urządzenie'}',
                                          outlined: true,
                                          dense: true,
                                          fontSize: 15,
                                          onPressed: () => _otworz(context, const KimJestem()),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(child: ZegarDemo()),
                                    ],
                                  ),
                                ),
                                const StanWymiany(),
                              ],
                            ),
                          ),
                        ],
                      )),
            ),
          ),
        ),
      ),
    );
  }
}
