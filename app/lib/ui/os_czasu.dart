import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import '../logika/os_czasu.dart';
import '../logika/planer.dart';
import 'components/app_colors.dart';
import 'components/option_button.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// „Moje zgłoszenia”: oś czasu każdego zgłoszenia tej osoby (zadanie A6;
/// finalny_plan.md, rozdział 5 „Oś czasu zgłaszającego”). Etapy z godzinami,
/// szacowany czas odbioru i szczery komunikat, gdy brak apteki albo trasy.
///
/// Logika: `logika/os_czasu.dart`. UWAGA: napisany bez Fluttera, niesprawdzony.
class EkranOsiCzasu extends StatelessWidget {
  const EkranOsiCzasu({super.key});

  @override
  Widget build(BuildContext context) {
    final ja = context.watch<Urzadzenie>().id;
    final teraz = context.watch<Zegar>().teraz();
    final planer = Provider.of<Planer>(context, listen: false);
    final punkty = {for (final p in punktyDemo) p.id: p};

    return Scaffold(
      backgroundColor: AppColors.tlo,
      appBar: AppBar(
        backgroundColor: AppColors.tlo,
        foregroundColor: AppColors.bialy,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 72,
        iconTheme: const IconThemeData(size: 32, color: AppColors.bialy),
        title: const Text(
          'Moje zgłoszenia',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.bialy),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ZdarzeniaBuilder(builder: (context, zdarzenia) {
              // Najnowsze na górze.
              final moje = [
                for (final z in zdarzenia)
                  if (z.autor == ja && z.tresc is TrescZlecenie) z,
              ]..sort((a, b) => b.utworzono.compareTo(a.utworzono));
              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  if (moje.isEmpty)
                    const PustaLista('Nie masz zgłoszeń. Zgłoś potrzebę przyciskiem „Potrzebuję pomocy”.'),
                  for (final z in moje)
                    _KartaZgloszenia(
                      zlecenie: z,
                      os: osCzasu(zdarzenia: zdarzenia, idZgloszenia: z.id, punkty: punkty, planer: planer, teraz: teraz),
                      teraz: teraz,
                    ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _KartaZgloszenia extends StatelessWidget {
  const _KartaZgloszenia({required this.zlecenie, required this.os, required this.teraz});

  final Zdarzenie zlecenie;
  final OsCzasu os;
  final DateTime teraz;

  @override
  Widget build(BuildContext context) {
    final t = zlecenie.tresc as TrescZlecenie;
    final cel = t.punktDocelowy == null ? '' : ' → ${nazwaPunktu(t.punktDocelowy!)}';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.ciemnoszary,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: os.komunikat != null ? AppColors.bialy : Colors.transparent, width: 2.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtykietaKategorii(t.kategoria),
          const SizedBox(height: 8),
          Text(
            '${t.nazwa} × ${t.ilosc}$cel${t.pilne ? ', PILNE' : ''}',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.bialy),
          ),
          const SizedBox(height: 12),
          for (final (i, e) in os.etapy.indexed) _Etap(etap: e, ostatni: i == os.etapy.length - 1),
          if (os.szacowanyOdbior != null) ...[
            const SizedBox(height: 8),
            Text(
              'Do odbioru ok. ${kiedy(os.szacowanyOdbior!, teraz)} (stan na ${hhmm(teraz)})',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.bialy),
            ),
          ],
          if (os.komunikat != null) ...[
            const SizedBox(height: 10),
            Text(os.komunikat!, style: const TextStyle(fontSize: 19, color: AppColors.bialy)),
          ],
          if (!os.zamknieta) ...[
            const SizedBox(height: 14),
            OptionButton(
              label: 'Anuluj zgłoszenie',
              outlined: true,
              onPressed: () => _anuluj(context),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _anuluj(BuildContext context) async {
    final tak = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Anulować zgłoszenie?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        content: const Text('Apteki i kurierzy przestaną się nim zajmować.', style: TextStyle(fontSize: 20)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Nie', style: TextStyle(fontSize: 20))),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Anuluj zgłoszenie', style: TextStyle(fontSize: 20))),
        ],
      ),
    );
    if (tak != true || !context.mounted) return;
    await zapiszZdarzenie(
      context,
      idZgloszenia: zlecenie.id,
      tresc: const TrescAnulowane(powod: 'anulowane przez zgłaszającego'),
      potwierdzenie: 'Zgłoszenie anulowane.',
    );
  }
}

class _Etap extends StatelessWidget {
  const _Etap({required this.etap, required this.ostatni});

  final EtapOsi etap;
  final bool ostatni;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(hhmm(etap.kiedy), style: const TextStyle(fontSize: 18, color: AppColors.jasnoszary)),
          ),
          Icon(ostatni ? Icons.radio_button_checked : Icons.check, size: 20, color: AppColors.bialy),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              etap.opis,
              style: TextStyle(
                fontSize: 19,
                color: AppColors.bialy,
                fontWeight: ostatni ? FontWeight.w800 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
