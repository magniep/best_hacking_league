import 'package:flutter/material.dart';

/// Wariacja na temat ElevatedButton do wyboru jednej z opcji:
/// niewybrana jest ciemnoszara z białym tekstem, wybrana biała z czarnym.
/// Zaokrąglone rogi, bez obrysu.
class OptionButton extends StatelessWidget {
  const OptionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final bool selected;
  final IconData? icon;

  /// Przezroczysty z szarą obwódką: do użycia na ciemnoszarym tle karty.
  final bool outlined;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? Colors.white : (outlined ? Colors.transparent : const Color(0xFF2B2B2B)),
        foregroundColor: selected ? Colors.black : Colors.white,
        elevation: 0,
        side: outlined && !selected ? const BorderSide(color: Color(0xFF6E6E6E), width: 1.5) : BorderSide.none,
        minimumSize: const Size(64, 60),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 26), const SizedBox(width: 10)],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
