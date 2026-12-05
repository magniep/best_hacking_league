import 'package:flutter/material.dart';

import 'big_choice_button.dart';

/// Szablon strony formularza: czarne tło, tytuł, przewijana treść
/// i duży przycisk zapisu przyklejony na dole.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    this.saveLabel = 'Zapisz',
  });

  final String title;
  final List<Widget> children;
  final String saveLabel;

  /// null = formularz jeszcze niekompletny, przycisk zapisu wyłączony.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 72,
        iconTheme: const IconThemeData(size: 32, color: Colors.white),
        title: Text(
          title,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                Expanded(
                  child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: children),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: SizedBox(
                    height: 92,
                    width: double.infinity,
                    child: BigChoiceButton(title: saveLabel, onPressed: onSave),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Jedno pytanie w formularzu: biały podpis i pole albo wybór pod spodem.
class FormSection extends StatelessWidget {
  const FormSection({super.key, required this.label, required this.child, this.hint});

  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(hint!, style: const TextStyle(fontSize: 17, color: Color(0xFFBDBDBD))),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
