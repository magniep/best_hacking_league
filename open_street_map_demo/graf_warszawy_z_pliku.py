"""
Buduje graf dróg Warszawy dla aut z danych OpenStreetMap i pokazuje demo
najkrótszej trasy z A do B. Nie korzysta z serwera Overpass (bywa przeciążony):

  1. pobiera gotowy plik z mapą Warszawy i okolic (BBBike, ok. 125 MB, zwykły download),
  2. wybiera z niego lokalnie drogi dla aut (te same reguły co "drive_service" w OSMnx),
  3. buduje graf, przycina go do granic miasta i zapisuje obok tego skryptu
     jako warszawa_drive_service.graphml.

Uruchomienie:  python3 graf_warszawy_z_pliku.py
Wymaga:        pip install osmnx osmium

Pierwsze uruchomienie trwa kilka minut. Kolejne wczytują gotowy graf z dysku
i działają offline. Pobrana mapa zostaje w folderze dane_osm/.

------------------------------------------------------------------------------
FORMAT GRAFU
------------------------------------------------------------------------------
Graf to networkx.MultiDiGraph:
  - "Di"    = skierowany: ulica dwukierunkowa to DWIE krawędzie (u->v i v->u),
              jednokierunkowa to jedna.
  - "Multi" = między tą samą parą węzłów może być kilka krawędzi
              (np. dwie równoległe jezdnie), dlatego krawędź ma klucz: (u, v, key).

WĘZŁY = skrzyżowania i końce ulic. Identyfikatorem jest ID węzła z OpenStreetMap.
    G.nodes[id] -> {"y": szerokość geogr., "x": długość geogr., ...}
    Uwaga: x to długość (lon), y to szerokość (lat) - odwrotnie niż zwykle się mówi.

KRAWĘDZIE = odcinki ulic między skrzyżowaniami.
    G[u][v][0] -> {
        "length":  87.3,          # długość w metrach - to jest waga do szukania tras
        "name":    "Marszałkowska",   # może nie istnieć albo być listą nazw
        "highway": "primary",     # typ drogi wg OSM (residential, service...)
        "oneway":  True,
        "maxspeed": "50",         # opcjonalne
        "lanes":   "4",           # opcjonalne
        "osmid":   123456,        # ID drogi w OSM
        "geometry": LineString,   # dokładny kształt, tylko gdy odcinek nie jest prosty
    }

Przydatne operacje:
    G.remove_edge(u, v, key)          # zamknięcie ulicy (np. zalana)
    G[u][v][0]["length"] *= 10        # albo "kara" zamiast zamknięcia
    nx.shortest_path(G, a, b, weight="length")

Plik .graphml to zwykły XML z tym samym grafem; ox.load_graphml() wczytuje go
z powrotem razem z poprawnymi typami atrybutów.
"""

import re
from pathlib import Path

import networkx as nx
import osmium
import osmnx as ox
import requests

URL_MAPY = "https://download.bbbike.org/osm/bbbike/Warsaw/Warsaw.osm.pbf"
MIEJSCE = "Warszawa, Polska"  # do przycięcia grafu do granic miasta

FOLDER = Path(__file__).parent
DANE = FOLDER / "dane_osm"  # pobrana mapa i pliki pośrednie
PLIK_MAPY = DANE / "Warsaw.osm.pbf"
PLIK_DROG = DANE / "drogi.osm"  # same drogi dla aut, plik tymczasowy
PLIK_GRAFU = FOLDER / "warszawa_drive_service.graphml"
ox.settings.cache_folder = FOLDER / "cache"

# Punkty do demo jako (szerokość, długość).
A = (52.2319, 21.0067)  # Pałac Kultury i Nauki
B = (52.2395, 21.0458)  # Stadion Narodowy

# Reguły "drive_service" przepisane z OSMnx: droga odpada, jeśli któryś z jej
# tagów pasuje do wzorca. Zostają ulice dla aut razem z drogami serwisowymi.
WYKLUCZONE = {
    "area": "yes",
    "access": "private",
    "highway": "abandoned|bridleway|bus_guideway|construction|corridor|cycleway|elevator|"
    "escalator|footway|no|path|pedestrian|planned|platform|proposed|raceway|razed|"
    "rest_area|services|steps|track",
    "motor_vehicle": "no",
    "motorcar": "no",
    "service": "emergency_access|parking|parking_aisle|private",
}


