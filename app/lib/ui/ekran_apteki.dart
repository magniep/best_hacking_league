import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/dane_demo.dart';
import '../dane/inwentarz.dart';
import '../dane/urzadzenie.dart';
import '../dane/zegar.dart';
import '../logika/apteka.dart';
import '../logika/wybor_apteki.dart';
import 'components/app_colors.dart';
import 'components/option_button.dart';
import 'inwentarz_apteki.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// Ekran farmaceuty (zadanie A4; finalny_plan.md, rozdział 4). Farmaceuta nie
/// odpowiada na każde zgłoszenie: GOTOWOŚĆ wysyła automat apteki. Tu widzi tylko
/// to, co ma zrobić rękami:
///   „Spakuj”: pakuje lek, pisze kod na paczce, klika „Nadane” albo „Nie mam”,
///   „Nie wysyłaj, odłóż na półkę”: inna apteka nadała pierwsza,
///   czekające: apteka zgłosiła gotowość, ale bliższa ma jeszcze czas.
///
/// Logika: `logika/apteka.dart`. UWAGA: napisany bez Fluttera, niesprawdzony.
class EkranApteki extends StatefulWidget {
  const EkranApteki({super.key});

  @override
  State<EkranApteki> createState() => _EkranAptekiState();
}

class _EkranAptekiState extends State<EkranApteki> {
  /// Kod paczki nadany przy „Spakuj” (ID GOTOWOŚCI -> kod), żeby nie zmieniał się
  /// przy każdym odświeżeniu ekranu.
  final _kody = <String, String>{};

  /// „Nie wysyłaj”, które farmaceuta już potwierdził (tylko na tym ekranie).
  final _odlozone = <String>{};

  @override
  Widget build(BuildContext context) {
    // Automat podpisuje GOTOWOŚCI własnym ID laptopa, nie ID osoby z „Kim jestem”.
    final ja = context.watch<Urzadzenie>().wlasneId;
    final teraz = context.watch<Zegar>().teraz();
    final inwentarz = context.watch<Inwentarz>();
    final apteki = inwentarz.migawka().keys.toSet();
    final punkty = {for (final p in punktyDemo) p.id: p};

    return Scaffold(
      backgroundColor: AppColors.tlo,
      appBar: AppBar(
        backgroundColor: AppColors.tlo,
        foregroundColor: AppColors.bialy,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 72,
        iconTheme: const IconThemeData(size: 32, color: AppColors.bialy),
        title: Text(
          apteki.isEmpty ? 'Apteka' : 'Apteka: ${apteki.map(nazwaPunktu).join(', ')}',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.bialy),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OptionButton(
              label: 'Inwentarz',
              outlined: true,
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InwentarzApteki())),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ZdarzeniaBuilder(builder: (context, zdarzenia) {
              final zadania = zadaniaFarmaceuty(
                zdarzenia: zdarzenia,
                ja: ja,
                apteki: apteki,
                punkty: punkty,
                teraz: teraz,
              ).where((z) => !_odlozone.contains(z.gotowosc.id)).toList();
              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  if (apteki.isEmpty)
                    const PustaLista('Ten laptop nie prowadzi żadnej apteki. Wpisz stan w „Inwentarz” '
                        '(albo uruchom aplikację z POMOC_APTEKI=P10).'),
                  if (apteki.isNotEmpty && zadania.isEmpty)
                    const PustaLista('Nic do spakowania. Aplikacja sama zgłasza gotowość, '
                        'gdy ktoś potrzebuje leku, który macie.'),
                  for (final z in zadania) _karta(context, z, teraz),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _karta(BuildContext context, ZadanieFarmaceuty z, DateTime teraz) {
    final lek = '${z.tresc.nazwa} × ${z.tresc.ilosc}${z.tresc.pilne ? ', PILNE' : ''}';
    final cel = nazwaPunktu(z.tresc.punktDocelowy ?? '');
    switch (z.stan) {
      case Spakuj():
        final kod = _kody.putIfAbsent(z.gotowosc.id, () => nowyKodPaczki(z.aptekaId));
        return KartaSztafety(
          naglowek: 'Spakuj (${nazwaPunktu(z.aptekaId)})',
          tytul: lek,
          opis: 'Napisz na paczce markerem: $kod\nOpisz też nazwę, dawkę i datę ważności. Paczka jedzie do: $cel.',
          wyroznij: true,
          akcje: [
            OptionButton(label: 'Nadane', selected: true, onPressed: () => _nadane(context, z, kod)),
            OptionButton(label: 'Nie mam', outlined: true, onPressed: () => _nieMam(context, z)),
          ],
        );
      case Wycofaj():
        return KartaSztafety(
          naglowek: 'Nie wysyłaj (${nazwaPunktu(z.aptekaId)})',
          tytul: 'Odłóż na półkę: $lek',
          opis: 'Inna apteka nadała ten lek pierwsza. Jeśli już spakowałeś, rozpakuj i odłóż.',
          wyroznij: true,
          akcje: [
            OptionButton(label: 'Odłożone', onPressed: () => setState(() => _odlozone.add(z.gotowosc.id))),
          ],
        );
      case CzekajDo(:final termin):
        return KartaSztafety(
          naglowek: 'Gotowość zgłoszona (${nazwaPunktu(z.aptekaId)})',
          tytul: lek,
          opis: 'Jeśli bliższa apteka nie nada, ${kiedy(termin, teraz)} dostaniesz „Spakuj”. Lek jest zarezerwowany.',
        );
      case Nadane():
        return const SizedBox.shrink();
    }
  }

  Future<void> _nadane(BuildContext context, ZadanieFarmaceuty z, String kod) async {
    final inwentarz = context.read<Inwentarz>();
    await zapiszZdarzenie(
      context,
      idZgloszenia: z.zlecenie.id,
      tresc: nadaj(z, kod),
      potwierdzenie: 'Nadane: paczka $kod w punkcie ${nazwaPunktu(z.aptekaId)}.',
    );
    // Lek wyszedł z apteki: zdejmujemy go ze stanu.
    final idLeku = z.tresc.idLeku;
    final dawka = z.tresc.dawka;
    if (idLeku != null && dawka != null) inwentarz.zdejmij(z.aptekaId, idLeku, dawka, z.tresc.ilosc);
  }

  Future<void> _nieMam(BuildContext context, ZadanieFarmaceuty z) async {
    // Wycofanie musi mieć tego samego autora co GOTOWOŚĆ (własne ID laptopa),
    // inaczej się nie liczy. Dlatego nie przez zapiszZdarzenie (ono bierze `id`).
    final urzadzenie = context.read<Urzadzenie>();
    final zegar = context.read<Zegar>();
    await zapiszZdarzenieJako(
      context,
      autor: urzadzenie.wlasneId,
      teraz: zegar.teraz(),
      idZgloszenia: z.zlecenie.id,
      tresc: nieMam(z),
      potwierdzenie: 'Wycofane. Przejmie następna apteka.',
    );
  }
}
