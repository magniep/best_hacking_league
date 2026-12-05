import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Ramka „Moje zadanie”: czarne tło, szara obwódka, mały podpis na górze,
/// pod nim duży tekst zadania i opcjonalny opis. Gdy [title] jest null,
/// pokazuje spokojny tekst [emptyText].
class TaskFrame extends StatelessWidget {
  const TaskFrame({
    super.key,
    this.label = 'Moje zadanie',
    this.title,
    this.description,
    this.emptyText = 'Brak zadań teraz',
  });

  final String label;
  final String? title;
  final String? description;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final jestZadanie = title != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.tlo,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: jestZadanie ? AppColors.bialy : AppColors.szary, width: jestZadanie ? 2.5 : 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.jasnoszary)),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title ?? emptyText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: jestZadanie ? 30 : 22,
                        fontWeight: jestZadanie ? FontWeight.w800 : FontWeight.w400,
                        color: jestZadanie ? AppColors.bialy : AppColors.szary,
                      ),
                    ),
                    if (jestZadanie && description != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        description!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, color: AppColors.jasnoszary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
