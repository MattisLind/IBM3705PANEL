"""Run from a disposable Pi lab containing mvs.cnf, start.rc and DASD."""
import os
from pathlib import Path
import select
import socket
import subprocess
import time


def exact(sock, size):
    data = sock.recv(size, socket.MSG_WAITALL)
    if len(data) != size:
        raise EOFError("short Hercules frame")
    return data


def bridge(listener, helper):
    bus, _ = listener.accept()
    tag, _ = listener.accept()
    with bus, tag:
        if exact(bus, 2) != b'\x06\x60':
            raise ValueError("expected 0660")
        bus.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        bus.settimeout(15)
        pending = False
        data = bytearray()
        while True:
            ready = select.select([helper.stdout] if pending else [helper.stdout, bus], [], [], 180)[0]
            if not ready:
                raise TimeoutError("no channel progress")
            if helper.stdout in ready:
                pair = os.read(helper.stdout.fileno(), 2)
                if len(pair) != 2:
                    raise EOFError("SMI helper exited")
                kind, value = pair
                if kind == ord('T'):
                    tag.sendall(pair[1:])
                    print('attention', pair.hex())
                elif kind == ord('D'):
                    data.append(value)
                elif kind == ord('S'):
                    if data:
                        bus.sendall(data)
                        print('read', len(data), data[:32].hex())
                        data.clear()
                        time.sleep(.105)
                    bus.sendall(pair[1:])
                    print('status', pair[1:].hex())
                    pending = False
                else:
                    raise ValueError(pair)
            elif bus in ready:
                if not bus.recv(1, socket.MSG_PEEK):
                    print('Hercules closed the idle bus')
                    return
                h = exact(bus, 8)
                count = int.from_bytes(h[6:], 'big')
                print('ccw', h.hex(), count)
                payload = exact(bus, count) if h[0] in (1, 5, 9) else b''
                helper.stdin.write(h + payload)
                helper.stdin.flush()
                pending = True


def main():
    prefix = Path.home() / 'hercules-project'
    env = dict(os.environ, LD_LIBRARY_PATH=str(prefix/'lib'), CNSLPORT="127.0.0.1:3270", RDRPORT="127.0.0.1:3505",
               HERCULES_RC=str(Path('start.rc').resolve()))
    with socket.socket() as listener, open('console.log','wb') as log:
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        listener.bind(('127.0.0.1',37051))
        listener.listen(2)
        listener.settimeout(40)
        with subprocess.Popen(['sudo','-n','/usr/local/sbin/informer-channel'],
                              stdin=subprocess.PIPE, stdout=subprocess.PIPE) as helper:
            with subprocess.Popen([prefix/'bin/hercules','-p',prefix/'lib/hercules','-f','mvs.cnf'], env=env,
                                  stdin=subprocess.PIPE,stdout=log,stderr=log) as guest:
                try:
                    bridge(listener, helper)
                finally:
                    if guest.poll() is None:
                        guest.stdin.write(b'quit\n')
                        guest.stdin.flush()
                        try:
                            guest.wait(10)
                        except subprocess.TimeoutExpired:
                            guest.terminate()


if __name__ == '__main__':
    main()
