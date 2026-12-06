import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/magazyn_zdarzen.dart';
import '../dane/model.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import '../logika/rutyny.dart';
import 'components/app_colors.dart';
import 'components/form_page.dart';
import 'components/option_button.dart';
import 'dodaje_rutyne_formularz.dart';
import 'zapis.dart';
import 'zdarzenia_builder.dart';

/// „Edytuj rutyny”: lista moich rutyn z edycją i usuwaniem oraz dodawanie nowej.
class EdytujRutynyFormularz extends StatelessWidget {
  const EdytujRutynyFormularz({super.key});

  void _otworzFormularz(BuildContext context, [Zdarzenie? edytowana]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DodajeRutyneFormularz(edytowana: edytowana)),
    );
  }

  Future<void> _usun(BuildContext context, Zdarzenie rutyna) async {
    final komunikaty = ScaffoldMessenger.of(context);
    await context.read<MagazynZdarzen>().dodaj(Zdarzenie.nowe(
          autor: context.read<Urzadzenie>().id,
          teraz: context.read<Zegar>().teraz(),
          tresc: TrescRezygnacja(idZdarzenia: rutyna.id),
        ));
    komunikaty.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.bialy,
        content: Text(
          'Usunięto rutynę: ${(rutyna.tresc as TrescRutyna).nazwa}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.black),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ja = context.watch<Urzadzenie>().id;
    return ZdarzeniaBuilder(
      builder: (context, zdarzenia) {
        final rutyny = aktywneRutyny(zdarzenia, autor: ja);
        return FormPage(
          title: 'Moje rutyny',
          saveLabel: 'Dodaj rutynę',
          onSave: () => _otworzFormularz(context),
          children: [
            if (rutyny.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Nie masz jeszcze żadnej rutyny. Dodaj trasę, którą i tak jeździsz, '
                  'a damy znać, gdy coś będzie po drodze.',
                  style: TextStyle(fontSize: 20, color: AppColors.jasnoszary),
                ),
              ),
            for (final rutyna in rutyny)
              _KartaRutyny(
                rutyna: rutyna,
                onEdytuj: () => _otworzFormularz(context, rutyna),
                onUsun: () => _usun(context, rutyna),
              ),
          ],
        );
      },
    );
  }
}

class _KartaRutyny extends StatelessWidget {
  const _KartaRutyny({required this.rutyna, required this.onEdytuj, required this.onUsun});

  final Zdarzenie rutyna;
  final VoidCallback onEdytuj;
  final VoidCallback onUsun;

  static String _punkt(String id) => punktyDemo.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? id;

  static String _dni(List<int> dni) {
    final posortowane = [...dni]..sort();
    if (posortowane.length == 7) return 'codziennie';
    final kolejne = posortowane.length > 2 && posortowane.last - posortowane.first == posortowane.length - 1;
    if (kolejne) return '${nazwyDniKrotkie[posortowane.first - 1]}–${nazwyDniKrotkie[posortowane.last - 1]}';
    return posortowane.map((d) => nazwyDniKrotkie[d - 1]).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final t = rutyna.tresc as TrescRutyna;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.ciemnoszary, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.nazwa, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.bialy)),
          const SizedBox(height: 4),
          Text(
            '${_punkt(t.zPunktu)} → ${_punkt(t.doPunktu)}',
            style: const TextStyle(fontSize: 18, color: AppColors.bialy),
          ),
          Text(
            '${_dni(t.dni)}, ${godzinaZMinut(t.odjazd)}–${godzinaZMinut(t.przyjazd)}',
            style: const TextStyle(fontSize: 17, color: AppColors.jasnoszary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OptionButton(icon: Icons.edit, label: 'Edytuj', selected: true, onPressed: onEdytuj),
              OptionButton(icon: Icons.delete_outline, label: 'Usuń', onPressed: onUsun, outlined: true),
            ],
          ),
        ],
      ),
    );
  }
}
