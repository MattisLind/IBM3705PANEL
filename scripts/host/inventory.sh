set -eu -o pipefail
# Inspect the working disk images only while Hercules is stopped.
for m in IEASYS00 LNKLST00 VATLST00; do
 dasdcat -i dasd/mvsres.148 SYS1.PARMLIB/$m:c >$m
done
for lib in VTAMLST LINKLIB VTAMLIB; do
 dasdcat -i dasd/mvsres.148 "SYS1.$lib/?" >$lib.members || test -s "$lib.members"
done
dasdcat -i dasd/mvsres.148 SYS1.VTAMLST/ATCCON01:c >ATCCON01
dasdcat -i dasd/ncpssp.3350 SYS1.SSPLIB/IFLOADRN |sha256sum >loader.sha256
