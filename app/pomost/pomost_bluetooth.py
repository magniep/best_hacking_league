#!/usr/bin/env python3
"""
Pomost Bluetooth: wymienia zdarzenia aplikacji z drugim laptopem.

Dart nie ma gniazd Bluetooth, więc aplikacja uruchamia ten skrypt jako proces
potomny i rozmawia z nim liniami JSON przez stdin/stdout. Skrypt używa tylko
biblioteki standardowej Pythona (gniazda RFCOMM są wbudowane na Linuksie).

Dwa tryby:

  python3 pomost_bluetooth.py                  <- uruchamiany przez aplikację
  python3 pomost_bluetooth.py --samodzielnie   <- w terminalu, bez aplikacji

Opcje:
  --sasiedzi A,B     adresy zamiast listy sparowanych urządzeń; adres Bluetooth
                     (AA:BB:CC:DD:EE:FF) albo sieciowy (tcp:host:port)
  --tcp-port N       dodatkowo serwer TCP na porcie N (testy, sieć lokalna)
  --bez-bluetooth    nie otwieraj serwera Bluetooth

Wymiana z sąsiadem (wiadomości JSON z 4-bajtowym prefiksem długości):
  1. klient -> serwer: {skrot, ids}
  2. serwer -> klient: {bezZmian: true} albo {ids, zdarzenia: czego klient nie ma}
  3. klient -> serwer: {zdarzenia: czego serwer nie ma}
  4. serwer -> klient: {ok: true}
Zdarzenia idą malejąco po priorytecie (zamknięcia pierwsze). Skrót to SHA-256
z posortowanych ID połączonych znakiem nowej linii, tak samo jak w aplikacji.
"""

import argparse
import hashlib
import json
import socket
import struct
import subprocess
import sys
import threading
import time
import uuid
from datetime import datetime, timedelta, timezone

KANAL = 4
LIMIT_WIADOMOSCI = 16 * 1024 * 1024
CZAS_NA_POLACZENIE = 8
CZAS_NA_WYMIANE = 20
PRZERWA_PO_ODMOWIE = 120
OKRES_SAMODZIELNY = 10

stan = {}  # id zdarzenia -> zdarzenie (słownik jak Zdarzenie.toJson)
blokada_stanu = threading.Lock()
blokada_wyjscia = threading.Lock()
pomijani_do = {}  # adres sąsiada -> czas, do którego go nie zaczepiamy
samodzielnie = False


# ---------------------------------------------------------------------------
# Rozmowa z aplikacją (albo z człowiekiem w trybie samodzielnym)
# ---------------------------------------------------------------------------

def do_aplikacji(wiadomosc):
    if samodzielnie:
        return
    with blokada_wyjscia:
        sys.stdout.write(json.dumps(wiadomosc, ensure_ascii=False) + "\n")
        sys.stdout.flush()


def dziennik(tekst):
    """Komunikaty pomocnicze idą na stderr, żeby nie mieszać się z JSON-em."""
    print(tekst, file=sys.stderr if not samodzielnie else sys.stdout, flush=True)


def opis_zdarzenia(z):
    tresc = z.get("tresc", {})
    typ = z.get("typ")
    if typ == "zlecenie":
        return f"Potrzebny lek: {tresc.get('nazwa')} × {tresc.get('ilosc', 1)} (punkt {tresc.get('punktDocelowy') or '?'})"
    if typ == "rutyna":
        return f"Rutyna: {tresc.get('nazwa')}"
    if typ == "dyzur":
        return f"Dyżur w punkcie {tresc.get('punktId')}"
    return str(typ)


# ---------------------------------------------------------------------------
# Stan i skrót
# ---------------------------------------------------------------------------

def skrot_zbioru(identyfikatory):
    return hashlib.sha256("\n".join(sorted(identyfikatory)).encode("utf-8")).hexdigest()


def kopia_stanu():
    with blokada_stanu:
        return dict(stan)


