import 'package:flutter/material.dart';

/// Pole tekstowe w stylu aplikacji: białe, czarny tekst, zaokrąglone rogi, bez obrysu.
class TextInput extends StatelessWidget {
  const TextInput({
    super.key,
    required this.controller,
    this.hint,
    this.autofocus = false,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String? hint;
  final bool autofocus;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: keyboardType,
      cursorColor: Colors.black,
      style: const TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 22, color: Color(0xFF7A7A7A), fontWeight: FontWeight.w400),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}
