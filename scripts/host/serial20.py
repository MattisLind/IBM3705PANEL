"""Loopback transport adapter for the pinned R5 i3274. Run in network-none."""
from pathlib import Path
import shutil
import socket
import subprocess as sp
import sys
import tempfile


class Peer:
    def __init__(self):
        self.log = open('station-wire', 'x', buffering=1)
        with socket.socket() as listener:
            listener.bind(('127.0.0.1',37520))
            listener.listen(1)
            listener.settimeout(8)
            self.proc = sp.Popen(['./i3274','-cchn','127.0.0.1','-line','20'],
                                 stdin=sp.DEVNULL,stdout=open('3274.log','xb'),stderr=sp.STDOUT)
            self.sock,_ = listener.accept()
            self.sock.settimeout(5)

        self.screen = None
        self.key = False
        self.tso = Path('tso20.turns').exists()
        if self.tso:
            from tso20 import CLEAR, SYSREQ, QUERY_REPLY
            self.keys = [(0x51,12,CLEAR),(0x71,50,SYSREQ),(0xd1,175,QUERY_REPLY)]
            self.turns = set()
            with open('tso20.turns','rb') as f:
                while size := f.read(1):
                    self.turns.add(f.read(size[0]))
                    f.read(f.read(1)[0])
        if Path('screen.req').exists():
            from terminal20 import connect
            self.screen = Path('screen.req').read_bytes()
            self.terminal = connect()
            self.record(39)

    def record(self, size):
        data = self.terminal.recv(size,socket.MSG_WAITALL)
        with open('terminal.bin','ab') as log:
            log.write(data)
        if len(data)!=size or not data.endswith(b'\xff\xef'):
            raise ValueError('bad TN3270 record')
        return data

    def enter(self):
        import time
        if self.tso:
            self.key = True
            return
        self.terminal.sendall(bytes.fromhex('7d4040ffef'))
        time.sleep(0.25)
        self.key = True

    def exchange(self,frame,expected=None):
        frame = bytes(frame)
        # The pinned 3274 searches for the literal end marker. Reject any
        # request outside the verified set before submitting the record.
        act=bytes.fromhex('7ec1002f00000000016b8000110101050000000001470f7e7ec111470f7e')
        lus=(bytes.fromhex('7ec1222f00020000016b80000d0101470f7e7ec131470f7e'),
             bytes.fromhex('7ec1442f00030000016b80000d0101470f7e7ec151470f7e'))
        tso_turn = self.tso and frame in self.turns
        if not tso_turn and frame!=self.screen and frame!=act and frame not in lus and frame not in (
                bytes.fromhex('7ec1'+ctl+'470f7e') for ctl in ('93','11','31','51','71','91')):
            raise ValueError('unexpected SDLC request')
        if self.tso and self.key and self.keys and (frame[2],expected)==self.keys[0][:2]:
            import time
            self.terminal.sendall(self.keys.pop(0)[2])
            time.sleep(0.25)
        self.sock.sendall(frame)
        n=18 if self.key else 15 if frame==self.screen else 35 if frame==act else 39 if frame in lus else 6
        if self.tso:
            n = expected+4
        response = self.sock.recv(n,socket.MSG_WAITALL)
        print(frame.hex(),response.hex(),file=self.log)
        if len(response)!=n or response[:2]!=frame[:2] or response[-3:]!=frame[-3:]:
            raise ValueError('bad 3274 envelope')
        if not self.tso:
            self.key = False
        if self.tso and len(frame)>6:
            from tso20 import QUERY
            if frame[2]==0x42:
                self.record(32)
            elif frame[2]==0x86 and frame[4:7]==bytes.fromhex('000201'):
                self.record(13)
            elif frame[2]==0xa8 and self.record(8)!=QUERY:
                raise ValueError('unexpected WSF')
            elif frame[2]==0xea:
                self.record(44)
        if frame==self.screen:
            self.record(32)
        return bytes([n-4])+response[1:-3]

    def close(self):
        if self.screen:
            self.terminal.close()
        self.sock.close()
        self.proc.kill()
        self.proc.wait()
        self.log.close()


def run():
    lab=Path(tempfile.mkdtemp(dir='build/host',prefix='serial-')).resolve()
    print('Disposable peer',lab,flush=True)
    shutil.copyfile(__file__,lab/'peer.py')
    shutil.copy2('build/host/i3274',lab/'i3274')
    cmd=['docker','run','--rm','-i','--network','none','-v',f'{lab}:/lab','-w','/lab',
         'ibm3705-host:24.04','timeout','65','python3','peer.py','serve']
    with sp.Popen(cmd,stdin=sp.PIPE,stdout=sp.PIPE) as docker:
        try:
            sp.run(['build/ipl/Vipl','serial20'],stdin=docker.stdout,stdout=docker.stdin,
                   timeout=60,check=True)
        finally:
            docker.stdin.close()
        if docker.wait(timeout=10):
            raise RuntimeError('peer failed')


if __name__=='__main__':
    if sys.argv[1:]==['serve']:
        peer=Peer()
        try:
            while header:=sys.stdin.buffer.read(1):
                if header!=b'\x02':
                    raise ValueError('bad envelope')
                sys.stdout.buffer.write(peer.exchange(sys.stdin.buffer.read(sys.stdin.buffer.read(1)[0])))
                sys.stdout.buffer.flush()
        finally:
            peer.close()
    else:
        run()
