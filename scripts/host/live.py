"""Run through the selected channel prefix. Container stdout/stdin carry the bus to native Verilator."""
import os
from pathlib import Path
import re
import select
import shutil
import socket
import subprocess as sp
import sys
import tempfile
import time


def bridge():
    sent = 0

    def exact(n):
        buf = bytearray()
        while len(buf)<n:
            part = os.read(0,n-len(buf))
            if not part:
                raise EOFError('short adapter frame')
            buf.extend(part)
        return buf
    os.chdir('/lab')
    listener = socket.socket()
    listener.bind(('127.0.0.1',37051))
    listener.listen(2)
    listener.settimeout(45)
    os.environ.update(PATH='/work/install/bin:'+os.environ['PATH'],
                      LD_LIBRARY_PATH='/work/install/lib', HERCULES_RC='/lab/start.rc')
    with open('console.log','wb') as log, open('wire','w',1) as wire:
        guest = sp.Popen(['hercules','-f','mvs.cnf'],stdin=sp.DEVNULL,stdout=log,stderr=log)
        try:
            bus,_ = listener.accept()
            tag,_ = listener.accept()
            deadline = time.monotonic()+150
            while time.monotonic()<deadline:
                for source in select.select([bus,tag,0],[],[],2)[0]:
                    if source == tag:
                        print(time.monotonic_ns(),'tag-in',tag.recv(4096).hex(),file=wire)
                        raise RuntimeError('unexpected tag activity')
                    if source == bus:
                        data = bus.recv(4096)
                        if not data:
                            raise RuntimeError('bus closed')
                        print(time.monotonic_ns(),'bus-in',data.hex(),file=wire)
                        sys.stdout.buffer.write(data)
                        sys.stdout.buffer.flush()
                    else:
                        # R5 comm3705 reads up to 256 sense bytes, then reads status.
                        # Keep the two writes apart even if Docker coalesces them.
                        data = os.read(0,1)
                        if not data:
                            time.sleep(1)
                            return
                        if sent>=328 and sys.argv[2:]==['activate']:
                            on_tag = data[0]
                            payload = exact(exact(1)[0])
                            data = exact(1)
                            if on_tag:
                                tag.sendall(data)
                                print(time.monotonic_ns(),'tag-out',data.hex(),file=wire)
                                continue
                            if payload:
                                bus.sendall(payload)
                                print(time.monotonic_ns(),'bus-out',payload.hex(),file=wire)
                                time.sleep(0.1)
                        sent += 1
                        bus.sendall(data)
                        print(time.monotonic_ns(),'bus-out',data.hex(),file=wire)
                        if data == b'\x02':
                            time.sleep(0.1)
                        print('sent', data.hex(),file=sys.stderr)
            raise TimeoutError('channel exchange timed out')
        finally:
            guest.kill()
            guest.wait()


def run(mode):
    host = Path('build/host').resolve()
    yes = mode in ('initest','initest-next','initest-service','initest-chain','initest-second','initest-more','initest-section-d','initest-plan','initest-extended','initest-yes')
    src = Path('build/initest/yes') if yes else host/'ncp'
    if mode in ('load','assign','activate') or yes:
        running=sp.check_output(['docker','ps','--format','{{.Image}} {{.Names}}'],text=True)
        if any('ibm3705-host' in line for line in running.splitlines()):
            sys.exit('Stop the reference Hercules guest before live activation')
        for item in (src/'dasd',src/'mvs.cnf',host/'install/bin/hercules'):
            if not item.exists():
                sys.exit(f'Missing live prerequisite {item}')
    lab = Path(tempfile.mkdtemp(dir=host,prefix='rtl-'))
    print('Disposable run',lab,flush=True)
    shutil.copytree(src/'dasd',lab/'dasd')
    shutil.copyfile(src/'mvs.cnf',lab/'mvs.cnf')
    for folder in ('jcl','prt','pch','log'):
        (lab/folder).mkdir()
    (lab/'jcl/dummy').touch()
    trace = 't+0660\n' if yes else ''
    delay = 45 if yes else 38
    (lab/'start.rc').write_text(f'{trace}pause 3\nipl 148\npause 6\n/\npause 7\n/d t\npause {delay}\n/v net,act,id=N16A\n')
    script = Path(__file__).resolve()
    program = ['build/ipl/Vipl',mode,'live']
    if yes:
        script = script.with_name('initest_live.py')
        program = ['build/initest-replay/Vipl',mode.replace('initest','live')]
    if mode in ('initest-section-d','initest-plan','initest-extended','initest-yes'):
        program[0]='build/initest-256/Vipl'
    args = [mode if yes else 'bridge']
    if mode=='activate':
        args.append(mode)
    if mode=='initest-more':
        args.append(Path('build/initest-replay/limit').read_text())
    with sp.Popen(['docker','run','--rm','-i','--network','none',
                   '-v',f'{lab}:/lab','-v',f'{host}/install:/work/install:ro',
                   '-v',f'{script}:/bridge.py:ro',
                   'ibm3705-host:24.04','python3','/bridge.py',*args],
                  stdin=sp.PIPE,stdout=sp.PIPE) as docker:
        try:
            sp.run(program,stdin=docker.stdout,
                   stdout=docker.stdin,timeout=210,check=True)
        finally:
            docker.stdin.close()
        if docker.wait(timeout=110 if mode in ('initest-section-d','initest-yes') else 20 if yes else 10):
            sys.exit('Hercules bridge failed')
    if mode in ('initest-second','initest-more','initest-section-d','initest-plan','initest-extended','initest-yes'):
        from initest_more import extract
        extract(lab)
    elif yes:
        from initest_next import extract
        extract(lab, mode!='initest', mode in ('initest-service','initest-chain'), mode=='initest-chain')
    if mode=='activate':
        check_console(lab/'console.log',mode,tenth=True)
    if mode in ('break','write','write2','write3','load','assign'):
        check_console(lab/'console.log',mode)


