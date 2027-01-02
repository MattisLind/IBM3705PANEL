"""Use the same licensed amd64 runtime as HP21xx, mounting only a fresh source snapshot."""
import json,os,subprocess
from pathlib import Path
config=Path(os.getenv('ISE_CONFIG','../HP21xx_IO_FPGA/config/toolchain.local.json'))
cfg=json.loads(config.read_text()) if config.exists() else {}
def get(key,default=''):
    return os.getenv(key,cfg.get(key,default))
import tempfile, shutil, hashlib
top=os.getenv('ISE_TOP','controller')
assert top in ('ccu','controller','smi_ipl')
out=Path(tempfile.mkdtemp(prefix=top+'-real-',dir='build')).resolve()
print(out,flush=True)
files=['rtl/ccu.v','scripts/ise.sh','build/ros.hex']
if top=='smi_ipl':
    files.extend('benches/informer213/'+f for f in ('smi_ipl.v','smi_sram.ucf','sram_smoke.ucf'))
if top!='ccu':
    files.extend(['rtl/ca2.v','rtl/ipl.v','rtl/controller.v','rtl/scanner.v',
                  'rtl/sdlc_line.v','rtl/bsc_line.v'])
with (out/'sources.sha256').open('w') as log:
    for name in files:
        dest=out/Path(name).name
        shutil.copyfile(name,dest)
        print(hashlib.sha256(dest.read_bytes()).hexdigest(),dest.name,file=log)
args=['docker','run','--rm','--platform','linux/amd64','--pull=never',
      '-v',str(out)+':/work','-w','/work','--entrypoint','/bin/bash','-e','TOP='+top]
host_network = os.getenv('ISE_NETWORK_HOST') == '1'
if host_network:
    args.extend(['--network', 'host'])
elif os.getenv('ISE_NETWORK_NONE')=='1':
    args.extend(['--network','none'])
if not host_network and get('ISE_LICENSE_MAC'):
    args+=['--mac-address',get('ISE_LICENSE_MAC')]
if get('ISE_CONTAINER_LICENSE_FILE'):
    args+=['-e','XILINXD_LICENSE_FILE='+get('ISE_CONTAINER_LICENSE_FILE')]
args+=[get('ISE_IMAGE','hp21xx-ise:14.7'),'-c','source /opt/Xilinx/14.7/ISE_DS/settings64.sh /opt/Xilinx/14.7/ISE_DS >/dev/null && bash ise.sh']
subprocess.run(args,check=True)
