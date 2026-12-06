import 'package:flutter/material.dart';

import '../dane/zdarzenie.dart';
import '../logika/punkt.dart';
import 'components/app_colors.dart';
import 'components/option_button.dart';
import 'components/text_input.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// Zakładka dyżurnego „Przyjmij” (zadanie A5; finalny_plan.md, rozdział 5,
/// „W punkcie: przyjęcie paczki”). Kurier przynosi paczkę, dyżurny przepisuje kod
/// z paczki i klika „Przyjmij”: powstaje PRZEKAZANE w tym punkcie.
///
/// Logika: `logika/punkt.dart` (`przyjmij`). UWAGA: napisany bez Fluttera, niesprawdzony.
class DyzurnyPrzyjmij extends StatefulWidget {
  const DyzurnyPrzyjmij({super.key, required this.punktId});

  final String punktId;

  @override
  State<DyzurnyPrzyjmij> createState() => _DyzurnyPrzyjmijState();
}

class _DyzurnyPrzyjmijState extends State<DyzurnyPrzyjmij> {
  final _kod = TextEditingController();

  /// Komunikat pod polem po ostatniej próbie (błąd albo potwierdzenie).
  String? _komunikat;
  bool _blad = false;

  @override
  void initState() {
    super.initState();
    _kod.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _kod.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ZdarzeniaBuilder(builder: (context, zdarzenia) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          const Text(
            'Kurier przyniósł paczkę? Przepisz kod z paczki.',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.bialy),
          ),
          const SizedBox(height: 12),
          SizedBox(width: 360, child: TextInput(controller: _kod, hint: 'np. L-P10-K7B', autofocus: true)),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OptionButton(
              label: 'Przyjmij do punktu',
              icon: Icons.inventory_2_outlined,
              selected: true,
              onPressed: _kod.text.trim().isEmpty ? () {} : () => _przyjmij(context, zdarzenia),
            ),
          ),
          if (_komunikat != null) ...[
            const SizedBox(height: 16),
            Text(
              _komunikat!,
              style: TextStyle(fontSize: 20, color: _blad ? const Color(0xFFFF8A80) : AppColors.bialy),
            ),
          ],
        ],
      );
    });
  }

  Future<void> _przyjmij(BuildContext context, List<Zdarzenie> zdarzenia) async {
    final wynik = przyjmij(zdarzenia, punktId: widget.punktId, kod: _kod.text);
    switch (wynik) {
      case PrzyjmijPaczke(:final idZgloszenia, :final tresc, :final toPunktDocelowy):
        await zapiszZdarzenie(
          context,
          idZgloszenia: idZgloszenia,
          tresc: tresc,
          potwierdzenie: 'Przyjęta: ${tresc.kodPaczki}.',
        );
        if (!mounted) return;
        setState(() {
          _blad = false;
          _komunikat = toPunktDocelowy
              ? 'Przyjęta ${tresc.kodPaczki}. To jej punkt docelowy: odłóż do „Odbiór”, odbiorca przyjdzie z hasłem.'
              : 'Przyjęta ${tresc.kodPaczki}. Pojedzie dalej: zobaczysz ją w „Do wydania”.';
          _kod.clear();
        });
      case NieznanyKod():
        setState(() {
          _blad = true;
          _komunikat = 'Nie znamy tego kodu. Sprawdź paczkę albo zaczekaj na wymianę danych i spróbuj jeszcze raz.';
        });
      case JuzWPunkcie():
        setState(() {
          _blad = false;
          _komunikat = 'Ta paczka jest już przyjęta w tym punkcie.';
        });
      case ZgloszenieZamkniete():
        setState(() {
          _blad = true;
          _komunikat = 'To zgłoszenie jest już zamknięte. Przyjmij paczkę jako zapas i odłóż osobno.';
        });
    }
  }
}
