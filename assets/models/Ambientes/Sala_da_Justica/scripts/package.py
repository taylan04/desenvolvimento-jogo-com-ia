import json,pathlib,zipfile
R=pathlib.Path(__file__).resolve().parents[1]
def quote(s):
 level='='
 while ']'+level+']' in s:level+='='
 return '['+level+'['+s+']'+level+']'
service=(R/'roblox/JusticeService.luau').read_text(encoding='utf-8');bootstrap=(R/'roblox/JusticeBootstrap.server.luau').read_text(encoding='utf-8');client=(R/'roblox/JusticeEffects.client.luau').read_text(encoding='utf-8')
code='''-- Execute in EDIT mode, with the imported Sala_da_Justica GLB Model selected.
local Selection=game:GetService('Selection')
local RunService=game:GetService('RunService')
assert(not RunService:IsRunning(),'Pare o Play antes de instalar.')
local model=Selection:Get()[1]
assert(model and model:IsA('Model'),'Selecione o Model importado de Sala_da_Justica.glb.')
assert(not workspace:FindFirstChild('TribunalJustica'),'TribunalJustica ja existe. Preserve seu trabalho; remova ou renomeie a instalacao anterior antes de reinstalar.')
assert(model:FindFirstChild('Estatua_Cabeca',true),'Selecione o modelo completo da sala, incluindo a estatua.')
assert(not game:GetService('ReplicatedStorage'):FindFirstChild('TribunalNetwork'),'TribunalNetwork ja existe.')
assert(not game:GetService('ServerScriptService'):FindFirstChild('Tribunal'),'Scripts do Tribunal ja existem.')
assert(not game:GetService('StarterPlayer').StarterPlayerScripts:FindFirstChild('JusticeEffects'),'JusticeEffects ja existe.')
local origin=Vector3.new(0,0,350) -- Edit this before installing if your map occupies this area.
local scale=3.57142857 -- meters to Roblox studs
local _,size=model:GetBoundingBox();model:ScaleTo(model:GetScale()*(18.55*scale/size.X))
local bounds=model:GetBoundingBox();model:PivotTo(model:GetPivot()+(origin+Vector3.new(0,5.5525*scale,0)-bounds.Position))
model.Name='TribunalJustica';model.Parent=workspace;model.WorldPivot=CFrame.new(origin)
model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
model:SetAttribute('DemoEnabled',true);model:SetAttribute('Phase','Idle');model:SetAttribute('Revision',0)
local function pos(x,y,z) return origin+Vector3.new(x,z,-y)*scale end
for _,o in ipairs(model:GetDescendants()) do if o:IsA('BasePart') then o.Anchored=true;o.CanCollide=false;o.CanTouch=false end end
local function part(name,p,s,visible)
 local o=Instance.new('Part');o.Name=name;o.Size=s;o.CFrame=CFrame.new(p);o.Anchored=true;o.CanCollide=false;o.CanTouch=false;o.Transparency=visible and 0 or 1;o.Parent=model;return o
end
local markers={Entrada={0,-7,0},Julgado={0,-2,0},Palavras={0,1,4.1},Receber={-3,-.6,1.8},Oferecer={3,-.6,1.8},Compartilhar={0,-5.2,1.8},Pescoco={0,3.4,8.11},BalancaPivo={-1.6254,3.0689,9.7225}}
for name,p in pairs(markers) do part(name,pos(p[1],p[2],p[3]),Vector3.new(.2,.2,.2)) end
for i=1,6 do local a=math.pi*(i-1)/5;part('Observador'..i,pos(4.5*math.cos(a),-4.3-math.sin(a),0),Vector3.new(.2,.2,.2)) end
local door=part('PortaEvento',pos(0,-8.35,3),Vector3.new(4.4,6,.3)*scale);door.Material=Enum.Material.Metal;door.Color=Color3.fromRGB(45,38,28)
'''
for c in json.loads((R/'colliders.json').read_text()):
 x,y,z=c['position'];sx,sy,sz=c['size'];sx,sy,sz=(sx,sy,sz) if c.get('roblox') else (sx,sz,sy)
 code+=f"do local p=part('Colisao_{c['name']}',pos({x},{y},{z}),Vector3.new({sx},{sy},{sz})*scale);p.CanCollide=true end\n"
