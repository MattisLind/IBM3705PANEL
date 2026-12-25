"""Small TN3270 test client for the isolated loopback 3274."""
import socket
import time


def connect(port=32741):
    deadline = time.monotonic()+8
    while True:
        try:
            sock = socket.create_connection(('127.0.0.1',port),5)
            break
        except ConnectionRefusedError:
            if time.monotonic()>=deadline:
                raise
            time.sleep(0.1)
    for query, reply in [
            ('fffd18',bytes.fromhex('fffb18')),
            ('fffa1801fff0',bytes.fromhex('fffa1800')+b'IBM-3278-2'+bytes.fromhex('fff0')),
            ('fffd19fffb19',bytes.fromhex('fffb19fffd19')),
            ('fffd00fffb00',bytes.fromhex('fffb00fffd00'))]:
        request = bytes.fromhex(query)
        if sock.recv(len(request),socket.MSG_WAITALL)!=request:
            raise ValueError('unexpected TN3270 negotiation')
        sock.sendall(reply)
    return sock


if __name__=='__main__':
    with connect() as sock, open('terminal.bin','xb') as log:
        sock.settimeout(150)
        while data:=sock.recv(4096):
            log.write(data)
            log.flush()
