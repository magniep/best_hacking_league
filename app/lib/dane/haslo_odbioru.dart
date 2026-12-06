// Hasło odbioru: zgłaszający dostaje je przy zgłoszeniu i podaje dyżurnemu
// punktu docelowego przy odbiorze paczki. W zdarzeniu ZLECENIE jest tylko skrót.
//
// Uwaga: 4 cyfry to 10 000 możliwości, więc skrót da się odgadnąć w ułamku
// sekundy. Chroni przed przypadkowym podejrzeniem hasła w danych, nie przed
// atakującym (patrz „Uczciwie” w finalny_plan.md).

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Losowe hasło z 4 cyfr, np. „0427”.
String noweHasloOdbioru([Random? losowanie]) {
  final r = losowanie ?? Random.secure();
  return r.nextInt(10000).toString().padLeft(4, '0');
}

String skrotHaslaOdbioru(String haslo) => sha256.convert(utf8.encode(haslo.trim())).toString();

bool hasloPasuje(String haslo, String? skrot) => skrot != null && skrotHaslaOdbioru(haslo) == skrot;
