import 'package:flutter/material.dart';

/// Mała kolorowa etykieta kategorii na karcie paczki, np. „LEKI”.
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: Colors.white),
      ),
    );
  }
}