def droga_dla_aut(tagi):
    if "highway" not in tagi:
        return False
    return not any(re.search(wzor, tagi.get(klucz, "")) for klucz, wzor in WYKLUCZONE.items())


def pobierz_mape():
    """Pobiera plik mapy, jeśli jeszcze go nie ma."""
    if PLIK_MAPY.exists():
        print(f"mapa już pobrana: {PLIK_MAPY.name}")
        return
    DANE.mkdir(exist_ok=True)
    print(f"pobieram mapę z {URL_MAPY} ...")
    niepelny = PLIK_MAPY.with_suffix(".part")  # żeby przerwane pobieranie nie udawało gotowego pliku
    with requests.get(URL_MAPY, stream=True, timeout=60, headers={"User-Agent": "graf-warszawy-demo"}) as r:
        r.raise_for_status()
        with open(niepelny, "wb") as f:
            for kawalek in r.iter_content(chunk_size=1 << 20):
                f.write(kawalek)
    niepelny.rename(PLIK_MAPY)
    print(f"pobrano: {PLIK_MAPY.stat().st_size / 1e6:.0f} MB")


def zbuduj_graf():
    """Zwraca graf dróg dla aut; buduje go z pliku mapy tylko, jeśli nie ma go na dysku."""
    if PLIK_GRAFU.exists():
        print(f"wczytuję graf z dysku: {PLIK_GRAFU.name}")
        return ox.load_graphml(PLIK_GRAFU)

    pobierz_mape()

    print("wybieram drogi dla aut...")
    # Writer sam dopisuje do pliku węzły (punkty), z których składają się wybrane drogi.
    with osmium.BackReferenceWriter(PLIK_DROG, ref_src=PLIK_MAPY, overwrite=True, remove_tags=False) as plik:
        for obiekt in osmium.FileProcessor(PLIK_MAPY).with_filter(osmium.filter.KeyFilter("highway")):
            if obiekt.is_way() and droga_dla_aut(obiekt.tags):
                plik.add(obiekt)

    print("buduję graf (to chwilę trwa)...")
    G = ox.graph_from_xml(PLIK_DROG)

    # Plik z BBBike to prostokąt obejmujący też okolice - przycinamy do granic miasta.
    # Granicę podaje serwis Nominatim (małe, szybkie zapytanie, inny serwer niż Overpass).
    try:
        granica = ox.geocode_to_gdf(MIEJSCE).geometry.iloc[0]
        G = ox.truncate.truncate_graph_polygon(G, granica)
    except Exception as blad:
        print(f"UWAGA: nie udało się pobrać granic miasta ({type(blad).__name__}) - zostaje cały prostokąt.")

    # Zostawiamy największy silnie spójny kawałek: z każdego węzła da się dojechać
    # do każdego innego (bez ślepych jednokierunkowych dojazdów bez wyjazdu).
    G = ox.truncate.largest_component(G, strongly=True)

    ox.save_graphml(G, PLIK_GRAFU)
    PLIK_DROG.unlink()  # plik tymczasowy już niepotrzebny
    print(f"zapisano: {PLIK_GRAFU.name}")
    return G


def demo_trasy(G):
    """Szuka najkrótszej trasy A -> B i wypisuje jej długość oraz ulice po drodze."""
    start = ox.distance.nearest_nodes(G, X=A[1], Y=A[0])
    cel = ox.distance.nearest_nodes(G, X=B[1], Y=B[0])

    trasa = nx.shortest_path(G, start, cel, weight="length")  # lista ID węzłów
    metry = nx.path_weight(G, trasa, weight="length")

    # Nazwy ulic w kolejności przejazdu, bez powtórzeń pod rząd.
    ulice = []
    for u, v in zip(trasa[:-1], trasa[1:]):
        nazwa = G[u][v][0].get("name")
        if isinstance(nazwa, list):
            nazwa = nazwa[0]
        if nazwa and (not ulice or ulice[-1] != nazwa):
            ulice.append(nazwa)

    print(f"\ngraf: {G.number_of_nodes()} węzłów, {G.number_of_edges()} krawędzi")
    print(f"trasa A -> B: {metry / 1000:.2f} km, {len(trasa)} węzłów")
    print("ulice: " + " -> ".join(ulice))


if __name__ == "__main__":
    graf = zbuduj_graf()
    demo_trasy(graf)
