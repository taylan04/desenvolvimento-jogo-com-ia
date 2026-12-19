-- Execute in EDIT mode, with the imported Sala_da_Justica GLB Model selected.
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
do local p=part('Colisao_Piso estrutural',pos(0,0,-0.22),Vector3.new(18,0.4,17)*scale);p.CanCollide=true end
do local p=part('Colisao_Parede lateral',pos(-9,0,5.7),Vector3.new(0.35,11.4,17)*scale);p.CanCollide=true end
do local p=part('Colisao_Parede lateral',pos(9,0,5.7),Vector3.new(0.35,11.4,17)*scale);p.CanCollide=true end
do local p=part('Colisao_Parede do tribunal',pos(0,8.5,5.7),Vector3.new(18,11.4,0.35)*scale);p.CanCollide=true end
do local p=part('Colisao_Parede de entrada',pos(-5.6,-8.5,5.7),Vector3.new(6.8,11.4,0.35)*scale);p.CanCollide=true end
do local p=part('Colisao_Parede de entrada',pos(5.6,-8.5,5.7),Vector3.new(6.8,11.4,0.35)*scale);p.CanCollide=true end
do local p=part('Colisao_Verga da entrada',pos(0,-8.5,8.4),Vector3.new(4.4,6,0.35)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(-7.5,-6,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(-7.5,-6,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(7.5,-6,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(7.5,-6,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(-7.5,-1,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(-7.5,-1,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(7.5,-1,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(7.5,-1,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(-7.5,4,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(-7.5,4,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(7.5,4,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(7.5,4,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(-7.5,7,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(-7.5,7,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Plinto',pos(7.5,7,0.25),Vector3.new(1.55,0.5,1.55)*scale);p.CanCollide=true end
do local p=part('Colisao_Coluna',pos(7.5,7,4.8),Vector3.new(1,9.6,1)*scale);p.CanCollide=true end
do local p=part('Colisao_Dais',pos(0,3.4,0.4),Vector3.new(4.4,0.8,4.4)*scale);p.CanCollide=true end
do local p=part('Colisao_Pedestal',pos(-3,-0.6,0.65),Vector3.new(0.9,1.3,0.9)*scale);p.CanCollide=true end
do local p=part('Colisao_Pedestal',pos(3,-0.6,0.65),Vector3.new(0.9,1.3,0.9)*scale);p.CanCollide=true end
do local p=part('Colisao_Pedestal',pos(0,-5.2,0.65),Vector3.new(0.9,1.3,0.9)*scale);p.CanCollide=true end
do local p=part('Colisao_Teto lateral',pos(-6,0,11.4),Vector3.new(6,0.25,17)*scale);p.CanCollide=true end
do local p=part('Colisao_Teto lateral',pos(6,0,11.4),Vector3.new(6,0.25,17)*scale);p.CanCollide=true end
do local p=part('Colisao_Teto transversal',pos(0,-6,11.4),Vector3.new(6,0.25,5)*scale);p.CanCollide=true end
do local p=part('Colisao_Teto transversal',pos(0,6,11.4),Vector3.new(6,0.25,5)*scale);p.CanCollide=true end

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
do local s=Instance.new('ModuleScript');s.Name='JusticeService';s.Source=[=[-- Server-only API. The ledger accepts facts exclusively from trusted game services.
local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local Service = {}
local room = workspace:WaitForChild('TribunalJustica')
local net = ReplicatedStorage:WaitForChild('TribunalNetwork')
local ledger, active = {}, nil
local recognized = {SavedAlly='Você socorreu um companheiro.', SharedHeal='Você ofereceu sua cura a um companheiro.', SharedBurden='Você aceitou dividir um fardo.'}
local function humanoid(p)
 return p.Character and p.Character:FindFirstChildOfClass('Humanoid')
end
local function alive(p)
 local h=humanoid(p);return p.Parent==Players and h and h.Health>0 and p.Character:FindFirstChild('HumanoidRootPart')
end
function Service.StartMatch(id, members)
 assert(type(id)=='string' and #id>0 and #id<=120,'Invalid match ID')
 assert(not ledger[id],'Match already exists')
 local m={members={},events={},seen={}}
 for _,p in ipairs(members) do if p.Parent==Players then m.members[p.UserId]=true;m.events[p.UserId]={} end end
 ledger[id]=m
end
function Service.RecordAction(id, eventId, kind, actor, target)
 local m=ledger[id]
 if not m or not recognized[kind] or type(eventId)~='string' or #eventId>160 or m.seen[eventId] then return false end
 if not actor or not target or actor==target or not m.members[actor.UserId] or not m.members[target.UserId] then return false end
 if #m.events[actor.UserId]>=100 then return false end
 m.seen[eventId]=true;table.insert(m.events[actor.UserId],{kind=kind,target=target.UserId});return true
end
function Service.EndMatch(id)
 if active and active.id==id then active.cancelled=true end
 ledger[id]=nil
end
local function message(s,text,phase)
 if active~=s then return end
 room:SetAttribute('Line',text);room:SetAttribute('Phase',phase or 'Evidence');room:SetAttribute('Revision',(room:GetAttribute('Revision') or 0)+1)
end
local function waitFor(s,seconds,predicate)
 local deadline=os.clock()+seconds
 repeat
  if active~=s or s.cancelled or not alive(s.subject) then return false end
  if predicate and predicate() then return true end
  task.wait(.1)
 until os.clock()>=deadline
 return not s.cancelled
end
local function heal(p,n)
 local h=humanoid(p);if h and h.Health>0 then h.Health=math.min(h.MaxHealth,h.Health+n) end
end
local function cost(p,n)
 local h=humanoid(p);if h and h.Health>0 then h.Health=math.max(1,h.Health-n) end
end
local function cleanup(s)
 room:SetAttribute('Phase','Idle');room:SetAttribute('Line','');room:SetAttribute('Subject',0);room:SetAttribute('HeadTilt',0)
 room:SetAttribute('Balance',0)
 for _,p in ipairs(s.members) do
  if p.Parent==Players then
   p:SetAttribute('InJusticeTrial',false)
   if alive(p) and s.returns[p] then p.Character:PivotTo(s.returns[p]) end
   if s.demo and s.health[p] and alive(p) and p.Character==s.characters[p] then humanoid(p).Health=math.min(humanoid(p).MaxHealth,s.health[p]) end
  end
 end
 for _,dummy in ipairs(s.dummies) do dummy:Destroy() end
 local door=room:FindFirstChild('PortaEvento');if door then door.CanCollide=false;door.Transparency=1 end
 if active==s then active=nil end
 s.done:Fire(s.result or 'cancelled');task.delay(2,function() s.done:Destroy() end)
end
function Service.Begin(id,members,subject,caseId,demo)
 if active then return false,'busy' end
 local m=ledger[id]
 if not m or not subject or not m.members[subject.UserId] or not alive(subject) then return false,'invalid_subject' end
 if demo and not RunService:IsStudio() then return false,'demo_studio_only' end
 local seen,valid={},{}
 for _,p in ipairs(members) do
  if alive(p) and m.members[p.UserId] and not seen[p] then seen[p]=true;table.insert(valid,p) end
 end
 if not seen[subject] then return false,'subject_not_in_group' end
 local s={id=id,members=valid,subject=subject,case=math.clamp(math.floor(tonumber(caseId) or 1),1,3),demo=demo,returns={},health={},characters={},dummies={},done=Instance.new('BindableEvent')}
 active=s
 for i,p in ipairs(valid) do
  s.returns[p]=p.Character:GetPivot();s.characters[p]=p.Character;p:SetAttribute('InJusticeTrial',true)
  if demo then s.health[p]=humanoid(p).Health;humanoid(p).Health=math.min(55,humanoid(p).MaxHealth) end
  local marker=p==subject and room.Julgado or room['Observador'..tostring((i-1)%6+1)]
  p.Character:PivotTo(marker.CFrame+Vector3.new(0,3,0))
 end
 if demo and #valid==1 then
  for i=1,2 do
   local char=subject.Character;local archivable=char.Archivable;char.Archivable=true;local clone=char:Clone();char.Archivable=archivable
   clone.Name='TestemunhaDemo'..i
   for _,ob in ipairs(clone:GetDescendants()) do
    if ob:IsA('LuaSourceContainer') or ob:IsA('Tool') then ob:Destroy()
    elseif ob:IsA('BasePart') then ob.CanCollide=false;ob.CanTouch=false end
   end
   clone.HumanoidRootPart.Anchored=true;clone.Parent=room;clone:PivotTo(room['Observador'..i].CFrame+Vector3.new(0,3,0));local h=clone:FindFirstChildOfClass('Humanoid');h.DisplayName='Companheiro simulado';h.Health=55;table.insert(s.dummies,clone)
  end
 end
 local door=room.PortaEvento;door.Transparency=.05;door.CanCollide=true
 room:SetAttribute('Subject',subject.UserId);room:SetAttribute('Case',s.case);room:SetAttribute('Demo',demo==true)
 task.spawn(function()
  local ok,err=xpcall(function()
   message(s,(demo and 'SIMULAÇÃO • ' or '')..'O TRIBUNAL DESPERTA','Arrival')
   if not waitFor(s,4) then return end
   local events=m.events[subject.UserId];local event=events and events[#events]
   local evidence=demo and 'Nesta demonstração, você ofereceu cura a um companheiro.' or (event and recognized[event.kind] or 'Ainda não há ações suficientes para um julgamento.')
   message(s,evidence,'Evidence');room:SetAttribute('HeadTilt',1)
   room:SetAttribute('Balance',(demo or event) and 1 or 0)
   if not waitFor(s,6) then return end
   local questions={'A misericórdia será sua ou dos seus companheiros?','Aceita carregar um fardo que alguém poderá dividir?','Prefere receber alívio agora ou oferecê-lo ao grupo?'}
   message(s,questions[s.case],'Choice')
   if not waitFor(s,30,function() return s.choice~=nil end) then return end
   if not s.choice or s.choice=='Compartilhar' then s.result='declined';message(s,'A Justiça reconhece também o direito de recusar.','Verdict')
   elseif s.case==2 then
    message(s,'Quem aceita dividir este fardo? Aproximem-se da oferta.','Volunteer')
    if demo and #s.dummies>0 then task.delay(4,function() if active==s and not s.volunteer then s.demoVolunteer=s.dummies[1] end end) end
    if not waitFor(s,8,function() return s.volunteer~=nil or s.demoVolunteer~=nil end) then return end
    if s.volunteer and not alive(s.volunteer) then s.volunteer=nil end
    local shared=s.volunteer or s.demoVolunteer
    cost(subject,shared and 5 or 10)
    if s.volunteer then
     cost(s.volunteer,5);Service.RecordAction(id,'burden:'..tostring(os.clock()),'SharedBurden',s.volunteer,subject)
    end
    if s.demoVolunteer then local h=s.demoVolunteer:FindFirstChildOfClass('Humanoid');if h then h.Health=math.max(1,h.Health-5) end end
    s.result=shared and 'burden_shared' or 'burden_accepted';message(s,shared and 'O peso foi dividido por livre escolha.' or 'Você aceitou carregar o próprio fardo.','Verdict')
   elseif s.choice=='Receber' then
    heal(subject,s.case==3 and 15 or 30);s.result='self_heal';message(s,'Que o alívio acompanhe seus próximos passos.','Verdict')
   else
    for _,p in ipairs(s.members) do if p~=subject then heal(p,s.case==3 and 12 or 20) end end
    if demo then for _,o in ipairs(s.dummies) do local h=o:FindFirstChildOfClass('Humanoid');if h then h.Health=math.min(h.MaxHealth,h.Health+(s.case==3 and 12 or 20)) end end end
    s.result='group_heal';message(s,'Sua escolha trouxe alívio aos companheiros.','Verdict')
   end
   room:SetAttribute('Pulse',(room:GetAttribute('Pulse') or 0)+1)
   waitFor(s,6)
  end,debug.traceback)
  if not ok then warn('Tribunal: '..tostring(err)) end
  cleanup(s)
 end)
 return true,s.done.Event
end
net.Choice.OnServerEvent:Connect(function(p,choice)
 local s=active;if not s or s.cancelled or not alive(p) or type(choice)~='string' then return end
 local belongs=false;for _,member in ipairs(s.members) do if member==p then belongs=true end end;if not belongs then return end
 local pedestal=room:FindFirstChild(choice);if not pedestal or not table.find({'Receber','Oferecer','Compartilhar'},choice) then return end
 if (p.Character.HumanoidRootPart.Position-pedestal.Position).Magnitude>13 then return end
 local phase=room:GetAttribute('Phase')
 if phase=='Volunteer' and choice=='Oferecer' and p~=s.subject and not s.volunteer then s.volunteer=p;return end
 if phase~='Choice' or p~=s.subject or s.choice then return end
 if s.case==2 and choice=='Oferecer' then return end
 if choice=='Oferecer' and #s.members<2 and not s.demo then return end
 s.choice=choice
end)
Players.PlayerRemoving:Connect(function(p) if active and active.subject==p then active.cancelled=true end end)
return Service
]=];s.Parent=folder end
do local s=Instance.new('Script');s.Name='JusticeBootstrap';s.Source=[=[local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local Service=require(script.Parent.JusticeService)
local room=workspace:WaitForChild('TribunalJustica')
-- Production calls Service.StartMatch / RecordAction / Begin from server services.
-- No synthetic history is ever inserted into a production match.
if RunService:IsStudio() and room:GetAttribute('DemoEnabled') then
 local count,last=0,-math.huge
 task.spawn(function()
  while room.Parent do
   task.wait(.5)
   if room:GetAttribute('Phase')=='Idle' and os.clock()-last>45 then
    local group,subject={},nil
    for _,p in ipairs(Players:GetPlayers()) do
     local root=p.Character and p.Character:FindFirstChild('HumanoidRootPart')
     if root and (root.Position-room.Entrada.Position).Magnitude<22 then subject=subject or p;table.insert(group,p) end
    end
    if subject then
     count+=1;last=os.clock();local id='demo:'..count;Service.StartMatch(id,group)
     local ok,done=Service.Begin(id,group,subject,(count-1)%3+1,true)
     if ok then done:Once(function() Service.EndMatch(id) end) else Service.EndMatch(id) end
    end
   end
  end
 end)
end
]=];s.Parent=folder end
do local s=Instance.new('LocalScript');s.Name='JusticeEffects';s.Source=[=[local Players=game:GetService('Players')
local TweenService=game:GetService('TweenService')
local UIS=game:GetService('UserInputService')
local RunService=game:GetService('RunService')
local player=Players.LocalPlayer
local room=workspace:WaitForChild('TribunalJustica')
local net=game:GetService('ReplicatedStorage'):WaitForChild('TribunalNetwork')
local function label(part,name,size)
 local gui=Instance.new('BillboardGui');gui.Name=name;gui.Adornee=part;gui.Size=size;gui.AlwaysOnTop=false;gui.MaxDistance=120;gui.ResetOnSpawn=false;gui.Parent=player:WaitForChild('PlayerGui')
 local t=Instance.new('TextButton');t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.TextColor3=Color3.fromRGB(224,210,168);t.TextStrokeColor3=Color3.fromRGB(18,27,30);t.TextStrokeTransparency=.6;t.Font=Enum.Font.Garamond;t.TextScaled=true;t.TextWrapped=true;t.AutoButtonColor=false;t.Parent=gui;return gui,t
end
local gui,text=label(room.Palavras,'VozDaJustica',UDim2.fromScale(25,5));text.Text='';text.TextTransparency=1
local generation=0
local function sound(name)
 local s=room:FindFirstChild(name,true);if s and s:IsA('Sound') and s.SoundId~='' then s:Play() end
end
local function show()
 generation+=1;local token=generation
 local line=room:GetAttribute('Line') or ''
 task.spawn(function()
  TweenService:Create(text,TweenInfo.new(.45),{TextTransparency=1}):Play();task.wait(.46);if token~=generation then return end;text.Text=''
  if line=='' then return end
  room.Palavras.Neblina:Emit(18);sound('CorrentesAudio')
  local boundaries={};for pos in utf8.codes(line) do table.insert(boundaries,pos) end;table.insert(boundaries,#line+1)
  TweenService:Create(text,TweenInfo.new(.8),{TextTransparency=0}):Play()
  for i=1,#boundaries-1 do if token~=generation then return end;text.Text=line:sub(1,boundaries[i+1]-1);task.wait(.028) end
 end)
end
room:GetAttributeChangedSignal('Revision'):Connect(show);show()
local actions={}
for _,name in ipairs({'Receber','Oferecer','Compartilhar'}) do
 local g,t=label(room[name],'Escolha_'..name,UDim2.fromScale(7,2.8));actions[name]={gui=g,text=t}
 t.Activated:Connect(function() net.Choice:FireServer(name) end)
end
local function titles()
 local phase=room:GetAttribute('Phase');local case=room:GetAttribute('Case');local subject=room:GetAttribute('Subject')==player.UserId
 local labels=case==2 and {Receber='ACEITAR O FARDO\n10 de vida • nunca fatal',Oferecer='DIVIDIR O FARDO\n5 de vida por pessoa',Compartilhar='RECUSAR\nSem penalidade'} or {Receber='RECEBER MISERICÓRDIA\nRecuperar sua vida',Oferecer='OFERECER MISERICÓRDIA\nCurar os companheiros',Compartilhar='RECUSAR A DÁDIVA\nSem penalidade'}
 for name,v in pairs(actions) do
  v.gui.Enabled=(phase=='Choice' and subject and (case~=2 or name~='Oferecer')) or (phase=='Volunteer' and not subject and name=='Oferecer' and player:GetAttribute('InJusticeTrial')==true)
  v.text.Text=labels[name]..'\n[E / X / tocar]'
 end
end
for _,a in ipairs({'Phase','Case','Subject'}) do room:GetAttributeChangedSignal(a):Connect(titles) end;titles()
UIS.InputBegan:Connect(function(input,processed)
 if processed or (input.KeyCode~=Enum.KeyCode.E and input.KeyCode~=Enum.KeyCode.ButtonX) then return end
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart');if not root then return end
 local selected,dist=nil,13
 for name,v in pairs(actions) do local d=(root.Position-room[name].Position).Magnitude;if v.gui.Enabled and d<dist then selected=name;dist=d end end
 if selected then net.Choice:FireServer(selected) end
end)
local original={};for _,o in ipairs(room:GetDescendants()) do if o:IsA('BasePart') and (o.Name:find('Estatua_Cabeca',1,true) or o.Name:find('Estatua_Cabelo',1,true) or o.Name:find('Estatua_Venda',1,true)) then original[o]=o.CFrame end end
local angle=Instance.new('NumberValue');local pivot=room.Pescoco.CFrame
angle.Changed:Connect(function(value) for part,cf in pairs(original) do if part.Parent then part.CFrame=pivot*CFrame.Angles(math.rad(value),0,0)*pivot:ToObjectSpace(cf) end end end)
room:GetAttributeChangedSignal('HeadTilt'):Connect(function() TweenService:Create(angle,TweenInfo.new(2.5,Enum.EasingStyle.Sine),{Value=(room:GetAttribute('HeadTilt') or 0)*7}):Play() end)
local balance={};for _,o in ipairs(room:GetDescendants()) do if o:IsA('BasePart') and (o.Name:find('Estatua_Balanca',1,true) or o.Name:find('Estatua_Pratos',1,true) or o.Name:find('Estatua_Correntes',1,true)) then balance[o]=o.CFrame end end
local tilt=Instance.new('NumberValue');local bp=room.BalancaPivo.CFrame
tilt.Changed:Connect(function(v) for o,cf in pairs(balance) do if o.Parent then o.CFrame=bp*CFrame.Angles(0,0,math.rad(v))*bp:ToObjectSpace(cf) end end end)
room:GetAttributeChangedSignal('Balance'):Connect(function() TweenService:Create(tilt,TweenInfo.new(2,Enum.EasingStyle.Sine),{Value=(room:GetAttribute('Balance') or 0)*3}):Play() end)
local lights={};for _,o in ipairs(room:GetDescendants()) do if o:IsA('PointLight') then lights[o]=o.Brightness end end
room:GetAttributeChangedSignal('Phase'):Connect(function()
 local phase=room:GetAttribute('Phase')
 for o,b in pairs(lights) do TweenService:Create(o,TweenInfo.new(1.5),{Brightness=b*(phase=='Arrival' and .25 or 1)}):Play() end
end)
room:GetAttributeChangedSignal('Pulse'):Connect(function()
 room.Palavras.Neblina:Emit(30)
 sound('SentencaAudio')
 for _,o in ipairs(room:GetDescendants()) do if o:IsA('PointLight') then local b=o.Brightness;o.Brightness=b*2;TweenService:Create(o,TweenInfo.new(1.2),{Brightness=b}):Play() end end
end)
local tick=0
RunService.Heartbeat:Connect(function(dt)
 tick+=dt;if tick<.2 then return end;tick=0
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart');local near=root and (root.Position-room.Julgado.Position).Magnitude<100
 gui.Enabled=near and room:GetAttribute('Phase')~='Idle'
 local ambient=room:FindFirstChild('AmbienteAudio',true)
 if ambient and ambient.SoundId~='' then
  if near and not ambient.IsPlaying then ambient:Play() elseif not near and ambient.IsPlaying then ambient:Stop() end
 end
end)
]=];s.Parent=game:GetService('StarterPlayer').StarterPlayerScripts end
print('Tribunal instalado. Para teste isolado, ative InicioDemo e pressione Play. Em um mapa existente, leve o personagem ate Entrada. Demo somente no Studio.')
