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
    peer = terminal = controller = None
    if Path('i3274').is_file():
        sys.path.insert(0,'/lab')
        from serial20 import Peer
        peer = Peer()
        if Path('i3271').exists():
            from terminal20 import connect
            with socket.socket() as bsc:
                bsc.bind(('127.0.0.1',37523))
                bsc.listen()
                bsc.settimeout(8)
                controller=sp.Popen(['./i3271','-cchn','127.0.0.1','-line','23'],
                                    stdin=sp.DEVNULL,stdout=open('3271.log','xb'),stderr=sp.STDOUT)
                line,_=bsc.accept()
                line.settimeout(6)
            tn=connect(32711)
            banner=bytearray()
            while not banner.endswith(bytes.fromhex('ffef')):
                chunk=tn.recv(2048)
                if not chunk or len(banner)>4096:
                    raise ValueError('3271 banner')
                banner.extend(chunk)
            Path('terminal.bin').write_bytes(banner)
            keyboard=Path('key23.terminal').exists()
            pressed=False
            prompt=Path('tso23.terminal')
            keys=iter([(17,39,'7d40c5d3d6c7d6d5ffef'),(10,131,'6cffef'),
                       (20,169,'7dc2e511c260d3d6c7d6d5ffef')])
        elif Path('terminal20.py').exists() and not peer.screen:
            terminal = sp.Popen(['python3','terminal20.py'],stdin=sp.DEVNULL,
                                stdout=open('terminal.log','xb'),stderr=sp.STDOUT)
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
            deadline = time.monotonic()+(330 if controller or Path('tso20.turns').exists() else 185 if Path('request-lus').exists() else 150)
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
                            if sys.argv[2:]==['connected']:
                                # Leave the sockets open for unsolicited host traffic.
                                end = time.monotonic()+15
                                while (remaining := end-time.monotonic()) > 0:
                                    for sock in select.select([bus,tag],[],[],remaining)[0]:
                                        chunk = sock.recv(4096)
                                        if not chunk:
                                            raise EOFError('guest socket closed')
                                        print(time.monotonic_ns(),'bus-in' if sock==bus else 'tag-in',
                                              chunk.hex(),file=wire)
                            else:
                                time.sleep(1)
                            return
                        if sent>=328 and sys.argv[2:] in (['activate'],['connected']):
                            if controller and data==bytes([4]) and prompt.exists():
                                frame=exact(exact(1)[0])
                                size=exact(1)[0]
                                if size>5:
                                    length,offset,key=next(keys)
                                    screen=Path('terminal.bin').read_bytes()
                                    if (length!=size or len(screen)!=offset or
                                            screen!=prompt.read_bytes()[:offset]):
                                        raise ValueError('unexpected 3271 keyboard state')
                                    tn.sendall(bytes.fromhex(key))
                                    with open('keys','ab') as logkeys:
                                        logkeys.write(bytes.fromhex(key))
                                    time.sleep(.5)
                                line.sendall(frame[1:])
                                reply=line.recv(size,socket.MSG_WAITALL) if size else b''
                                with open('bsc-wire','a') as trace:
                                    print(frame.hex(),reply.hex(),file=trace)
                                if len(reply)!=size:
                                    raise ValueError('short 3271 response')
                                if frame[3]==2:
                                    record=tn.recv(len(frame)-7,socket.MSG_WAITALL)
                                    if record!=frame[5:-4]+bytes.fromhex('ffef'):
                                        raise ValueError('3271 screen record')
                                    with open('terminal.bin','ab') as screenlog:
                                        screenlog.write(record)
                                sys.stdout.buffer.write(reply)
                                sys.stdout.buffer.flush()
                                continue
                            if controller and data==bytes([3]):
                                frame=exact(exact(1)[0])
                                # Verilator checks the complete serial record before forwarding it.
                                record=frame[1:]
                                if keyboard and not pressed and record==bytes.fromhex('323237ff'):
                                    tn.sendall(bytes.fromhex('7d4040ffef'))
                                    time.sleep(.5)
                                    pressed=True
                                line.sendall(record)
                                size=0 if record.endswith(bytes.fromhex('323237ff')) else 5 if record[2] in (2,96) else 4
                                if keyboard and pressed and record==bytes.fromhex('323240407f7f2dff'):
                                    size=12
                                    keyboard=False
                                reply=line.recv(size,socket.MSG_WAITALL) if size else b''
                                if record[2]==2:
                                    with open('terminal.bin','ab') as screen:
                                        screen.write(tn.recv(39,socket.MSG_WAITALL))
                                with open('bsc-wire','a') as trace:
                                    print(frame.hex(),reply.hex(),file=trace)
                                if len(reply)!=size:
                                    raise ValueError('unexpected BSC response')
                                sys.stdout.buffer.write(reply)
                                sys.stdout.buffer.flush()
                                continue
                            if peer and data==b'\x02':
                                frame=exact(exact(1)[0])
                                expected=exact(1)[0] if peer.tso else None
                                sys.stdout.buffer.write(peer.exchange(frame,expected))
                                sys.stdout.buffer.flush()
                                continue
                            on_tag = data[0]
                            payload = exact(exact(1)[0])
                            data = exact(1)
                            if on_tag:
                                tag.sendall(data)
                                print(time.monotonic_ns(),'tag-out',data.hex(),file=wire)
                                continue
                            if payload:
                                bus.sendall(payload)
                                sent += len(payload)
                                print(time.monotonic_ns(),'bus-out',payload.hex(),file=wire)
                                time.sleep(0.1)
                        sent += 1
                        bus.sendall(data)
                        print(time.monotonic_ns(),'bus-out',data.hex(),file=wire)
                        if sent==328+657 and Path('request-pu').exists():
                            deadline_pu = time.monotonic()+6
                            while True:
                                logdata = Path('console.log').read_bytes()
                                if all(re.search(rb'IST093I +'+node+rb' +ACTIVE', logdata)
                                       for node in (b'N16A',b'L16A20',b'L16A23')):
                                    break
                                if time.monotonic() >= deadline_pu:
                                    raise TimeoutError('No connected activation before PU request')
                                time.sleep(0.05)
                            Path('station.rc').write_text('/v net,act,id=P16A20A\n')
                        if sent in (328+821,328+891) and Path('request-lus').exists():
                            idx = 1 if sent==328+821 else 2
                            prerequisite = b'P16A20A' if idx==1 else b'T16A20A1'
                            limit = time.monotonic()+6
                            while not re.search(rb'IST093I +'+prerequisite+rb' +ACTIVE',
                                                Path('console.log').read_bytes()):
                                if time.monotonic()>=limit:
                                    raise TimeoutError('Missing activation before ACTLU')
                                time.sleep(0.05)
                            if idx==2 and peer.screen:
                                peer.enter()
                            Path(f'lu{idx}.rc').write_text(f'/v net,act,id=T16A20A{idx}\n')
                        if sent==328+961 and Path('request-cluster').exists():
                            limit=time.monotonic()+7
                            while not re.search(rb'IST093I +T16A20A2 +ACTIVE',Path('console.log').read_bytes()):
                                if time.monotonic()>=limit:
                                    raise TimeoutError('Missing LU2 activation')
                                time.sleep(0.05)
                            Path('cluster.rc').write_text('/v net,act,id=P16A23A\npause 6\n/v net,act,id=T16A23A1\n')
                        if sent==328+706 and Path('request-act').exists():
                            act_deadline = time.monotonic()+5
                            while not re.search(rb'IST105I +L16A23 +NODE NOW INACTIVE',
                                                Path('console.log').read_bytes()):
                                if time.monotonic() >= act_deadline:
                                    raise TimeoutError('No IST105I before ACT')
                                time.sleep(0.05)
                            Path('reactivate.rc').write_text('/v net,act,id=L16A23\n')
                        if data == b'\x02':
                            time.sleep(0.1)
                        print('sent', data.hex(),file=sys.stderr)
            raise TimeoutError('channel exchange timed out')
        finally:
            if controller:
                tn.close()
                line.close()
                controller.kill()
                controller.wait()
            if terminal:
                terminal.kill()
                terminal.wait()
            if peer:
                peer.close()
            guest.kill()
            guest.wait()


