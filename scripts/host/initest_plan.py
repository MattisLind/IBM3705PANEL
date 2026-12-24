"""Private offline hypothesis for repeated E transfers, never acceptance data."""
from initest_records import records
from pathlib import Path

root = Path('build/initest-replay')
prefix = (root/'section-e').read_bytes()
if len(prefix)!=3682-1874:
    raise SystemExit('Need the first E Write capture')
payload = records('e')[0][768:]
if payload[:512]!=prefix[-512:] or len(payload)!=13064:
    raise SystemExit('E records differ from the captured transfer')
write = prefix[-520:-512]
chain = prefix[-528:-520]
# Repeat only the observed command and length. Confirm every byte from
# the disposable guest before presenting the corresponding CCW to RTL.
plan = prefix[:-520]
for i in range(25):
    plan += write + payload[i*512:(i+1)*512] + chain
(root/'plan').write_bytes(plan)
print('Development projection for 25 full Writes, excludes final partial record')
