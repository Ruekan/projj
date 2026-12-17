"""Combine generated inventory with explicit QA evidence. No automatic acceptance."""
from pathlib import Path
import json

root = Path(__file__).resolve().parents[2]
tmp = root/'local-backup/a04'
records = {}
for group in json.loads((root/'assets/catalog.json').read_text('utf8'))['groups']:
    entries = json.loads((tmp/(group['id']+'.records')).read_text('utf8'))
    assert len(entries)==len(group['items'])*(1+group['variantsPerSource'])
    records.update(entries)
assert len(records)==1120
prior = json.loads((root/'assets/production.json').read_text('utf8'))
if any(v.get('accepted') or v.get('technical') or v.get('visual') for v in prior.values()):
    raise SystemExit('Existing reviews require a targeted update')
(root/'assets/production.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n','utf8')
for i in [1,2,3,4,5,6,7,9,17,18]:
    file=root/f'lowborn/audio/audio_{i:02d}.ogg.import'
    if file.exists():
        file.write_text(file.read_text('utf8').replace('loop=false','loop=true'),'utf8')
