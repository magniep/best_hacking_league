import 'package:flutter/material.dart';

import 'components/app_colors.dart';
import 'components/big_choice_button.dart';
import 'edytuj_rutyny_formularz.dart';
import 'inwentarz_apteki.dart';
import 'moje_zadanie.dart';
import 'pomoc_w_punkcie_formularz.dart';
import 'potrzebuje_formularz.dart';
import 'stan_wymiany.dart';
import 'zegar_demo.dart';

class EkranStartowy extends StatelessWidget {
  const EkranStartowy({super.key});

  static const _wysokoscPrzycisku = 92.0;

  void _otworz(BuildContext context, Widget strona) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => strona));
  }

  Widget _przycisk(BigChoiceButton przycisk) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: SizedBox(height: _wysokoscPrzycisku, child: przycisk),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.tlo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ramka zajmuje całe miejsce, które zostaje nad przyciskami.
                  const Expanded(child: MojeZadanie()),
                  _przycisk(BigChoiceButton(
                    title: 'Potrzebuję leku',
                    subtitle: 'Lek z apteki do punktu przy moim domu',
                    color: AppColors.bordowy,
                    onPressed: () => _otworz(context, const PotrzebujeFormularz()),
                  )),
                  _przycisk(BigChoiceButton(
                    title: 'Apteka: inwentarz',
                    subtitle: 'Jestem farmaceutą: wpisuję leki, które apteka ma na stanie',
                    heart: true,
                    onPressed: () => _otworz(context, const InwentarzApteki()),
                  )),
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
                  const SizedBox(height: 8),
                  const StanWymiany(),
                  const ZegarDemo(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