def inact_frame(incoming):
    import hashlib
    frame = incoming[84347:84373]
    if (len(frame)!=26 or frame[0]!=9 or frame[4:8]!=bytes.fromhex('60400012') or
            hashlib.sha256(frame[8:]).hexdigest()!='ef6748120c787f54bcd3a5c757046475ee4a7cc1669e8f9428f67e67fe4935b1'):
        sys.exit('Unexpected L16A23 INACT 09 header or payload')
    return frame


def noop_frame(incoming):
    frame = incoming[84373:84381]
    if frame[:1]!=b'\x03' or frame[4:]!=bytes.fromhex('00400001'):
        sys.exit('Unexpected INACT 03 header')
    return frame


def select52_frame(incoming):
    frame = incoming[84381:84389]
    if frame[:1]!=b'\x52' or frame[4:]!=bytes.fromhex('60000001'):
        sys.exit('Unexpected INACT 52 header')
    return frame


def read02_frame(incoming):
    frame = incoming[84389:84397]
    if frame[:1]!=bytes([2]) or frame[4:]!=bytes.fromhex('60400fb0'):
        sys.exit('Unexpected INACT Read header')
    return frame


def extract_inact(noop=False, select52=False, read02=False):
    lab = Path('build/host')/('rtl-o2fm0ro1' if read02 else 'rtl-1i8eej8c' if select52 else 'rtl-0kscvo75' if noop else 'rtl-fn33dzhe')
    if not all((lab/name).is_file() for name in ('console.log','wire')):
        sys.exit(f'Missing INACT capture in {lab}')
    check_console(lab/'console.log','activate',tenth=True,connected=True,select23=True,write23=noop,noop23=select52,select52=read02)
    incoming = b''.join(bytes.fromhex(value) for _,direction,value in
                        map(str.split,(lab/'wire').read_text().splitlines()) if direction=='bus-in')
    if len(incoming)!=(84397 if read02 else 84389 if select52 else 84381 if noop else 84373):
        sys.exit('Unexpected INACT capture length')
    if read02:
        Path('build/read02.bus').write_bytes(read02_frame(incoming))
        return
    if select52:
        Path('build/select52.bus').write_bytes(select52_frame(incoming))
        return
    if noop:
        Path('build/noop23.bus').write_bytes(noop_frame(incoming))
        return
    Path('build/inact23.bus').write_bytes(inact_frame(incoming))


