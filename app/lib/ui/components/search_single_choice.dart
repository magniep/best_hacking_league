import 'package:flutter/material.dart';

import 'option_button.dart';
import 'search_input.dart';

class ChoiceOption<T> {
  const ChoiceOption({required this.value, required this.label});
  final T value;
  final String label;
}

/// Wybór jednej opcji z listy, z wyszukiwaniem.
/// Nad listą jest pole do wpisania fragmentu nazwy; lista zawęża się na bieżąco
/// (wielkość liter i polskie znaki nie mają znaczenia).
///
/// Gdy podano [onCustom], a wpisanego tekstu nie ma na liście, pojawia się
/// dodatkowa opcja „Użyj: …”, która zgłasza wpisany tekst.
class SearchSingleChoice<T> extends StatefulWidget {
  const SearchSingleChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.hint = 'Szukaj…',
    this.maxVisible = 6,
    this.onCustom,
    this.customValue,
  });

  final List<ChoiceOption<T>> options;
  final T? selected;
  final ValueChanged<T> onChanged;
  final String hint;

  /// Ile opcji pokazać naraz; reszta jest dostępna przez wyszukiwanie.
  final int maxVisible;

  /// Pozwala wybrać własny tekst spoza listy.
  final ValueChanged<String>? onCustom;

  /// Aktualnie wybrany własny tekst (gdy wybór nie pochodzi z listy).
  final String? customValue;

  @override
  State<SearchSingleChoice<T>> createState() => _SearchSingleChoiceState<T>();
}

class _SearchSingleChoiceState<T> extends State<SearchSingleChoice<T>> {
  final _szukaj = TextEditingController();

  @override
  void initState() {
    super.initState();
    _szukaj.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _szukaj.dispose();
    super.dispose();
  }

  static const _zamiany = {'ą': 'a', 'ć': 'c', 'ę': 'e', 'ł': 'l', 'ń': 'n', 'ó': 'o', 'ś': 's', 'ź': 'z', 'ż': 'z'};

  static String _uprosc(String tekst) =>
      tekst.toLowerCase().split('').map((znak) => _zamiany[znak] ?? znak).join().trim();

  @override
  Widget build(BuildContext context) {
    final zapytanie = _uprosc(_szukaj.text);
    final pasujace = [
      for (final opcja in widget.options)
        if (zapytanie.isEmpty || _uprosc(opcja.label).contains(zapytanie)) opcja,
    ];
    // Wybrana opcja zawsze na górze, żeby było ją widać także po przycięciu listy.
    pasujace.sort((a, b) {
      final wybranaA = a.value == widget.selected ? 0 : 1;
      final wybranaB = b.value == widget.selected ? 0 : 1;
      return wybranaA - wybranaB;
    });
    final widoczne = pasujace.take(widget.maxVisible).toList();
    final ukryte = pasujace.length - widoczne.length;

    final wpisany = _szukaj.text.trim();
    final jestNaLiscie = widget.options.any((o) => _uprosc(o.label) == zapytanie);
    final pokazWlasny = widget.onCustom != null && wpisany.isNotEmpty && !jestNaLiscie;
    final wlasny = widget.customValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchInput(controller: _szukaj, hint: widget.hint),
        const SizedBox(height: 12),
        if (wlasny != null && !pokazWlasny) ...[
          OptionButton(label: wlasny, selected: true, onPressed: () {}),
          const SizedBox(height: 10),
        ],
        if (pokazWlasny) ...[
          OptionButton(
            icon: Icons.edit,
            label: 'Użyj: „$wpisany”',
            selected: wlasny == wpisany,
            onPressed: () => widget.onCustom!(wpisany),
          ),
          const SizedBox(height: 10),
        ],
        for (final opcja in widoczne) ...[
          OptionButton(
            label: opcja.label,
            selected: wlasny == null && opcja.value == widget.selected,
            onPressed: () => widget.onChanged(opcja.value),
          ),
          const SizedBox(height: 10),
        ],
        if (widoczne.isEmpty && !pokazWlasny)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Brak wyników.', style: TextStyle(fontSize: 18, color: Color(0xFFBDBDBD))),
          ),
        if (ukryte > 0)
          Text(
            'Jeszcze $ukryte. Wpisz fragment nazwy, żeby zawęzić.',
            style: const TextStyle(fontSize: 17, color: Color(0xFFBDBDBD)),
          ),
      ],
    );
  }
}
