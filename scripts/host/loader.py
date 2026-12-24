"""Generate and submit local TK4- installation jobs through the isolated lab reader."""
from pathlib import Path
import os, re, sys

root=Path("build/host/ncp")
task=sys.argv[1]
if task not in ('catalog','config','remove','generate','assemble'):
    sys.exit("Choose catalog, config, remove, generate or assemble")
if not (root/'commands').is_file():
    sys.exit("Start the isolated NCP lab first")

def require_success(name, steps):
    spool=(root/'prt/prt00e.txt').read_text(errors='replace')
    for step in steps.split():
        if f'IEF142I {name} {step} - STEP WAS EXECUTED - COND CODE 0000' not in spool:
            sys.exit(f"Missing successful {name} {step} in printer output")

if task in ('config','remove'):
    require_success('CAT3705','CAT LIST')
if task=='remove':
    require_success('CFG3705','LINK VOLS CONFIG SOURCE')
    if not (root/'loader.sha256').read_text().startswith('07c1a2fec7d7853506eba4dcf816cf71ba5d72491013b4cbc0c94bca47aae9be '):
        sys.exit("Unexpected SSP loader")
if task=='assemble':
    require_success('N16AGEN','STAGE1 CARDS')

libraries="GEN3705 MAC3705 NCPOBJ1 NCPSAMP NCPSTG1 OBJ3705 SSPLIB".split()
def job(name):
    return f"//{name} JOB 1001,'3705 LAB',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),\n//         USER={os.environ['TK4_USER']},PASSWORD={os.environ['TK4_PASSWORD']}\n"

def submit(text):
    if any(len(s)>80 for s in text.splitlines()):
        raise ValueError("card over 80 columns")
    path=root/(task+'.jcl')
    with os.fdopen(os.open(path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600), 'w') as f:
        f.write(text+'//\n')
    with (root/'commands').open('a') as f:
        f.write(f'devinit 00c {path.name} ascii eof\n')

if task=='catalog':
    s=job('CAT3705')+"""//CAT EXEC PGM=IEHPROGM
//SYSPRINT DD SYSOUT=*
//VOL DD UNIT=3350,VOL=SER=NCPSSP,DISP=OLD
//SYSIN DD *
"""
    for lib in libraries:
        s+=f" CATLG DSNAME=SYS1.{lib},VOL=3350=NCPSSP\n"
    s+="""/*
//LIST EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN DD *
"""
    for lib in libraries:
        s+=f" LISTCAT ENTRIES(SYS1.{lib}) VOLUME\n"
    s+='/*\n'
    for m in ['ATCSTR00','ATCCON01','ATCCON02']:
        s+=f"""//{m} EXEC PGM=IEBGENER
//SYSUT1 DD DSN=SYS1.VTAMLST({m}),DISP=SHR
//SYSUT2 DD SYSOUT=A
//SYSPRINT DD SYSOUT=*
//SYSIN DD DUMMY
"""
    submit(s)

def member(step,ds,lines):
    return f"""//{step} EXEC PGM=IEBGENER
//SYSPRINT DD SYSOUT=*
//SYSUT2 DD DSN=SYS1.{ds},DISP=SHR
//SYSIN DD DUMMY
//SYSUT1 DD DATA,DLM=ZZ
""" + '\n'.join(lines)+'\nZZ\n'

def records(name):
    return [l for l in (root/name).read_text().splitlines() if l.strip() and not l.startswith("HHC")]

if task=='config':
    links=records('LNKLST00')
    assert links[-1].strip()=='SYS2.DSSLIB'
    links[-1]+=','
    links.append(' SYS1.SSPLIB')
    vols=records('VATLST00')
    assert not any(l.startswith('NCPSSP') for l in vols)
    vols.insert(0,'NCPSSP,0,2,3350    ,N')
    s=job('CFG3705')
    s+=member('LINK','PARMLIB(LNKLST00)',links)
    s+=member('VOLS','PARMLIB(VATLST00)',vols)
    s+=member('CONFIG','VTAMLST(ATCCON01)',[x.ljust(71)+'X' for x in ['ATSO,','ASNASOL,','AJRP,','L3274,','L3791,']]+['S3705'])
    s+="""//SOURCE EXEC PGM=IEBGENER
//SYSPRINT DD SYSOUT=*
//SYSIN DD DUMMY
//SYSUT1 DD DSN=SYS1.NCPSAMP(N16A),DISP=SHR
//SYSUT2 DD DSN=SYS1.VTAMLST(N16A),DISP=SHR
"""
    submit(s)

if task=='remove':
    s=job('RM3705')+"""//OLD EXEC PGM=IKJEFT01
//SYSTSPRT DD SYSOUT=*
//SYSTSIN DD *
 DELETE 'SYS1.LINKLIB(IFLOADRN)'
/*
"""
    submit(s)

if task=='generate':
    s=job('N16AGEN')+"""//STAGE1 EXEC PGM=CWAX00,REGION=320K
//STEPLIB DD DSN=SYS1.SSPLIB,DISP=SHR
//SYSLIB DD DSN=SYS1.GEN3705,DISP=SHR
//OBJ1 DD DSN=SYS1.NCPOBJ1,DISP=SHR
//SYSUT1 DD UNIT=3350,VOL=SER=NCPSSP,SPACE=(CYL,(5,2))
//SYSUT2 DD UNIT=3350,VOL=SER=NCPSSP,SPACE=(CYL,(5,2))
//SYSUT3 DD UNIT=3350,VOL=SER=NCPSSP,SPACE=(CYL,(5,2))
//SYSPRINT DD SYSOUT=*
//SYSPUNCH DD DSN=SYS1.NCPSTG1,DISP=OLD
//SYSIN DD DSN=SYS1.VTAMLST(N16A),DISP=SHR
//CARDS EXEC PGM=IEBGENER,COND=(0,NE)
//SYSUT1 DD DSN=SYS1.NCPSTG1,DISP=SHR
//SYSUT2 DD SYSOUT=A,DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSPRINT DD SYSOUT=*
//SYSIN DD DUMMY
"""
    submit(s)

if task=='assemble':
    spool=(root/'prt/prt00e.txt').read_text(errors='replace')
    deck=spool[spool.rindex("//NCPGEN0 JOB 1,'NCP SYSGEN'"):]
    end=' NAME N16A(R)\n/*'
    deck=deck[:deck.index(end)+len(end)]
    assert re.findall(r'^//S(\d+) EXEC ',deck,re.M)==[str(i) for i in range(1,18)]
    assert deck.count('//SYSLMOD DD DSN=SYS1.VTAMLIB,DISP=OLD')==1
    assert deck.isascii() and all(len(card)<=80 for card in deck.splitlines())
    deck=deck.replace('//SYSLMOD DD DSN=SYS1.VTAMLIB,DISP=OLD','//SYSLMOD DD DSN=SYS1.VTAMLIB,DISP=SHR')
    submit(job('N16ALNK')+deck.split('\n',1)[1]+'\n')
