from pathlib import Path
import json,zipfile,hashlib,xml.etree.ElementTree as ET
R=Path(__file__).resolve().parents[1]
stats=json.loads((R/'validation.json').read_text(encoding='utf-8'))
assert stats['glb_reimport_passed'] and stats['finite_vertices']
installer=(R/'Instalar_Tribunal.lua').read_text(encoding='utf-8')
tree=ET.parse(R/'Tribunal_Scripts.rbxmx')
embedded=[x.text for x in tree.findall('.//ProtectedString')]
for f in ['JusticeService.luau','JusticeBootstrap.server.luau','JusticeEffects.client.luau']:
 s=(R/'roblox'/f).read_text(encoding='utf-8')
 assert s in installer and s in embedded,f+' out of date'
manifest={}
for p in sorted(R.rglob('*')):
 if p.is_file() and p.suffix!='.zip' and 'tools' not in p.parts and p.name!='manifest.json':
  manifest[p.relative_to(R).as_posix()]={'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
(R/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
output=R/'Invokyr_Sala_da_Justica.zip'
with zipfile.ZipFile(output,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for name in [*manifest,'manifest.json']:z.write(R/name,'Sala_da_Justica/'+name)
with zipfile.ZipFile(output) as z:
 assert z.testzip() is None
 print('PACKAGE_OK',len(z.namelist()),'files',output.stat().st_size,'bytes')
