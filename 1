# clean_state_push.py
import json,os
IN='state.tfstate'
OUT='state.tfstate.cleaned'
if not os.path.exists(IN):
    print("state.tfstate missing; run: terraform state pull > state.tfstate")
    raise SystemExit(1)
s=json.load(open(IN,'r',encoding='utf-8-sig'))
def cleanse_module(m):
    if 'resources' in m and isinstance(m['resources'], list):
        m['resources']=[r for r in m['resources'] if not str(r.get('type','')).startswith('github_')]
    if 'child_modules' in m:
        for cm in m['child_modules']: cleanse_module(cm)
if 'resources' in s and isinstance(s['resources'], list):
    s['resources']=[r for r in s['resources'] if not str(r.get('type','')).startswith('github_')]
if 'modules' in s and isinstance(s['modules'], list):
    for mod in s['modules']: cleanse_module(mod)
# bump serial based on remote snapshot (optional but safer)
try:
    rem=json.load(open('backups/state.before_cleanup.latest.tfstate','r',encoding='utf-8-sig'))
    s['lineage']=rem.get('lineage', s.get('lineage'))
    s['serial']=rem.get('serial', s.get('serial',0))+1
except Exception:
    pass
open(OUT,'w',encoding='utf-8').write(json.dumps(s,indent=2))
print("Wrote", OUT)

