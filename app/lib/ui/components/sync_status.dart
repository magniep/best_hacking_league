import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Mały, mało widoczny napis ze stanem wymiany danych. Kliknięcie wywołuje
/// [onTap] (wymiana od razu). [detail] to druga linia, np. co ostatnio przyszło.
class SyncStatus extends StatelessWidget {
  const SyncStatus({
    super.key,
    required this.text,
    this.detail,
    this.busy = false,
    this.ok = true,
    this.onTap,
  });

  final String text;
  final String? detail;

  /// Trwa wymiana: zamiast kropki kręci się kółko.
  final bool busy;

  /// false = wymiana nie działa; kropka robi się szara.
  final bool ok;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3, right: 10),
              child: SizedBox(
                width: 12,
                height: 12,
                child: busy
                    ? const CircularProgressIndicator(strokeWidth: 2, color: AppColors.jasnoszary)
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ok ? const Color(0xFF3FA65A) : AppColors.szary,
                        ),
                      ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: const TextStyle(fontSize: 14, color: AppColors.jasnoszary)),
                  if (detail != null)
                    Text(
                      detail!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.bialy),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