# Zamknięcia i PRZEKAZANE idą najpierw (finalny_plan.md, rozdział 7): nikt nie jedzie
# na próżno, a dalsze apteki szybko widzą, że lek już nadano. Typ liczy się także
# wtedy, gdy zdarzenie ma niższy zapisany priorytet (np. ze starszej wersji aplikacji).
TYPY_NAJPIERW = {"dostarczone", "anulowane", "przekazane"}
PRIORYTET_ZAMKNIECIA = 2


def skuteczny_priorytet(z):
    zapisany = z.get("priorytet") or 0
    return max(zapisany, PRIORYTET_ZAMKNIECIA) if z.get("typ") in TYPY_NAJPIERW else zapisany


def wedlug_priorytetu(zdarzenia):
    return sorted(zdarzenia, key=lambda z: -skuteczny_priorytet(z))


def przyjmij(zdarzenia, od_kogo):
    """Dodaje nieznane zdarzenia do stanu i oddaje je aplikacji. Zwraca ich liczbę."""
    with blokada_stanu:
        nowe = [z for z in zdarzenia if isinstance(z, dict) and z.get("id") and z["id"] not in stan]
        for z in nowe:
            stan[z["id"]] = z
    if nowe:
        do_aplikacji({"typ": "odebrane", "od": od_kogo, "zdarzenia": nowe})
        if samodzielnie:
            for z in nowe:
                dziennik(f"  << od {od_kogo}: {opis_zdarzenia(z)}")
    return len(nowe)


# ---------------------------------------------------------------------------
# Gniazda: Bluetooth RFCOMM albo TCP
# ---------------------------------------------------------------------------

def nadaj(gniazdo, wiadomosc):
    dane = json.dumps(wiadomosc, ensure_ascii=False).encode("utf-8")
    gniazdo.sendall(struct.pack(">I", len(dane)) + dane)


def _czytaj_dokladnie(gniazdo, ile):
    bufor = bytearray()
    while len(bufor) < ile:
        kawalek = gniazdo.recv(min(65536, ile - len(bufor)))
        if not kawalek:
            raise ConnectionError("połączenie zamknięte w połowie wiadomości")
        bufor.extend(kawalek)
    return bytes(bufor)


def odbierz(gniazdo):
    (dlugosc,) = struct.unpack(">I", _czytaj_dokladnie(gniazdo, 4))
    if dlugosc > LIMIT_WIADOMOSCI:
        raise ValueError(f"za duża wiadomość: {dlugosc} B")
    return json.loads(_czytaj_dokladnie(gniazdo, dlugosc).decode("utf-8"))


def polacz(adres):
    if adres.startswith("tcp:"):
        _, host, port = adres.split(":")
        gniazdo = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        cel = (host, int(port))
    else:
        gniazdo = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
        cel = (adres, KANAL)
    gniazdo.settimeout(CZAS_NA_POLACZENIE)
    try:
        gniazdo.connect(cel)
    except Exception:
        gniazdo.close()
        raise
    gniazdo.settimeout(CZAS_NA_WYMIANE)
    return gniazdo


# ---------------------------------------------------------------------------
# Protokół wymiany
# ---------------------------------------------------------------------------

def wymiana_jako_klient(adres):
    """Jedna wymiana z sąsiadem. Zwraca (wysłane, odebrane, bez_zmian)."""
    with polacz(adres) as gniazdo:
        moje = kopia_stanu()
        nadaj(gniazdo, {"skrot": skrot_zbioru(moje), "ids": list(moje)})
        odpowiedz = odbierz(gniazdo)
        if odpowiedz.get("bezZmian"):
            return 0, 0, True
        odebrane = przyjmij(odpowiedz.get("zdarzenia", []), adres)
        ich = set(odpowiedz.get("ids", []))
        dla_nich = wedlug_priorytetu([z for i, z in moje.items() if i not in ich])
        nadaj(gniazdo, {"zdarzenia": dla_nich})
        odbierz(gniazdo)  # potwierdzenie, że dane dotarły, zanim zamkniemy
        return len(dla_nich), odebrane, False


