# Mapa (osoba 4)

**Stan:** w aplikacji mapy nie ma. Ten folder nie zawiera kodu, a `flutter_map`
nie jest w zależnościach. Mapa istnieje jako osobny prototyp w przeglądarce
w `map/` w głównym folderze repo. Poniżej opis planowanego widgetu.

Widget `MapaPunktow` we `flutter_map`: punkty otwarte i zamknięte, „Wybierz ten
punkt”, lista najbliższych, ręczne „Jestem tutaj”. Szczegóły, kontrakt i paleta:
`map/README.md` w głównym folderze repo.

Dane wejściowe: `List<PunktPrzekazania>` z `lib/dane/model.dart`
(na start `punktyDemo` z `lib/dane/dane_demo.dart`).
