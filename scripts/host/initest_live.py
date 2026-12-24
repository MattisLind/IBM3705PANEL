"""One disposable YES activation. Stop before replying to the next command."""
from pathlib import Path
import os
import select
import socket
import subprocess as sp
import sys
import time


def bridge():
    limit = int(sys.argv[2]) if sys.argv[1]=='initest-more' else {'initest':8,'initest-next':9,'initest-service':10,'initest-chain':11,'initest-second':12,'initest-section-d':19,'initest-plan':69,'initest-extended':70,'initest-yes':71}[sys.argv[-1]]
    os.chdir('/lab')
    os.environ.update(PATH='/work/install/bin:'+os.environ['PATH'],
                      LD_LIBRARY_PATH='/work/install/lib', HERCULES_RC='/lab/start.rc')
    with socket.socket() as listener, open('console.log','wb') as log, open('wire','w',1) as wire:
        listener.bind(('127.0.0.1',37051))
        listener.listen(2)
        listener.settimeout(45)
        guest = sp.Popen(['hercules','-f','mvs.cnf'],stdin=sp.DEVNULL,stdout=log,stderr=log)
        try:
            bus = listener.accept()[0]
            tag = listener.accept()[0]
            inputs = [bus,tag,0]
            deadline = time.monotonic()+145
            sent = total = 0
            while time.monotonic()<deadline:
                for source in select.select(inputs,[],[],0.1)[0]:
                    if source==0:
                        data = os.read(0,1)
                        if not data:
                            inputs.remove(0)
                            if sent!=limit:
                                raise RuntimeError('early RTL exit')
                            continue
                        bus.sendall(data)
                        direction = 'bus-out'
                        sent += 1
                        if sent==limit:
                            deadline = time.monotonic()+(90 if sys.argv[1] in ('initest-section-d','initest-yes') else 12)
                    else:
                        data = source.recv(4096)
                        if not data:
                            raise RuntimeError('socket closed')
                        direction = 'tag-in' if source==tag else 'bus-in'
                        if source==bus and sent==limit and sys.argv[1] in ('initest-section-d','initest-yes'):
                            deadline = min(deadline,time.monotonic()+3)
                        if source==bus and sent<limit:
                            sys.stdout.buffer.write(data)
                            sys.stdout.buffer.flush()
                    print(time.monotonic_ns(), direction, data.hex(),file=wire)
                    total += len(data)
                    if total>65536:
                        raise RuntimeError('wire limit')
                    if source==0 and sent in (3,6):
                        time.sleep(.1)
            if sent!=limit:
                raise TimeoutError('missing IPL status')
        finally:
            guest.kill()
            guest.wait()


if __name__=='__main__':
    bridge()