def check_console(path,mode,*,fourth=True,tenth=False):
    log = path.read_text(errors='replace')
    events = re.findall(r'1:0660: (?:CCW=([0-9A-F]{2}), CCW count=([0-9A-F]{4})|'
                        r'Sending CCW ([0-9A-F]{2})|write adpt\(\d+\) completed. Bytes sent: (\d+)|'
                        r'(Release Lock OK))',log)
    if mode=='activate':
        offsets=[436,483,532,581,706,841] if tenth else [436,483]
        if any(log.count('CCTAG002D 1:0660: '+event)!=len(offsets)
               for event in ('ATTN received 80','Release Lock OK')):
            sys.exit('Unexpected Attention or release count')
        replies = bytearray()
        tags = []
        for line in path.with_name('wire').read_text().splitlines():
            _,direction,value = line.split()
            if direction=='bus-out':
                replies.extend(bytes.fromhex(value))
            if direction=='tag-out':
                tags.append((len(replies),value))
        if replies[328:]!=Path('build/activation.reply').read_bytes()[:559 if tenth else 201 if fourth else 156] or tags!=[(i,'80') for i in offsets]:
            sys.exit(f'Unexpected live activation replies or Attention offsets {tags}')
    start = next((i for i,e in enumerate(events) if e[0]=='09'),len(events))
    # Match consecutive device events so a later Write cannot supply a missing release.
    expected = [('09','0178',376),('03','0001',0)]
    for _ in range({'break':0,'write':1,'write2':2,'write3':3,'load':157,'assign':157,'activate':157}[mode]):
        expected += [('01','0200',512),('03','0001',0)]
    if mode in ('load','assign','activate'):
        start=0
        expected=[('03','0001',0),('03','0001',0),('04','0001',0),('03','0001',0),
                  ('04','0001',0),('05','0108',264),('03','0001',0)]+expected
        expected.extend([('09','0080',128),('03','0001',0),('01','0004',4)])
    if mode in ('assign','activate'):
        expected.extend([('31','0001',0),('09','0016',22),('03','0001',0),('32','0001',0)])
    if mode=='activate':
        expected.extend([('02','0FB0',0),('02','0FB0',0),('51','0001',0),
                         ('09','000E',14),('03','0001',0),('52','0001',0),
                         ('02','0FB0',0),('31','0001',0),('09','0027',39),
                         ('03','0001',0),('32','0001',0)])
        if fourth:
            expected.append(('02','0FB0',0))
        if tenth:
            for select,length,reads in [('51',21,1),('31',18,2),('51',18,2),('31',21,1)]:
                expected.extend([(select,'0001',0),('09',f'{length:04X}',length),('03','0001',0),
                                 ('52' if select=='51' else '32','0001',0)])
                expected.extend([('02','0FB0',0)]*reads)
    wanted = []
    for index,(op,count,size) in enumerate(expected):
        if mode=='activate' and op in ('52','32') and expected[index-2][1] in ('000E','0027','0015','0012'):
            wanted.append(('','','','','Release Lock OK'))
        wanted.extend([(op,count,'','',''),('','',op,'',''),('','','','8','')])
        if size:
            wanted.append(('','','',str(size),''))
        wanted.append(('','','','','Release Lock OK'))
    if mode=='activate' and tenth:
        sequence = [r'IST270I +370X N16A ', r'IST631I +UNABLE TO ACTIVATE LINK L16A23 ',
                    r'IST631I +UNABLE TO ACTIVATE LINK L16A20 ', r'IST093I +N16A +ACTIVE']
        if not re.search('.*?'.join(sequence),log,re.S):
            sys.exit('Missing ordered N16A load, link failures and activation')
    elif mode=='activate' and fourth:
        wanted.extend([('51','0001','','',''),('','','51','',''),('','','','8','')])
    elif mode in ('assign','activate'):
        wanted.extend([('02','0FB0','','',''),('','','02','',''),('','','','8','')])
    elif mode=='load':
        wanted.extend([('31','0001','','',''),('','','31','',''),('','','','8','')])
    else:
        wanted.extend([('01','0200','','',''),('','','01','','')])
    for i,event in enumerate(wanted,start):
        if i>=len(events) or events[i]!=event:
            sys.exit(f'Missing Hercules event {event} at device event {i}')
    if mode in ('assign','activate'):
        if not re.search(r'IST270I +370X N16A ',log):
            sys.exit('Missing IST270I N16A')
        if tenth:
            print('IST093I N16A ACTIVE, both links failed, Hercules released tenth Read')
        elif mode=='activate' and fourth:
            print('Hercules released fourth Read, sent 51')
        else:
            print('Hercules released assignment and 32, sent 02')
        return
    if mode=='load':
        if not re.search(r'IST270I +370X N16A ',log):
            sys.exit('Missing IST270I N16A')
        print('Hercules released all',len(expected),'commands and sent 31')
        return
    print('Hercules released', ' '.join(op for op,_,_ in expected), 'then issued 01')


if __name__=='__main__':
    bridge() if sys.argv[1:2]==['bridge'] else run(sys.argv[1] if len(sys.argv)>1 else 'ncp')
