import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/zegar.dart';

void main() {
  test('zegar demo: przesunięcie, powiadomienie i powrót', () {
    final zegar = Zegar(zrodlo: () => DateTime(2026, 12, 6, 12, 0));
    var zmiany = 0;
    zegar.addListener(() => zmiany++);
    expect(zegar.teraz(), DateTime(2026, 12, 6, 12, 0));
    zegar.przesun(const Duration(minutes: 15));
    zegar.przesun(const Duration(minutes: 15));
    expect(zegar.teraz(), DateTime(2026, 12, 6, 12, 30));
    zegar.wyzeruj();
    zegar.wyzeruj();
    expect(zegar.teraz(), DateTime(2026, 12, 6, 12, 0));
    expect(zmiany, 3);
  });
}
