"""Verify the TK4- Update 08 distribution and stage disposable DASD copies."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys

profile = "ncp" if sys.argv[1]=="ncp" else "mvs"
tk = Path(os.environ.get("TK4", "../Downloads/tk4-_v1.00_current"))
out = Path("build/host")
if profile == "ncp" and (out/profile).exists():
    sys.exit("Existing NCP lab preserved. Move it aside before preparing fresh disks.")
out.mkdir(parents=True, exist_ok=True)
for name, digest in {
    "comm3705.c": "f3a24cb57869a699da433a83465de73f3017e4bf1b90b3ad2399038c899e0b17",
    "ncpssp.3350": "b568d6f22beb1c9eeec81bbef6eceae79c3e93bc529d335215888724d29947fe",
}.items():
    source = Path("build/r5/Hercules files") / name
    if hashlib.sha256(source.read_bytes()).hexdigest() != digest:
        raise SystemExit(f"Unexpected R5 input: {source}")
for line in Path("scripts/host/tk4.sha256").read_text().splitlines():
    digest, name = line.split("  ")
    source = tk/name
    if hashlib.sha256(source.read_bytes()).hexdigest() != digest:
        raise SystemExit(f"TK4- input differs from recorded hash: {source}")
    if name.endswith(".tgz") and sys.argv[1]=="build":
        subprocess.run(["tar","xzf",source,"-C",out],check=True)
    if name.startswith("dasd/") and sys.argv[1] in ("mvs","ncp"):
        dest = out/profile/name
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, dest)
if sys.argv[1] in ("mvs","ncp"):
    work=out/profile
    for folder in ("prt","log","pch","jcl"):
        (work/folder).mkdir(exist_ok=True)
    (work/"jcl/dummy").touch()
    shutil.copyfile("build/r5/Hercules files/ncpssp.3350",work/"dasd/ncpssp.3350")
    lines=(tk/"conf/tk4-.cnf").read_text().splitlines()
    with (work/"mvs.cnf").open("w") as f:
        for line in lines:
            if line.startswith(("HTTP","DIAG8CMD","#","INCLUDE","$")):
                continue
            print(line.replace("${TK4CRLF}",""),file=f)
        print("0009 3215-C\n0244 3350 dasd/ncpssp.3350\n0660 3705 adaptip=127.0.0.1 port=37051 debug=yes",file=f)
