set -u
export PATH=/work/install/bin:$PATH LD_LIBRARY_PATH=/work/install/lib
cd mvs
dasdls dasd/ncpssp.3350 >ncpssp.txt
dasdcat -i dasd/ncpssp.3350 'SYS1.NCPSAMP/?' >samples.txt
dasdcat -i dasd/ncpssp.3350 SYS1.NCPSAMP/NCPGEN:c >ncpgen.jcl
dasdcat -i dasd/ncpssp.3350 SYS1.NCPSAMP/N16A:c >n16a.txt
dasdcat -i dasd/mvsres.148 SYS1.PARMLIB/LNKLST00:c >lnklst.txt
grep -iq n16a samples.txt && test -s ncpgen.jcl && test -s n16a.txt
