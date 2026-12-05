import 'package:flutter/material.dart';

import 'option_button.dart';

/// Przycisk z godziną; po kliknięciu otwiera wybór godziny (24 h).
class TimeButton extends StatelessWidget {
  const TimeButton({super.key, required this.label, required this.time, required this.onChanged});

  final String label;
  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onChanged;

  static String format(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return OptionButton(
      icon: Icons.schedule,
      label: '$label: ${format(time)}',
      onPressed: () async {
        final wybrana = await showTimePicker(
          context: context,
          initialTime: time,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
        );
        if (wybrana != null) onChanged(wybrana);
      },
    );
  }
}
