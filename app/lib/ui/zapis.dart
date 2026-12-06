import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/magazyn_zdarzen.dart';
import '../dane/urzadzenie.dart';
import '../dane/zdarzenie.dart';
import '../dane/zegar.dart';

/// Zapisuje nowe zdarzenie w magazynie, wraca do poprzedniego ekranu
/// i pokazuje krótkie potwierdzenie.
Future<void> zapiszIWroc(
  BuildContext context, {
  required Tresc tresc,
  required String potwierdzenie,
  Duration? waznosc,
}) async {
  final magazyn = context.read<MagazynZdarzen>();
  final autor = context.read<Urzadzenie>().id;
  final teraz = context.read<Zegar>().teraz();
  final nawigator = Navigator.of(context);
  final komunikaty = ScaffoldMessenger.of(context);

  await magazyn.dodaj(Zdarzenie.nowe(autor: autor, tresc: tresc, waznosc: waznosc, teraz: teraz));

  nawigator.pop();
  komunikaty.showSnackBar(
    SnackBar(
      backgroundColor: Colors.white,
      duration: const Duration(seconds: 4),
      content: Text(
        potwierdzenie,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.black),
      ),
    ),
  );
}

const nazwyDniKrotkie = ['pon.', 'wt.', 'śr.', 'czw.', 'pt.', 'sob.', 'niedz.'];