def obsluz_klienta(gniazdo, od_kogo):
    try:
        with gniazdo:
            gniazdo.settimeout(CZAS_NA_WYMIANE)
            prosba = odbierz(gniazdo)
            moje = kopia_stanu()
            if prosba.get("skrot") == skrot_zbioru(moje):
                nadaj(gniazdo, {"bezZmian": True})
                return
            ich = set(prosba.get("ids", []))
            dla_nich = wedlug_priorytetu([z for i, z in moje.items() if i not in ich])
            nadaj(gniazdo, {"bezZmian": False, "ids": list(moje), "zdarzenia": dla_nich})
            odebrane = przyjmij(odbierz(gniazdo).get("zdarzenia", []), od_kogo)
            nadaj(gniazdo, {"ok": True})
            if dla_nich or odebrane:
                do_aplikacji({"typ": "wymiana", "z": od_kogo, "wyslane": len(dla_nich), "odebrane": odebrane})
                if samodzielnie:
                    dziennik(f"  wymiana z {od_kogo}: wysłano {len(dla_nich)}, odebrano {odebrane}")
    except Exception as blad:  # jedno zerwane połączenie nie może zatrzymać serwera
        dziennik(f"pomost: przerwana wymiana z {od_kogo}: {blad}")


def serwer(gniazdo, opis):
    gniazdo.listen(4)
    while True:
        try:
            polaczenie, adres = gniazdo.accept()
        except OSError:
            return
        od_kogo = adres[0] if isinstance(adres, tuple) else str(adres)
        threading.Thread(target=obsluz_klienta, args=(polaczenie, od_kogo), daemon=True).start()


def uruchom_serwer_bluetooth():
    gniazdo = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
    gniazdo.bind((socket.BDADDR_ANY, KANAL))
    threading.Thread(target=serwer, args=(gniazdo, "bluetooth"), daemon=True).start()


def uruchom_serwer_tcp(port):
    gniazdo = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    gniazdo.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    gniazdo.bind(("0.0.0.0", port))
    threading.Thread(target=serwer, args=(gniazdo, "tcp"), daemon=True).start()


# ---------------------------------------------------------------------------
# Sąsiedzi
# ---------------------------------------------------------------------------

def sparowane_urzadzenia():
    """Lista (adres, nazwa) urządzeń sparowanych z tym komputerem."""
    for polecenie in (["bluetoothctl", "paired-devices"], ["bluetoothctl", "devices", "Paired"]):
        try:
            wynik = subprocess.run(polecenie, capture_output=True, text=True, timeout=5)
        except (OSError, subprocess.TimeoutExpired):
            continue
        urzadzenia = []
        for linia in wynik.stdout.splitlines():
            czesci = linia.strip().split(" ", 2)
            if len(czesci) >= 2 and czesci[0] == "Device":
                urzadzenia.append((czesci[1], czesci[2] if len(czesci) > 2 else czesci[1]))
        if urzadzenia:
            return [u for u in urzadzenia if _moze_miec_aplikacje(u[0])]
    return []


