import socket
import sys

KANAL = 4


def serwer():
    s = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
    s.bind((socket.BDADDR_ANY, KANAL))
    s.listen(1)
    print(f"czekam na połączenie Bluetooth (kanał {KANAL})...")
    while True:
        polaczenie, (adres, _) = s.accept()
        print(f"połączył się {adres}")
        with polaczenie:
            dane = polaczenie.recv(1024).decode()
            print(f"odebrano: {dane}")
            polaczenie.send(f"serwer dostał: {dane}".encode())


def klient(adres, tekst):
    s = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
    print(f"łączę się z {adres}...")
    s.connect((adres, KANAL))
    s.send(tekst.encode())
    print(f"odpowiedź: {s.recv(1024).decode()}")
    s.close()


if len(sys.argv) >= 2 and sys.argv[1] == "serwer":
    serwer()
elif len(sys.argv) >= 3 and sys.argv[1] == "klient":
    klient(sys.argv[2], " ".join(sys.argv[3:]) or "cześć przez Bluetooth")
else:
    print("użycie:\n  python3 proba.py serwer\n  python3 proba.py klient <ADRES_SERWERA> [tekst]")
