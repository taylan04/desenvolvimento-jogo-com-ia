-- Server-only API. The ledger accepts facts exclusively from trusted game services.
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
