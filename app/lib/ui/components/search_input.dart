import 'package:flutter/material.dart';

/// Pole wyszukiwania: celowo mało widoczne. Czarne tło, szara obwódka,
/// jasny tekst.
class SearchInput extends StatelessWidget {
  const SearchInput({super.key, required this.controller, this.hint});

  final TextEditingController controller;
  final String? hint;

  static const _szary = Color(0xFF6E6E6E);

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder obwodka(Color kolor) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: kolor, width: 1.5),
        );

    return TextField(
      controller: controller,
      cursorColor: Colors.white,
      style: const TextStyle(fontSize: 19, color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 19, color: _szary),
        filled: true,
        fillColor: Colors.black,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: obwodka(_szary),
        focusedBorder: obwodka(const Color(0xFFBDBDBD)),
      ),
    );
  }
}
