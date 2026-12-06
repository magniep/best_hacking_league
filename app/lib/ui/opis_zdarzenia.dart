import '../dane/dane_demo.dart';
import '../dane/zdarzenie.dart';

String _punkt(String id) => punktyDemo.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? id;

/// Jedno zdanie o zdarzeniu, do pokazania człowiekowi.
String opisZdarzenia(Zdarzenie z) => switch (z.tresc) {
      TrescZlecenie(:final nazwa, :final adres, :final pilne) =>
        'Potrzebny lek: $nazwa${adres == null ? '' : ' ($adres)'}${pilne ? ', pilne' : ''}',
      TrescMamNadmiar(:final nazwa, :final ilosc) => 'Ktoś ma lek: $nazwa × $ilosc',
      TrescRutyna(:final nazwa, :final zPunktu, :final doPunktu) =>
        'Nowa rutyna: $nazwa (${_punkt(zPunktu)} → ${_punkt(doPunktu)})',
      TrescDyzur(:final punktId) => 'Dyżur w punkcie: ${_punkt(punktId)}',
      TrescRezygnacja() => 'Ktoś wycofał swoje zgłoszenie',
      TrescAnulowane() => 'Zgłoszenie anulowane',
      TrescDostarczone() => 'Paczka dostarczona',
      _ => 'Nowe zdarzenie: ${z.typ.name}',
    };