def run(mode):
    if mode in ('extract-act31','extract-act09','extract-act03','extract-act32','extract-act02'):
        read = mode=='extract-act02'
        selection = read or mode=='extract-act32'
        noop = selection or mode=='extract-act03'
        write = noop or mode=='extract-act09'
        lab = Path('build/host')/('rtl-29zu8n57' if read else 'rtl-grssypdw' if selection else 'rtl-as8o0t6w' if noop else 'rtl-pc0j1p7q' if write else 'rtl-9pl99qj7')
        if not all((lab/name).is_file() for name in ('console.log','wire')):
            sys.exit(f'Missing ACT capture in {lab}')
        incoming = check_console(lab/'console.log','activate',tenth=True,connected=True,
                                 select23=True,write23=True,noop23=True,select52=True,
                                 read02=True,reactivate=True,act31=write,act09=noop,act03=selection,act32=read)
        if read:
            if not incoming or len(incoming)!=84455 or incoming[84447]!=2 or incoming[84451:]!=bytes.fromhex('60400fb0'):
                sys.exit('Unexpected ACT Read frame')
            Path('build/act02.bus').write_bytes(incoming[84447:])
        elif selection:
            if not incoming or incoming[84439:]!=bytes.fromhex('3200000060000001'):
                sys.exit('Unexpected ACT 32 frame')
            Path('build/act32.bus').write_bytes(incoming[84439:])
        elif noop:
            if not incoming or len(incoming)!=84439 or incoming[84431]!=3 or incoming[84435:]!=bytes.fromhex('00400001'):
                sys.exit('Unexpected ACT 03 frame')
            Path('build/act03.bus').write_bytes(incoming[84431:])
        elif write:
            if not incoming or len(incoming)!=84431 or incoming[84405]!=9 or incoming[84409:84413]!=bytes.fromhex('60400012'):
                sys.exit('Unexpected ACT 09 frame')
            Path('build/act09.bus').write_bytes(incoming[84405:])
        else:
            Path('build/act31.bus').write_bytes(incoming[84397:])
        return
    if mode=="extract-02":
        return extract_inact(noop=True,select52=True,read02=True)
    if mode=="extract-52":
        return extract_inact(noop=True,select52=True)
    if mode=="extract-noop":
        return extract_inact(True)
    if mode=="extract-inact":
        return extract_inact()
    act02 = mode=='act02'
    act32 = act02 or mode=='act32'
    act03 = act32 or mode=='act03'
    act09 = act03 or mode=='act09'
    act31 = act09 or mode=='act31'
    reactivate = act31 or mode=='reactivate23'
    read02 = reactivate or mode=='read02'
    select52 = read02 or mode=='select52'
    noop23 = select52 or mode=='noop23'
    write23 = noop23 or mode=='write23'
    select23 = write23 or mode=='select23'
    inactivate = select23 or mode=='inactivate23'
    tso = mode=='tso20'
    enter = tso or mode=='enter'
    display = enter or mode=='display'
    tso23 = mode=='bsc-tso'
    key23 = tso23 or mode=='bsc-terminal'
    poll = key23 or mode=='bsc-poll'
    cluster = poll or mode=='bsc23'
    lus = cluster or display or mode=='lus'
    actpu = lus or mode=='actpu'
    contact = actpu or mode=='contact20'
    pu_read = contact or mode=='pu-read'
    station = pu_read or mode=='pu20'
    connected = station or inactivate or mode=='connected'
    if connected:
        mode = 'activate'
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
    if connected:
        with (lab/'start.rc').open('a') as rc:
            rc.write('pause 30\n/v net,act,id=L16A20\npause 5\n/v net,act,id=L16A23\n')
            if station:
                rc.write('pause 8\nscript /lab/station.rc\n')
                (lab/'request-pu').touch()
                if lus:
                    (lab/'request-lus').touch()
                    rc.write('pause 20\nscript /lab/lu1.rc\n')
                    if not display:
                        rc.write('pause 15\nscript /lab/lu2.rc\n')
                    if cluster:
                        rc.write('pause 15\nscript /lab/cluster.rc\n')
                        (lab/'request-cluster').touch()
            if inactivate:
                rc.write('pause 8\n/v net,inact,id=L16A23\n')
                if reactivate:
                    (lab/'request-act').touch()
                    rc.write('pause 7\nscript /lab/reactivate.rc\n')
    variant = 'connected' if connected else mode
    program = ['build/ipl/Vipl','act02' if act02 else 'act32' if act32 else 'act03' if act03 else 'act09' if act09 else 'act31' if act31 else 'read02' if read02 else 'select52' if select52 else 'noop23' if noop23 else 'write23' if write23 else 'select23' if select23 else variant,'live']
    if pu_read:
        program[1]='realtso20' if tso else 'realenter' if enter else 'realtso23' if tso23 else 'realkey23' if key23 else 'realpoll' if poll else 'realbsc' if cluster else 'realdisplay' if display else 'reallus' if lus else 'realpu' if actpu else 'station20' if contact else 'pu20'
    if tso:
        shutil.copyfile(script.with_name('tso20.py'),lab/'tso20.py')
        shutil.copy2('build/tso20.turns',lab/'tso20.turns')
        (lab/'screen.req').write_bytes(b'tso20')
    elif enter:
        shutil.copy2('build/screen.req',lab/'screen.req')
    if tso23:
        shutil.copy2('build/tso23.terminal',lab/'tso23.terminal')
    elif key23:
        shutil.copy2('build/key23.terminal',lab/'key23.terminal')
    if poll:
        shutil.copy2('build/pu20/detail/i3271',lab/'i3271')
    if display or poll:
        shutil.copyfile(script.with_name('terminal20.py'),lab/'terminal20.py')
    if contact:
        shutil.copy2(host/'i3274',lab/'i3274')
        shutil.copyfile(script.with_name('serial20.py'),lab/'serial20.py')
    if yes:
        script = script.with_name('initest_live.py')
        program = ['build/initest-replay/Vipl',mode.replace('initest','live')]
    if mode in ('initest-section-d','initest-plan','initest-extended','initest-yes'):
        program[0]='build/initest-256/Vipl'
    args = [mode if yes else 'bridge']
    if mode=='activate':
        args.append(variant)
    if mode=='initest-more':
        args.append(Path('build/initest-replay/limit').read_text())
    with sp.Popen(['docker','run','--rm','-i','--network','none',
                   '-v',f'{lab}:/lab','-v',f'{host}/install:/work/install:ro',
                   '-v',f'{script}:/bridge.py:ro',
                   'ibm3705-host:24.04','python3','/bridge.py',*args],
                  stdin=sp.PIPE,stdout=sp.PIPE) as docker:
        try:
            sp.run(program,stdin=docker.stdout,
                   stdout=docker.stdin,stderr=(lab/'simulation.log').open('xb') if lus else None,timeout=350 if tso or poll else 210,check=True)
        finally:
            docker.stdin.close()
        if docker.wait(timeout=110 if mode in ('initest-section-d','initest-yes') else 25 if yes or connected else 10):
            sys.exit('Hercules bridge failed')
    if mode in ('initest-second','initest-more','initest-section-d','initest-plan','initest-extended','initest-yes'):
        from initest_more import extract
        extract(lab)
    elif yes:
        from initest_next import extract
        extract(lab, mode!='initest', mode in ('initest-service','initest-chain'), mode=='initest-chain')
    if station:
        if not re.search(rb'/v net,act,id=P16A20A.*?IST097I +VARY +ACCEPTED',
                         (lab/'console.log').read_bytes(), re.S):
            sys.exit('Missing PU request acceptance')
    if mode=='activate':
        check_console(lab/'console.log',mode,tenth=True,connected=connected,pu_read=pu_read,contact=contact,actpu=actpu,lus=lus,display=display,enter=enter,cluster=cluster,select23=select23,write23=write23,noop23=noop23,select52=select52,read02=read02,reactivate=reactivate,act31=act31,act09=act09,act03=act03,act32=act32,act02=act02)
    if mode in ('break','write','write2','write3','load','assign'):
        check_console(lab/'console.log',mode)


