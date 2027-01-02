"""Report Raspberry Pi bench tools, USB devices and available disk space."""

import shutil
import subprocess
from pathlib import Path


def main():
    for tool in ("hercules", "openocd", "lsusb", "rsync", "python3"):
        print(f"{tool}: {shutil.which(tool) or 'missing'}", flush=True)

    free_bytes = shutil.disk_usage(Path.home()).free
    print(f"Free space in home filesystem: {free_bytes / 1024**3:.2f} GiB", flush=True)
    subprocess.run(["lsusb"], check=True)


if __name__ == "__main__":
    main()
