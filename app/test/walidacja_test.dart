import 'package:flutter_test/flutter_test.dart';
import 'package:pomoc_sasiedzka/dane/dane_demo.dart';
import 'package:pomoc_sasiedzka/dane/model.dart';
import 'package:pomoc_sasiedzka/dane/zdarzenie.dart';
import 'package:pomoc_sasiedzka/logika/walidacja.dart';

final _dzien = DateTime(2026, 12, 6);
DateTime _o(String hhmm) => _dzien.add(Duration(minutes: minutyZGodziny(hhmm)));

Zdarzenie _z(String autor, String hhmm, Tresc t) => Zdarzenie(
      id: '$autor-$hhmm-${t.typ.name}',
      autor: autor,
      idZgloszenia: 'zg-1',
      utworzono: _o(hhmm),
      wazneDo: _o(hhmm).add(const Duration(days: 1)),
      tresc: t,
    );

void main() {
  final demo = zdarzeniaDemo(_dzien);

  bool wazne(Zdarzenie z) => zdarzeniaWazne([...demo, z]).contains(z);

  test('gotowość tylko z apteki', () {
    expect(wazne(_z('apteka', '09:00', const TrescOferta(ilosc: 1, punktId: 'P10'))), isTrue);
    expect(wazne(_z('ktos', '09:00', const TrescOferta(ilosc: 1, punktId: 'P02'))), isFalse);
  });

  test('przyjęcie paczki tylko od dyżurnego tego punktu, w czasie dyżuru', () {
    const t = TrescPrzekazane(punktId: 'P02', kodPaczki: 'P10-K7B');
    expect(wazne(_z('demo-dyzurny-P02', '09:40', t)), isTrue);
    expect(wazne(_z('demo-dyzurny-P03', '09:40', t)), isFalse, reason: 'dyżurny innego punktu');
    expect(wazne(_z('demo-anna', '09:40', t)), isFalse, reason: 'kurier nie zapisuje ruchu paczki');
    expect(wazne(_z('demo-dyzurny-P02', '06:50', t)), isTrue, reason: 'tolerancja 15 min przed dyżurem');
    expect(wazne(_z('demo-dyzurny-P02', '06:30', t)), isFalse);
  });

  test('inne zdarzenia przechodzą bez zmian', () {
    expect(zdarzeniaWazne(demo), hasLength(demo.length));
  });
}
