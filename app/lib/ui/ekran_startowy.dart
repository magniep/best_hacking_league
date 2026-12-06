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

  void _otworz(BuildContext context, Widget strona) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => strona));
  }

  /// Jeden z czterech głównych przycisków: równy udział w swojej połowie ekranu.
  Widget _przycisk(BigChoiceButton przycisk) => Expanded(
        child: Padding(padding: const EdgeInsets.only(top: 8), child: przycisk),
      );

  /// Przycisk w pasku sztafety: rozciągnięty na całą wysokość paska.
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
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Stały podział wysokości (w dwunastych): zadanie 3, główne
                  // przyciski 6 (trzy; farmaceuta ma „Apteka” zamiast „Edytuj
                  // rutyny”, dyżurny z magazynem ma cztery), pasek sztafety 1,
                  // strefa demo 2.
                  const Expanded(flex: 3, child: MojeZadanie()),
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _przycisk(BigChoiceButton(
                          title: 'Potrzebuję pomocy',
                          subtitle: 'Lek, żywność albo higiena do punktu przy moim domu',
                          color: AppColors.bordowy,
                          onPressed: () => _otworz(context, const PotrzebujeFormularz()),
                        )),
                        if (farmaceuta || magazyn)
                          _przycisk(BigChoiceButton(
                            title: !magazyn ? 'Apteka' : (farmaceuta ? 'Apteka i magazyn' : 'Magazyn punktu'),
                            subtitle: !magazyn
                                ? 'Jestem farmaceutą: paczki do spakowania i stan leków'
                                : (farmaceuta
                                    ? 'Paczki do spakowania i stan: leki, żywność, higiena'
                                    : 'Żywność i higiena: paczki do spakowania i stan magazynu'),
                            heart: true,
                            onPressed: () => _otworz(context, const EkranApteki()),
                          )),
                        // Laptop apteki stoi w aptece i nikogo nie wozi.
                        if (!farmaceuta)
                          _przycisk(BigChoiceButton(
                            title: 'Edytuj rutyny',
                            subtitle: 'Trasy, którymi i tak jeżdżę i mogę coś przewieźć',
                            heart: true,
                            onPressed: () => _otworz(context, const EdytujRutynyFormularz()),
                          )),
                        _przycisk(BigChoiceButton(
                          title: 'Dyżur w punkcie',
                          subtitle: 'Zgłaszam się do pilnowania punktu paczkowego jako wolontariusz',
                          heart: true,
                          onPressed: () => _otworz(context, const PomocWPunkcieFormularz()),
                        )),
                      ],
                    ),
                  ),
                  // Sztafeta (osoba B): zgłoszenia, kurier, dyżurny.
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _wPasku(context, 'Moje zgłoszenia', const EkranOsiCzasu()),
                          const SizedBox(width: 8),
                          _wPasku(context, 'Moje kursy', const EkranKuriera()),
                          const SizedBox(width: 8),
                          _wPasku(context, 'Dyżurny punktu', const EkranDyzurnego()),
                        ],
                      ),
                    ),
                  ),
                  // Strefa demo: większy odstęp od reszty, wszystko ściśnięte.
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: Column(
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
                          // Stan wymiany dostaje resztę strefy; gdy jest za wysoki
                          // (dwie linie i małe okno), zmniejsza się zamiast ucinać.
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, rozmiar) => FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.topLeft,
                                child: SizedBox(width: rozmiar.maxWidth, child: const StanWymiany()),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
