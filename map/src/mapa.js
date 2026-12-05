import { KOLORY } from './kolory.js';

// Podkład mapy. Na razie styl z internetu (OpenFreeMap Positron, jasny, bez klucza).
// Osoba A podmienia to na lokalny styl z plikiem warszawa.pmtiles (offline).
const STYL_MAPY = 'https://tiles.openfreemap.org/styles/positron';

// Dane wg kontraktu z map/README.md. Docelowo podaje je warstwa danych / synchronizacji.
const DANE = 'data/przyklad.geojson';

// Czcionka naszych etykiet. Musi istnieć w stylu mapy (offline: spakowana lokalnie).
const CZCIONKA = ['Noto Sans Regular'];

const WARSZAWA = [21.012, 52.229];

const mapa = new maplibregl.Map({
  container: 'mapa',
  style: STYL_MAPY,
  center: WARSZAWA,
  zoom: 11,
});
mapa.addControl(new maplibregl.NavigationControl({ showCompass: false }), 'top-right');

mapa.on('load', async () => {
  const dane = await fetch(DANE).then((r) => r.json());
  mapa.addSource('punkty', { type: 'geojson', data: dane });

  // --- Punkty przekazania: otwarty = pełne zielone koło, zamknięty = puste szare koło ---
  mapa.addLayer({
    id: 'punkty', type: 'circle', source: 'punkty',
    filter: ['==', ['get', 'kind'], 'point'],
    paint: {
      'circle-radius': 9,
      'circle-color': ['case', ['get', 'open'], KOLORY.punktOtwarty, KOLORY.obwodka],
      'circle-stroke-color': ['case', ['get', 'open'], KOLORY.obwodka, KOLORY.punktZamkniety],
      'circle-stroke-width': 3,
    },
  });
  mapa.addLayer({
    id: 'punkty-nazwy', type: 'symbol', source: 'punkty',
    filter: ['==', ['get', 'kind'], 'point'],
    layout: {
      'text-field': ['get', 'name'],
      'text-font': CZCIONKA,
      'text-size': 13,
      'text-offset': [0, 1.4],
      'text-anchor': 'top',
      'text-optional': true,
    },
    paint: {
      'text-color': ['case', ['get', 'open'], KOLORY.tekst, KOLORY.tekstZamkniety],
      'text-halo-color': KOLORY.obwodka,
      'text-halo-width': 2,
    },
  });

  // --- Szczegóły po kliknięciu (prosty popup; osoba B zamienia go na dolny panel) ---
  mapa.on('click', 'punkty', (e) => {
    const p = e.features[0].properties;
    new maplibregl.Popup().setLngLat(e.lngLat).setHTML(opis(p)).addTo(mapa);
  });
  mapa.on('mouseenter', 'punkty', () => (mapa.getCanvas().style.cursor = 'pointer'));
  mapa.on('mouseleave', 'punkty', () => (mapa.getCanvas().style.cursor = ''));
});

function opis(p) {
  const stan = p.open ? `Otwarte do ${p.openUntil}` : 'Zamknięte (brak dyżuru)';
  return `<strong>${p.name}</strong><br>${stan}<br><small>${p.address}</small>`;
}
