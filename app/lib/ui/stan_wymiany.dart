import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/model.dart';
import '../komunikacja/synchronizator.dart';
import 'components/sync_status.dart';
import 'opis_zdarzenia.dart';

/// Stan wymiany przez Bluetooth na dole ekranu startowego.
class StanWymiany extends StatelessWidget {
  const StanWymiany({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Synchronizator>();
    final blad = s.blad;
    final zdarzenia = '${s.liczbaZdarzen} zdarzeń';

    final String tekst;
    if (blad != null) {
      tekst = 'Bluetooth: $blad · $zdarzenia';
    } else if (s.ostatniaWymiana == null) {
      tekst = 'Bluetooth: szukam drugiego laptopa… · $zdarzenia';
    } else {
      final t = s.ostatniaWymiana!;
      final godzina = godzinaZMinut(t.hour * 60 + t.minute);
      tekst = 'Bluetooth: ${s.ostatniPartner ?? 'połączono'}, ostatnia wymiana $godzina · $zdarzenia'
          ' · wysłano ${s.lacznieWyslane}, odebrano ${s.lacznieOdebrane}';
    }

    return SyncStatus(
      text: tekst,
      detail: s.ostatnioOdebrane.isEmpty ? null : 'Ostatnio odebrane: ${opisZdarzenia(s.ostatnioOdebrane.first)}',
      busy: s.trwa,
      ok: blad == null && s.ostatniaWymiana != null,
      onTap: blad == null ? s.synchronizujTeraz : null,
    );
  }
}
