import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Wariacja na temat ElevatedButton: duży prostokąt z zaokrąglonymi rogami,
/// bez obrysu. Domyślnie biały z czarnym tekstem; z [color] w podanym kolorze
/// z białym tekstem. Tytuł i krótki opis pod spodem.
class BigChoiceButton extends StatelessWidget {
  const BigChoiceButton({
    super.key,
    required this.title,
    required this.onPressed,
    this.subtitle,
    this.heart = false,
    this.color,
  });

  final String title;
  final String? subtitle;

  /// Bordowe serduszko za tytułem (dla przycisków „pomagam”).
  final bool heart;

  /// Kolor tła zamiast białego, np. [AppColors.bordowy]. Tekst jest wtedy biały.
  final Color? color;

  /// null = przycisk wyłączony (szary).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AppColors.bialy,
        foregroundColor: color == null ? Colors.black : AppColors.bialy,
        disabledBackgroundColor: const Color(0xFF3A3A3A),
        disabledForegroundColor: const Color(0xFF9A9A9A),
        elevation: 0,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      // Tekst zawija się na szerokość przycisku, a gdy mimo to jest za wysoki
      // (małe okno), całość proporcjonalnie się zmniejsza zamiast się ucinać.
      child: LayoutBuilder(
        builder: (context, rozmiar) => FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: rozmiar.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.15),
                      ),
                    ),
                    if (heart) ...[
                      const SizedBox(width: 8),
                      const Icon(CupertinoIcons.heart_fill, color: AppColors.bordowy, size: 22),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 1.25),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
