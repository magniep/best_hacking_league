// Zapis dawki leku. Czysta funkcja bez Fluttera: ten sam zapis w zgłoszeniu
// i w inwentarzu apteki, bo automat apteki porównuje dawki jako tekst.

/// Jednostki dawki do wyboru.
const jednostkiDawki = ['mg', 'µg', 'j.m.', 'ml'];

/// Dawka jako tekst, np. „75 µg”. Liczba w jednym zapisie: „75”, „75,0”
/// i „75.00” dają „75 µg”, „0,50” daje „0.5 mg”. Null, gdy to nie liczba
/// albo dawka nie jest dodatnia.
String? dawkaTekst(String liczba, String jednostka) {
  final d = double.tryParse(liczba.trim().replaceAll(',', '.'));
  if (d == null || !d.isFinite || d <= 0) return null;
  final l = d == d.truncateToDouble() ? d.toInt().toString() : d.toString();
  return '$l $jednostka';
}
