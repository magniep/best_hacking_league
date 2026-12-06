import '../dane/zdarzenie.dart';
import '../logika/kategorie.dart';

/// Żywność do wyboru w zgłoszeniu i w magazynie punktu. Krótka zamknięta lista,
/// bez dawki: wpisuje się tylko liczbę sztuk.
const listaZywnosci = <String>[
  'woda 1,5 l',
  'chleb',
  'konserwa mięsna',
  'konserwa rybna',
  'makaron',
  'kasza',
  'ryż',
  'mleko UHT',
  'mleko modyfikowane dla niemowląt',
  'słoiczek dla niemowląt',
];

/// Artykuły higieniczne do wyboru w zgłoszeniu i w magazynie punktu.
const listaHigieny = <String>[
  'papier toaletowy',
  'mydło',
  'pasta do zębów',
  'pieluchy dla dzieci',
  'pieluchomajtki dla dorosłych',
  'podpaski',
  'chusteczki nawilżane',
  'płyn do dezynfekcji rąk',
];

/// Pozycje do wyboru w kategorii innej niż leki (leki mają `listaLekow` i dawkę).
List<String> artykulyKategorii(Kategoria k) => sekcjaKategorii(k) == Kategoria.jedzenie ? listaZywnosci : listaHigieny;