def _moze_miec_aplikacje(adres):
    """Pomija myszki, klawiatury, słuchawki: wymieniamy się tylko z komputerami
    i telefonami. Gdy system nie zna rodzaju urządzenia, próbujemy."""
    try:
        wynik = subprocess.run(["bluetoothctl", "info", adres], capture_output=True, text=True, timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        return True
    for linia in wynik.stdout.splitlines():
        if linia.strip().startswith("Icon:"):
            return linia.split(":", 1)[1].strip() in ("computer", "phone")
    return True


def wymiana_ze_wszystkimi(sasiedzi, wymus):
    """Próbuje wymiany z każdym sąsiadem naraz. Zwraca podsumowanie."""
    teraz = time.time()
    wyniki = []
    blokada_wynikow = threading.Lock()

    def jedna(adres, nazwa):
        try:
            wyslane, odebrane, bez_zmian = wymiana_jako_klient(adres)
            pomijani_do.pop(adres, None)
            wynik = {"adres": adres, "nazwa": nazwa, "wyslane": wyslane, "odebrane": odebrane, "bezZmian": bez_zmian}
        except Exception as blad:
            # Mysz, klawiatura albo wyłączony laptop: nie zaczepiamy przez chwilę.
            pomijani_do[adres] = time.time() + PRZERWA_PO_ODMOWIE
            wynik = {"adres": adres, "nazwa": nazwa, "blad": f"{type(blad).__name__}: {blad}"}
        with blokada_wynikow:
            wyniki.append(wynik)

    watki = []
    for adres, nazwa in sasiedzi:
        if not wymus and pomijani_do.get(adres, 0) > teraz:
            continue
        watek = threading.Thread(target=jedna, args=(adres, nazwa), daemon=True)
        watek.start()
        watki.append(watek)
    for watek in watki:
        watek.join(CZAS_NA_POLACZENIE + CZAS_NA_WYMIANE + 2)

    udane = [w for w in wyniki if "blad" not in w]
    return {
        "wyslane": sum(w["wyslane"] for w in udane),
        "odebrane": sum(w["odebrane"] for w in udane),
        "bezZmian": all(w["bezZmian"] for w in udane) if udane else True,
        "partnerzy": [w["nazwa"] for w in udane],
        "bledy": [f"{w['nazwa']}: {w['blad']}" for w in wyniki if "blad" in w],
    }


# ---------------------------------------------------------------------------
# Tryb aplikacji: polecenia JSON na stdin
# ---------------------------------------------------------------------------

def petla_aplikacji(sasiedzi):
    for linia in sys.stdin:
        linia = linia.strip()
        if not linia:
            continue
        try:
            polecenie = json.loads(linia)
        except json.JSONDecodeError:
            dziennik(f"pomost: niezrozumiała linia: {linia[:80]}")
            continue

        if polecenie.get("cmd") == "stan":
            nowy = {z["id"]: z for z in polecenie.get("zdarzenia", []) if z.get("id")}
            with blokada_stanu:
                stan.clear()
                stan.update(nowy)
        elif polecenie.get("cmd") == "synchronizuj":
            numer = polecenie.get("id")
            wymus = bool(polecenie.get("wymus"))

            def w_tle(numer=numer, wymus=wymus):
                wynik = wymiana_ze_wszystkimi(sasiedzi, wymus)
                do_aplikacji({"typ": "wynik", "id": numer, **wynik})

            threading.Thread(target=w_tle, daemon=True).start()
    # stdin zamknięty = aplikacja się skończyła, kończymy i my


# ---------------------------------------------------------------------------
# Tryb samodzielny: laptop bez aplikacji
# ---------------------------------------------------------------------------

def _czas(za_godzin=0):
    moment = datetime.now(timezone.utc) + timedelta(hours=za_godzin)
    return moment.strftime("%Y-%m-%dT%H:%M:%S.") + f"{moment.microsecond // 1000:03d}Z"


def nowe_zdarzenie(autor, typ, tresc, wazne_godzin, id_zgloszenia_jak_id=False):
    identyfikator = str(uuid.uuid4())
    return {
        "id": identyfikator,
        "typ": typ,
        "autor": autor,
        "idZgloszenia": identyfikator if id_zgloszenia_jak_id else None,
        "tresc": tresc,
        "utworzono": _czas(),
        "wazneDo": _czas(wazne_godzin),
        "priorytet": 0,
    }


def petla_samodzielna(sasiedzi):
    autor = str(uuid.uuid4())
    dziennik("Tryb samodzielny. Polecenia:")
    dziennik("  potrzebuje <lek> <dawka> | <punkt>   np. potrzebuje lewotyroksyna 75 µg | P04")
    dziennik("  lista                          pokaż wszystkie znane zdarzenia")
    dziennik("  wymiana                        wymień dane teraz")
    dziennik("  koniec")
    dziennik(f"Sąsiedzi: {', '.join(nazwa for _, nazwa in sasiedzi) or 'brak sparowanych urządzeń'}")

    def w_tle():
        while True:
            wynik = wymiana_ze_wszystkimi(sasiedzi, wymus=False)
            if wynik["wyslane"] or wynik["odebrane"]:
                dziennik(f"  wymiana z {', '.join(wynik['partnerzy'])}: wysłano {wynik['wyslane']}, odebrano {wynik['odebrane']}")
            time.sleep(OKRES_SAMODZIELNY)

    threading.Thread(target=w_tle, daemon=True).start()

    for linia in sys.stdin:
        slowa = linia.strip().split(" ", 1)
        polecenie, reszta = slowa[0].lower(), (slowa[1].strip() if len(slowa) > 1 else "")
        if polecenie == "koniec":
            return
        if polecenie == "potrzebuje" and reszta:
            # Bez adresu: paczka jedzie do punktu przekazania (finalny_plan.md).
            nazwa, _, punkt = (czesc.strip() for czesc in reszta.partition("|"))
            id_leku, _, dawka = nazwa.partition(" ")
            tresc = {
                "kategoria": "leki", "nazwa": nazwa, "dom": {"lat": 52.2297, "lon": 21.0122},
                "zPunktu": None, "kodPaczki": None, "pilne": False,
                "punktDocelowy": punkt or None, "idLeku": id_leku, "dawka": dawka.strip() or None,
                "ilosc": 1, "nieMogeWyjsc": False, "wImieniu": False, "skrotHasla": None,
            }
            z = nowe_zdarzenie(autor, "zlecenie", tresc, 48, id_zgloszenia_jak_id=True)
        elif polecenie == "lista":
            for zdarzenie in kopia_stanu().values():
                dziennik(f"  {opis_zdarzenia(zdarzenie)}")
            continue
        elif polecenie == "wymiana":
            wynik = wymiana_ze_wszystkimi(sasiedzi, wymus=True)
            dziennik(f"  partnerzy: {wynik['partnerzy'] or 'nikt'}, wysłano {wynik['wyslane']}, odebrano {wynik['odebrane']}")
            for blad in wynik["bledy"]:
                dziennik(f"  nieudane: {blad}")
            continue
        else:
            dziennik("  nie rozumiem; wpisz: potrzebuje, mam, lista, wymiana albo koniec")
            continue
        with blokada_stanu:
            stan[z["id"]] = z
        dziennik(f"  zapisano: {opis_zdarzenia(z)} (pójdzie przy najbliższej wymianie)")


# ---------------------------------------------------------------------------

def main():
    global samodzielnie
    opcje = argparse.ArgumentParser(description="Pomost Bluetooth aplikacji Pomoc sąsiedzka")
    opcje.add_argument("--samodzielnie", action="store_true")
    opcje.add_argument("--sasiedzi", default="")
    opcje.add_argument("--tcp-port", type=int, default=0)
    opcje.add_argument("--bez-bluetooth", action="store_true")
    argumenty = opcje.parse_args()
    samodzielnie = argumenty.samodzielnie

    bluetooth, blad_bluetooth = False, None
    if not argumenty.bez_bluetooth:
        try:
            uruchom_serwer_bluetooth()
            bluetooth = True
        except Exception as blad:
            blad_bluetooth = f"{type(blad).__name__}: {blad}"
    if argumenty.tcp_port:
        uruchom_serwer_tcp(argumenty.tcp_port)

    if argumenty.sasiedzi:
        sasiedzi = [(adres.strip(), adres.strip()) for adres in argumenty.sasiedzi.split(",") if adres.strip()]
    elif bluetooth:
        sasiedzi = sparowane_urzadzenia()
    else:
        sasiedzi = []

    do_aplikacji({
        "typ": "gotowy",
        "bluetooth": bluetooth,
        "blad": blad_bluetooth,
        "sasiedzi": [{"adres": adres, "nazwa": nazwa} for adres, nazwa in sasiedzi],
    })

    if samodzielnie:
        if blad_bluetooth:
            dziennik(f"Bluetooth niedostępny: {blad_bluetooth}")
        petla_samodzielna(sasiedzi)
    else:
        petla_aplikacji(sasiedzi)


if __name__ == "__main__":
    main()