def check_console(path,mode,*,pu_read=False,contact=False,actpu=False,lus=False,display=False,enter=False,cluster=False,fourth=True,tenth=False,connected=False,select23=False,write23=False,noop23=False,select52=False,read02=False,reactivate=False,act31=False,act09=False,act03=False,act32=False,act02=False):
    tso = path.with_name('tso20.turns').exists()
    log = path.read_text(errors='replace')
    if pu_read:
        select23=write23=noop23=select52=read02=True
    events = re.findall(r'1:0660: (?:CCW=([0-9A-F]{2}), CCW count=([0-9A-F]{4})|'
                        r'Sending CCW ([0-9A-F]{2})|write adpt\(\d+\) completed. Bytes sent: (\d+)|'
                        r'(Release Lock OK))',log)
    tso23=cluster and path.with_name('tso23.terminal').exists()
    key23=cluster and path.with_name('key23.terminal').exists()
    if mode=='activate':
        offsets=[436,483,532,581,706,841] if tenth else [436,483]
        if connected:
            offsets += [890,939]
            if noop23:
                offsets.append(988)
            if contact:
                offsets.append(1034)
                if actpu:
                    offsets.append(1086)
                    if lus:
                        offsets.extend([1152] if display else [1152,1222])
            if enter:
                offsets.extend([1219,1266,1354,1401,1448,1495,1542,1653,1742,1788,1831,2041] if tso else [1219,1271])
            if tso23:
                offsets.extend([1397,1460,1724,1826,1879,1929,1985,2038,2091,2141,2207])
            if key23:
                offsets.extend([1397,1455])
            if act03:
                offsets.append(1037)
        if any(log.count('CCTAG002D 1:0660: '+event)!=len(offsets)
               for event in ('ATTN received 80','Release Lock OK')):
            sys.exit('Unexpected Attention or release count')
        replies = bytearray()
        tags = []
        incoming = bytearray()
        for line in path.with_name('wire').read_text().splitlines():
            _,direction,value = line.split()
            if direction=='bus-in':
                incoming.extend(bytes.fromhex(value))
            if direction=='tag-in':
                sys.exit('Unexpected incoming tag')
            if direction=='bus-out':
                replies.extend(bytes.fromhex(value))
            if direction=='tag-out':
                tags.append((len(replies),value))
        reference = Path('build/activation.reply').read_bytes()[:559 if tenth else 201 if fourth else 156]
        if connected:
            reference = bytearray(Path('build/continuation.reply').read_bytes()[:612])
            terminal = reference[563:608]
            terminal[26],terminal[35] = 0x72,7
            reference.extend(terminal)
            if select23:
                reference.append(0x0c)
                if incoming[84339:84340]!=b'\x51' or incoming[84343:84347]!=bytes.fromhex('60000001'):
                    sys.exit('Bad INACT selection')
                if write23:
                    if pu_read:
                        if incoming[84347]!=9 or incoming[84351:84373]!=bytes.fromhex(
                                '60400012 1e00800008000008 00080b80000102018006'):
                            sys.exit('Unexpected PU Write')
                    else:
                        inact_frame(incoming)
                    reference.append(0x0c)
                    if noop23:
                        noop_frame(incoming)
                        reference.append(0x0c)
                        if select52:
                            select52_frame(incoming)
                            reference.append(0x0c)
                            if read02:
                                read02_frame(incoming)
                                terminal[26],terminal[35],terminal[43] = 0xce,8,1 if pu_read else 0x0b
                                reference.extend(terminal)
        if contact:
            reference.extend(bytes.fromhex('0c 1c0002000004b000000000c3e7c3c1d6c3e6c110704c35404d408e'
                                           '101c0008008000000300090b0000010280800601 0d'))
            if actpu:
                reference.extend(bytes.fromhex('0c0c0c0c 1c0002000004b000000000c3e7c3c1d6c3e6c110704c35408540ea'
                                               '101f000800800600010017eb80001111404040404040404000000701000000000000 0d'))
                if incoming[84429:84451]!=bytes.fromhex('1f00800608000001000c6b8000110101050000000001'):
                    sys.exit('Unexpected ACTPU PIU')
                if not re.search(r'IST093I +P16A20A +ACTIVE',log):
                    sys.exit('Missing PU activation')
                print('IST093I P16A20A ACTIVE')
                if lus:
                    for idx,ptr in enumerate(('4146',) if display else ('4146','41a2')):
                        reference.extend(bytes.fromhex(
                            '0c0c0c0c 1c0002000004b000000000c3e7c3c1d6c3e6c110704c354095'+ptr+
                            f'101f000800800{8+idx}0001001beb80000d010100850000000c0e0{3 if display else 1}00010000004040404040404040 0d'))
                        off=84491+56*idx
                        if incoming[off:off+16]!=bytes.fromhex(f'1f00800{8+idx}0800000100066b80000d0101'):
                            sys.exit('Unexpected ACTLU PIU')
                        if not re.search(rf'IST093I +T16A20A{idx+1} +ACTIVE',log):
                            sys.exit('Missing LU activation')
                        print(f'IST093I T16A20A{idx+1} ACTIVE')
            elif path.with_name('station-wire').read_text().splitlines()!=(
                    ['7ec193470f7e 7ec173470f7e']+19*['7ec111470f7e 7ec111470f7e']):
                sys.exit('Unexpected 3274 exchange')
        if tso:
            reference.extend(Path('build/tso20.reply').read_bytes())
            if path.with_name('terminal.bin').read_bytes()!=Path('build/tso20.terminal').read_bytes():
                sys.exit('TSO records differ')
        elif enter:
            reference.extend(Path('build/enter.reply').read_bytes())
            if path.with_name('terminal.bin').read_bytes()!=Path('build/pu20/enter/terminal.bin').read_bytes():
                sys.exit('TN3270 records differ')
        if cluster:
            reference.extend(Path('build/bsc23.reply').read_bytes())
            if tso23:
                reference.extend(Path('build/tso23.reply').read_bytes())
                if path.with_name('terminal.bin').read_bytes()!=Path('build/tso23.terminal').read_bytes():
                    sys.exit('TSO 023 screen mismatch')
            if key23:
                reference.extend(Path('build/key23.reply').read_bytes())
                if path.with_name('terminal.bin').read_bytes()!=Path('build/key23.terminal').read_bytes():
                    sys.exit('BSC screen mismatch')
            if not re.search(r'IST093I +P16A23A +ACTIVE.*?/v net,act,id=T16A23A1.*?IST093I +T16A23A1 +ACTIVE',log,re.S):
                sys.exit('Missing BSC activation')
            print('IST093I P16A23A and T16A23A1 ACTIVE')
        if act31:
            reference.append(0x0c)
        if act09:
            reference.append(0x0c)
        if act03:
            reference.append(0x0c)
        if act32:
            reference.append(0x0c)
        if act02:
            report = reference[612:657]
            report[25],report[26],report[35] = 0x3c,0xf6,9
            reference.extend(report)
        if replies[328:]!=reference or tags!=[(i,'80') for i in offsets]:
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
            groups = [('51',21,1),('31',18,2),('51',18,2),('31',21,1)]
            if connected:
                groups.extend([('51',18,1),('31',18,1)])
            for select,length,reads in groups:
                expected.extend([(select,'0001',0),('09',f'{length:04X}',length),('03','0001',0),
                                 ('52' if select=='51' else '32','0001',0)])
                expected.extend([('02','0FB0',0)]*reads)
    if select23:
        expected.append(('51','0001',0))
    if write23:
        expected.append(('09','0012',18))
    wanted = []
    for index,(op,count,size) in enumerate(expected):
        if mode=='activate' and op in ('52','32') and expected[index-2][1] in ('000E','0027','0015','0012'):
            wanted.append(('','','','','Release Lock OK'))
        wanted.extend([(op,count,'','',''),('','',op,'',''),('','','','8','')])
        if size:
            wanted.append(('','','',str(size),''))
        wanted.append(('','','','','Release Lock OK'))
    if noop23:
        wanted.extend([('03','0001','','',''),('','','03','',''),('','','','8',''),
                       ('','','','','Release Lock OK'),('','','','','Release Lock OK')])
    if select52:
        wanted.extend([('52','0001','','',''),('','','52','',''),('','','','8',''),
                       ('','','','','Release Lock OK')])
    if read02:
        wanted.extend([('02','0FB0','','',''),('','','02','',''),('','','','8',''),
                       ('','','','','Release Lock OK')])
    if contact:
        wanted.append(('','','','','Release Lock OK'))
        for op,count in [('32','0001'),('02','0FB0')]:
            wanted.extend([(op,count,'','',''),('','',op,'',''),('','','','8',''),
                           ('','','','','Release Lock OK')])
    if actpu:
        for op,count in [('31','0001'),('09','0016'),('03','0001'),('52','0001'),('02','0FB0')]:
            wanted.extend([(op,count,'','',''),('','',op,'',''),('','','','8','')])
            if op=='09':
                wanted.append(('','','','22',''))
            wanted.append(('','','','','Release Lock OK'))
            if op=='03':
                wanted.append(('','','','','Release Lock OK'))
    if lus:
        for select,read in [('51','32'),('31','52')][:1 if display else 2]:
            for op,count in [(select,'0001'),('09','0010'),('03','0001'),(read,'0001'),('02','0FB0')]:
                wanted.extend([(op,count,'','',''),('','',op,'',''),('','','','8','')])
                if op=='09':
                    wanted.append(('','','','16',''))
                wanted.append(('','','','','Release Lock OK'))
                if op=='03':
                    wanted.append(('','','','','Release Lock OK'))
    if tso:
        bus=Path('build/tso20.bus').read_bytes()
        pos=0
        while pos<len(bus):
            op=f'{bus[pos]:02X}'
            count=int.from_bytes(bus[pos+6:pos+8],'big')
            if op in ('52','32'):
                wanted.append(('','','','','Release Lock OK'))
            wanted.extend([(op,f'{count:04X}','','',''),('','',op,'',''),('','','','8','')])
            if op=='09':
                wanted.append(('','','',str(count),''))
            wanted.append(('','','','','Release Lock OK'))
            pos+=8+(count if op=='09' else 0)
    elif enter:
        for index,(op,count) in enumerate([('52',1),('02',4016),('31',1),('09',17),('03',1),
                                           ('51',1),('09',43),('03',1),('32',1),('02',4016)]):
            if index in (0,8):
                wanted.append(('','','','','Release Lock OK'))
            wanted.extend([(op,f'{count:04X}','','',''),('','',op,'',''),('','','','8','')])
            if op=='09':
                wanted.append(('','','',str(count),''))
            wanted.append(('','','','','Release Lock OK'))
    if cluster:
        extra=[('52',1),('02',4016),('31',1),('09',58),('03',1),('32',1),('02',4016)] if key23 else []
        activation=[('51',1),('09',22),('03',1),('31',1),('09',23),('03',1),
                    ('32',1),('02',4016),('02',4016),('51',1),('09',20),('03',1)]
        attention={0,5}
        if tso23:
            vector=Path('build/tso23.bus').read_bytes()
            attention={0,5,29,35,40,42,47,52,57,59,64}
            pos=0
            while pos<len(vector):
                op=vector[pos:pos+1].hex().upper()
                size=int.from_bytes(vector[pos+6:pos+8],'big')
                extra.append((op,size))
                pos+=8+(size if op in ('01','09') else 0)
        for index,(op,count) in enumerate(activation+extra):
            if index-len(activation) in attention:
                wanted.append(('', '', '', '', 'Release Lock OK'))
            wanted.extend([(op,f'{count:04X}','','',''),('','',op,'',''),('','','','8','')])
            if op in ('01','09'):
                wanted.append(('','','',str(count),''))
            wanted.append(('','','','','Release Lock OK'))
    if act31:
        wanted.extend([('31','0001','','',''),('','','31','',''),('','','','8',''),
                       ('','','','','Release Lock OK')])
    if act09:
        wanted.extend([('09','0012','','',''),('','','09','',''),('','','','8',''),
                       ('','','','18',''),('','','','','Release Lock OK')])
    if act03:
        wanted.extend([('03','0001','','',''),('','','03','',''),('','','','8',''),
                       ('','','','','Release Lock OK'),('','','','','Release Lock OK')])
    if act32:
        wanted.extend([('32','0001','','',''),('','','32','',''),('','','','8',''),
                       ('','','','','Release Lock OK')])
    if act02:
        wanted.extend([('02','0FB0','','',''),('','','02','',''),('','','','8',''),
                       ('','','','','Release Lock OK')])
    if mode=='activate' and tenth:
        sequence = [r'IST270I +370X N16A ', r'IST631I +UNABLE TO ACTIVATE LINK L16A23 ',
                    r'IST631I +UNABLE TO ACTIVATE LINK L16A20 ', r'IST093I +N16A +ACTIVE']
        if connected:
            sequence.extend([r'/v net,act,id=L16A20',r'IST093I +L16A20 +ACTIVE',
                             r'/v net,act,id=L16A23',r'IST093I +L16A23 +ACTIVE'])
        if select23:
            sequence.extend([r'/v net,act,id=P16A20A' if pu_read else r'/v net,inact,id=L16A23',r'IST097I +VARY +ACCEPTED',
                             r'1:0660: CCW=51, CCW count=0001'])
        if reactivate:
            sequence.extend([r'IST105I +L16A23 +NODE NOW INACTIVE',
                             r'/v net,act,id=L16A23',r'IST097I +VARY +ACCEPTED',
                             r'1:0660: CCW=31, CCW count=0001'])
        if act02:
            sequence.extend([r'1:0660: CCW=32, CCW count=0001',
                             r'1:0660: CCW=02, CCW count=0FB0',
                             r'CCBUS002D 1:0660: Release Lock OK',
                             r'IST093I +L16A23 +ACTIVE'])
        if not re.search('.*?'.join(sequence),log,re.S):
            sys.exit('Missing ordered N16A or link events')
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
        if connected:
            if pu_read:
                print('Hercules released PU activation Read')
            elif read02:
                if not re.search(r'CCW=52, CCW count=0001.*?CCW=02, CCW count=0FB0.*?'
                                 r'CCBUS002D 1:0660: Release Lock OK.*?'
                                 r'IST105I +L16A23 +NODE NOW INACTIVE',log,re.S):
                    sys.exit('Missing L16A23 inactivation after Read release')
                print('Hercules released post-INACT Read, IST105I L16A23 NODE NOW INACTIVE')
            else:
                print('Hercules released Read 12, N16A and both links ACTIVE')
            offset = 85345 if tso else 84671 if enter else 85710 if tso23 else 84862 if key23 else 84748 if cluster else 84531 if display else 84587 if lus else 84475 if actpu else 84413 if contact else 84455 if act02 else 84447 if act32 else 84439 if act03 else 84431 if act09 else 84405 if act31 else 84397 if read02 else 84389 if select52 else 84381 if noop23 else 84373 if write23 else 84347 if select23 else 84339
            following = incoming[offset:]
            if reactivate and (incoming[84397:84398]!=bytes([0x31]) or
                               incoming[84401:84405]!=bytes.fromhex('60000001') or
                               (not act31 and len(incoming)!=84405)):
                sys.exit('Unexpected ACT selection')
            if act09:
                frame = Path('build/act09.bus').read_bytes()
                if incoming[84405]!=frame[0] or incoming[84409:84431]!=frame[4:]:
                    sys.exit('Unexpected live ACT Write')
                print('Hercules released ACT 09')
            if act03:
                if incoming[84431:84432]!=bytes([3]) or incoming[84435:84439]!=bytes.fromhex('00400001'):
                    sys.exit('Unexpected live ACT 03')
                print('Hercules released ACT 03 and Attention')
            if act32:
                if incoming[84439:84440]!=bytes([0x32]) or incoming[84443:84447]!=bytes.fromhex('60000001'):
                    sys.exit('Unexpected live ACT 32')
                print('Hercules released ACT 32')
            if act02:
                if incoming[84447:84448]!=b'\x02' or incoming[84451:84455]!=bytes.fromhex('60400fb0'):
                    sys.exit('Unexpected live ACT Read')
                print('Hercules released ACT Read, second IST093I L16A23 ACTIVE')
            if following:
                if len(following)<8:
                    sys.exit('Incomplete host header at observation boundary')
                op = f'{following[0]:02X}'
                count = following[6:8].hex().upper()
                if events[len(wanted):len(wanted)+3] != [
                        (op,count,'','',''),('','',op,'',''),('','','','8','')]:
                    sys.exit('Next host header disagrees with console')
                print('Next host command at',offset,op,'count',count)
                if reactivate:
                    return incoming
            else:
                print('No host input in 15 seconds at',offset)
        elif tenth:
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
