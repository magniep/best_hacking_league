import { KOLORY } from './kolory.js';

// Podkład mapy. Na razie styl z internetu (OpenFreeMap Positron, jasny, bez klucza).
// Osoba A podmienia to na lokalny styl z plikiem warszawa.pmtiles (offline).
const STYL_MAPY = 'https://tiles.openfreemap.org/styles/positron';

// Dane wg kontraktu z map/README.md. Docelowo podaje je warstwa danych / synchronizacji.
const DANE = 'data/przyklad.geojson';

// Czcionki naszych etykiet. Muszą istnieć w stylu mapy (offline: spakowane lokalnie).
const CZCIONKA = ['Noto Sans Regular'];
const CZCIONKA_POGRUBIONA = ['Noto Sans Bold'];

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
  mapa.addSource('dane', { type: 'geojson', data: dane });

  // Kolejność ma znaczenie: trasy na dole, potem punkty, paczki na wierzchu.

  // --- Odcinki tras ---
  mapa.addLayer({
    id: 'trasa-przejechana', type: 'line', source: 'dane',
    filter: ['all', ['==', ['get', 'kind'], 'leg'], ['==', ['get', 'state'], 'done']],
    paint: { 'line-color': KOLORY.trasaPrzejechana, 'line-width': 3 },
  });
  mapa.addLayer({
    id: 'trasa-planowana', type: 'line', source: 'dane',
    filter: ['all', ['==', ['get', 'kind'], 'leg'], ['==', ['get', 'state'], 'planned']],
    paint: { 'line-color': KOLORY.trasa, 'line-width': 3, 'line-opacity': 0.6, 'line-dasharray': [2, 2] },
  });
  mapa.addLayer({
    id: 'trasa-najblizsza', type: 'line', source: 'dane',
    filter: ['all', ['==', ['get', 'kind'], 'leg'], ['==', ['get', 'state'], 'next']],
    layout: { 'line-cap': 'round' },
    paint: { 'line-color': KOLORY.trasa, 'line-width': 6 },
  });

  // --- Punkty przekazania: otwarty = pełne koło, zamknięty = puste koło ---
  mapa.addLayer({
    id: 'punkty', type: 'circle', source: 'dane',
    filter: ['==', ['get', 'kind'], 'point'],
    paint: {
      'circle-radius': 9,
      'circle-color': ['case', ['get', 'open'], KOLORY.punktOtwarty, KOLORY.obwodka],
      'circle-stroke-color': ['case', ['get', 'open'], KOLORY.obwodka, KOLORY.punktZamkniety],
      'circle-stroke-width': 3,
    },
  });
  mapa.addLayer({
    id: 'punkty-nazwy', type: 'symbol', source: 'dane',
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

  // --- Paczki: kwadrat z kodem obok. Pilne są większe, czerwone i z dopiskiem PILNE. ---
  mapa.addImage('paczka', kwadrat(KOLORY.paczka));
  mapa.addImage('paczka-pilna', kwadrat(KOLORY.paczkaPilna));
  mapa.addLayer({
    id: 'paczki', type: 'symbol', source: 'dane',
    filter: ['==', ['get', 'kind'], 'parcel'],
    layout: {
      'icon-image': ['case', ['get', 'urgent'], 'paczka-pilna', 'paczka'],
      'icon-size': ['case', ['get', 'urgent'], 1.0, 0.8],
      'icon-allow-overlap': true,
      'text-field': ['case', ['get', 'urgent'], ['concat', ['get', 'code'], ' PILNE'], ['get', 'code']],
      'text-font': CZCIONKA_POGRUBIONA,
      'text-size': 14,
      'text-anchor': 'left',
      'text-offset': [1.3, 0],
      'text-allow-overlap': true,
    },
    paint: {
      'text-color': ['case', ['get', 'urgent'], KOLORY.paczkaPilna, KOLORY.paczka],
      'text-halo-color': KOLORY.obwodka,
      'text-halo-width': 2,
    },
  });

  // --- Szczegóły po kliknięciu (prosty popup; osoba B zamienia go na dolny panel) ---
  // Jedno kliknięcie = jedno okienko. Paczka leży często na punkcie, więc ma pierwszeństwo.
  const KLIKALNE = ['paczki', 'punkty'];
  mapa.on('click', (e) => {
    const trafione = mapa.queryRenderedFeatures(e.point, { layers: KLIKALNE });
    const wybrany = trafione.find((f) => f.layer.id === 'paczki') ?? trafione[0];
    if (!wybrany) return;
    new maplibregl.Popup().setLngLat(e.lngLat).setHTML(opis(wybrany.properties)).addTo(mapa);
  });
  for (const warstwa of KLIKALNE) {
    mapa.on('mouseenter', warstwa, () => (mapa.getCanvas().style.cursor = 'pointer'));
    mapa.on('mouseleave', warstwa, () => (mapa.getCanvas().style.cursor = ''));
  }
});

// Kwadrat paczki rysowany w kodzie: nie zależy od czcionek ani ikon stylu, więc działa też offline.
function kwadrat(kolor, rozmiar = 28, obwodka = 4) {
  const c = document.createElement('canvas');
  c.width = c.height = rozmiar;
  const ctx = c.getContext('2d');
  ctx.fillStyle = KOLORY.obwodka;
  ctx.fillRect(0, 0, rozmiar, rozmiar);
  ctx.fillStyle = kolor;
  ctx.fillRect(obwodka, obwodka, rozmiar - 2 * obwodka, rozmiar - 2 * obwodka);
  return ctx.getImageData(0, 0, rozmiar, rozmiar);
}

function opis(p) {
  if (p.kind === 'point') {
    const stan = p.open ? `Otwarte do ${p.openUntil}` : 'Zamknięte (brak dyżuru)';
    return `<strong>${p.name}</strong><br>${stan}<br><small>${p.address}</small>`;
  }
  const statusy = { czeka: 'Czeka w punkcie', w_drodze: 'W drodze', dostarczona: 'Dostarczona' };
  return `<strong>${p.code}${p.urgent ? ' · PILNE' : ''}</strong><br>${p.what}<br>${statusy[p.status] ?? p.status}`;
}