code+='''
local smoke=Instance.new('ParticleEmitter');smoke.Name='Neblina';smoke.Texture='rbxasset://textures/particles/smoke_main.dds';smoke.Rate=0;smoke.Lifetime=NumberRange.new(2,4);smoke.Speed=NumberRange.new(.25,.6);smoke.SpreadAngle=Vector2.new(70,70);smoke.Color=ColorSequence.new(Color3.fromRGB(167,175,155));smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,5)});smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.85),NumberSequenceKeypoint.new(1,1)});smoke.Parent=model.Palavras
for _,p in ipairs({{-6,-4,1.7},{6,-4,1.7},{-6,4,1.7},{6,4,1.7},{0,1,8},{0,6,8}}) do
 local a=part('LuzLocal',pos(p[1],p[2],p[3]),Vector3.new(.1,.1,.1));local light=Instance.new('PointLight');light.Color=Color3.fromRGB(255,193,112);light.Range=38;light.Brightness=1.4;light.Shadows=true;light.Parent=a
end
local spawn=Instance.new('SpawnLocation');spawn.Name='InicioDemo';spawn.Anchored=true;spawn.CanCollide=false;spawn.Transparency=1;spawn.Neutral=true;spawn.Duration=0;spawn.Size=Vector3.new(4,.2,4);spawn.Position=pos(0,-7.3,.1);spawn.Enabled=false;spawn.Parent=model
for _,name in ipairs({'AmbienteAudio','CorrentesAudio','SentencaAudio'}) do local s=Instance.new('Sound');s.Name=name;s.Volume=name=='AmbienteAudio' and .22 or .5;s.Looped=name=='AmbienteAudio';s.RollOffMaxDistance=110;s.SoundId='';s.Parent=model.Palavras end
-- Enable InicioDemo only in an isolated test place, avoiding changes to your live spawn system.
local rs=game:GetService('ReplicatedStorage');assert(not rs:FindFirstChild('TribunalNetwork'),'TribunalNetwork already exists')
local net=Instance.new('Folder');net.Name='TribunalNetwork';net.Parent=rs
local remote=Instance.new('RemoteEvent');remote.Name='Choice';remote.Parent=net
local folder=Instance.new('Folder');folder.Name='Tribunal';folder.Parent=game:GetService('ServerScriptService')
'''
for cls,name,source,parent in [('ModuleScript','JusticeService',service,'folder'),('Script','JusticeBootstrap',bootstrap,'folder'),('LocalScript','JusticeEffects',client,"game:GetService('StarterPlayer').StarterPlayerScripts")]:
 code+=f"do local s=Instance.new('{cls}');s.Name='{name}';s.Source={quote(source)};s.Parent={parent} end\n"
code+="print('Tribunal instalado. Para teste isolado, ative InicioDemo e pressione Play. Em um mapa existente, leve o personagem ate Entrada. Demo somente no Studio.')\n"
(R/'Instalar_Tribunal.lua').write_text(code,encoding='utf-8')
# A native model containing scripts for users preferring drag-and-drop installation.
import xml.etree.ElementTree as E
root=E.Element('roblox',{'version':'4'});item=E.SubElement(root,'Item',{'class':'Folder','referent':'RBX0'});props=E.SubElement(item,'Properties');E.SubElement(props,'string',{'name':'Name'}).text='Tribunal_Scripts'
for i,(cls,name,source) in enumerate([('ModuleScript','JusticeService',service),('Script','JusticeBootstrap',bootstrap),('LocalScript','JusticeEffects',client)]):
 ob=E.SubElement(item,'Item',{'class':cls,'referent':f'RBX{i+1}'});pr=E.SubElement(ob,'Properties');E.SubElement(pr,'string',{'name':'Name'}).text=name;E.SubElement(pr,'ProtectedString',{'name':'Source'}).text=source
E.ElementTree(root).write(R/'Tribunal_Scripts.rbxmx',encoding='utf-8',xml_declaration=True)
print('INSTALLER_READY')
