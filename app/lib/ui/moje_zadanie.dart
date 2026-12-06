import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/magazyn_zdarzen.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';
import '../logika/kategorie.dart';
import '../logika/moje_zadanie.dart';
import '../logika/planer.dart';
import '../logika/rutyny.dart';
import '../logika/sztafeta.dart';
import 'components/task_frame.dart';
import 'ekran_kuriera.dart';
import 'wspolne_sztafeta.dart';
import 'zdarzenia_builder.dart';

/// Ramka na górze ekranu startowego: najbliższe zadanie tej osoby
/// („Paczka na Twojej trasie”, „Przewieź paczkę…”, „Masz dyżur za 2 h”)
/// albo „Brak zadań teraz”. Dotknięcie otwiera „Moje kursy”.
///
/// Przy okazji (co pół minuty) odnawia rutyny tej osoby starsze niż 2 dni,
/// żeby nie wygasły po tygodniu (finalny_plan.md, rozdział 5).
class MojeZadanie extends StatefulWidget {
  const MojeZadanie({super.key});

  @override
  State<MojeZadanie> createState() => _MojeZadanieState();
}

class _MojeZadanieState extends State<MojeZadanie> {
  Timer? _zegar;

  @override
  void initState() {
    super.initState();
    // „za 2 h” zmienia się z upływem czasu, więc odświeżamy co pół minuty.
    _zegar = Timer.periodic(const Duration(seconds: 30), (_) {
      setState(() {});
      unawaited(_odnowRutyny());
    });
  }

  @override
  void dispose() {
    _zegar?.cancel();
    super.dispose();
  }

  Future<void> _odnowRutyny() async {
    final magazyn = context.read<MagazynZdarzen>();
    final autor = context.read<Urzadzenie>().id;
    final teraz = context.read<Zegar>().teraz();
    final doOdnowienia = rutynyDoOdnowienia(await magazyn.wszystkie(), autor: autor, teraz: teraz);
    for (final (nowa, rezygnacja) in doOdnowienia) {
      await magazyn.dodajWiele([
        Zdarzenie.nowe(autor: autor, tresc: nowa, teraz: teraz),
        Zdarzenie.nowe(autor: autor, tresc: rezygnacja, teraz: teraz),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ja = context.watch<Urzadzenie>().id;
    final teraz = context.watch<Zegar>().teraz();
    final planer = Provider.of<Planer>(context, listen: false);
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EkranKuriera())),
      child: ZdarzeniaBuilder(
        builder: (context, zdarzenia) {
          final zadanie = _zadanie(zdarzenia, ja, teraz, planer);
          return TaskFrame(title: zadanie?.$1, description: zadanie?.$2);
        },
      ),
    );
  }

  /// Kolejność: kurs główny czekający na „Biorę” (wymaga reakcji), potem
  /// `najblizszeZadanie` (dyżur, przewóz, „Nie jedź”), potem zapasowy i zapowiedź.
  static (String, String)? _zadanie(List<Zdarzenie> zdarzenia, String ja, DateTime teraz, Planer planer) {
    final powiadomienia = powiadomieniaKuriera(zdarzenia, autor: ja, teraz: teraz, planer: planer);
    final doPotwierdzenia =
        powiadomienia.where((p) => p.rola == RolaKuriera.glowny && !p.potwierdzone).firstOrNull;
    if (doPotwierdzenia != null) {
      final o = doPotwierdzenia.odcinek;
      return (
        'Paczka ${zCzym(doPotwierdzenia.zlecenie.kategoria)} na Twojej trasie',
        '${kiedy(o.odjazd, teraz)}: ${nazwaPunktu(o.zPunktu)} → ${nazwaPunktu(o.doPunktu)}. Dotknij, aby odpowiedzieć.',
      );
    }
    final zadanie = najblizszeZadanie(zdarzenia, autor: ja, teraz: teraz);
    if (zadanie != null) return zadanie;
    final inne = powiadomienia.where((p) => p.rola != RolaKuriera.glowny).firstOrNull;
    if (inne == null) return null;
    final o = inne.odcinek;
    return (
      inne.rola == RolaKuriera.rezerwowy ? 'Zapasowo: zajrzyj do punktu' : 'Może będzie paczka na Twoją trasę',
      '${nazwaPunktu(o.zPunktu)}, ${kiedy(o.odjazd, teraz)}',
    );
  }
}
