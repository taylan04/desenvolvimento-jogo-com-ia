--[[
INVOKYR - Script 24: HUSBAND v2 (andar furtivo, IA nova, passos e risada novos)
==============================================================================
Rode na BARRA DE COMANDOS (View > Command Bar) com o jogo PARADO.
Pode rodar de novo quantas vezes quiser: nao duplica nada.

O que faz:
  1. Guarda o Husband atual em ServerStorage > Invokyr_Backup > Husband_antes_v2_<data>
     (so na primeira vez; rodar de novo nao enche o backup).
  2. Troca o codigo de ServerScriptService > Husband e de StarterPlayerScripts > HusbandVisual.
     As malhas do Husband (os StringValues dentro do HusbandVisual) NAO sao tocadas.
  3. Cria os atributos SomVoz e SomCorpo no HusbandVisual. E ali que entram os IDs dos sons.

Sons: envie Husband_Voz.ogg e Husband_Corpo.ogg pelo Asset Manager (ou create.roblox.com).
Cole os IDs abaixo e rode de novo, OU cole direto nos atributos do HusbandVisual (Properties).
Enquanto os IDs estiverem vazios, o Husband usa os sons antigos de reserva.
]]
local ID_VOZ = ""    -- ex.: "123456789012345"  (Husband_Voz.ogg: as tres risadas)
local ID_CORPO = ""  -- ex.: "123456789012345"  (Husband_Corpo.ogg: passos, fungada, ferrolho e tiro)

local RunService = game:GetService("RunService")
if RunService:IsRunning() then error("Pare o Play antes de rodar este script (no Play nada fica salvo).") end
local ServerStorage = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local servidor = SSS:FindFirstChild("Husband")
local visual = SPS:FindFirstChild("HusbandVisual")
assert(servidor and servidor:IsA("Script"), "Nao achei ServerScriptService > Husband. Nada foi mudado.")
assert(visual and visual:IsA("LocalScript"), "Nao achei StarterPlayerScripts > HusbandVisual. Nada foi mudado.")
assert(visual:FindFirstChild("Torso") and visual:FindFirstChild("Head2"), "O HusbandVisual esta sem as malhas (StringValues). Nada foi mudado.")

local NOVO_SERVIDOR = [======[
-- Invokyr - Husband / servidor (v2: cacador furtivo)
-- O Husband anda agachado e devagar pela mansao, parando para escutar e olhar.
-- Ele tem dois sentidos:
--   AUDICAO: passos (correr faz muito barulho, agachado quase nada), quedas e interacoes (tecla E).
--            Quanto mais longe e mais abafado (parede no meio), menos exato ele sabe de onde veio.
--   VISAO:   cone a frente dele. No escuro so enxerga de perto; com a lanterna acesa ve de longe,
--            e se o feixe da lanterna bater na cara dele, ele percebe na hora.
-- Cada jogador tem um ALERTA de 0 a 1. O comportamento segue o alerta do jogador em foco:
--   Patrulhar / Vigiar -> Escutar (desconfia) -> Investigar -> Procurar -> Perseguir -> Mirar -> Recarregar
-- O visual, os passos e a voz ficam no HusbandVisual (cliente). Aqui so decide e move.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Paths=game:GetService("PathfindingService")
local Collection=game:GetService("CollectionService")
local RS=game:GetService("ReplicatedStorage"):WaitForChild("Invokyr")
local mansion=workspace:WaitForChild("Invokyr"):WaitForChild("Mansao")
local room=mansion:WaitForChild("Salas"):WaitForChild("SalaPrincipal")
local board=room:WaitForChild("Tabuleiro")

-- ------------------------------------------------------------ ajustes
local CFG={
 VEL_PATRULHA=2.6,      -- studs/s andando agachado, procurando (o jogador anda a 8)
 VEL_INVESTIGAR=3.4,    -- indo ver um barulho
 VEL_PERSEGUIR=4.9,     -- quando tem certeza de onde o jogador esta
 ACELERACAO=3.2,
 DANO=32,
 ALCANCE_TIRO=34,
 TEMPO_MIRA=1.05,       -- tempo entre levantar a arma e atirar (o jogador ouve o ferrolho e pode fugir)
 TEMPO_ENTRE_TIROS=4.5,
 ALTURA_OLHOS=4.6,
 VISAO_ANGULO=58,       -- metade do cone de visao, em graus
 VISAO_LANTERNA=70,     -- alcance da visao com a lanterna do jogador acesa
 VISAO_ESCURO=15,       -- alcance no escuro
 VISAO_PERTO=5.5,       -- percebe quem esta colado nele mesmo meio de lado
 OUVIR_CORRENDO=55,
 OUVIR_ANDANDO=20,
 OUVIR_AGACHADO=5,
 OUVIR_QUEDA=30,
 OUVIR_INTERACAO=26,
 ESQUECER=.045,         -- quanto do alerta some por segundo sem novas pistas
 INICIO_ATRASO=4,       -- segundos ate ele comecar a andar quando a exploracao abre
}

local net=RS:FindFirstChild("HusbandEvento")
if not net then
 net=Instance.new("RemoteEvent")
 net.Name="HusbandEvento"
 net.Parent=RS
end
local V=Vector3.new
local up=Vector3.yAxis
local function flat(x) return V(x.X,0,x.Z) end
local rng=Random.new()
local live,testing,epoch=nil,false,0
local rp=RaycastParams.new()
rp.RespectCanCollide=true
local function filter()
 local ignore={}
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ignore,p.Character) end end
 rp.FilterDescendantsInstances=ignore
end
local loaded={}
local crouched={}
local function human(p)
 if not p or not loaded[p] then return end
 local c=p.Character
 local h=c and c:FindFirstChildOfClass("Humanoid")
 local r=c and c:FindFirstChild("HumanoidRootPart")
 if h and h.Health>0 and r then return r,h end
end
local function floor(pos)
 local hit=workspace:Raycast(pos+up*2.4,-up*8,rp)
 if hit and hit.Normal.Y>.66 then return hit.Position end
end
local function clear(a,b)
 return not workspace:Raycast(a,b-a,rp)
end
local function stop()
 epoch=epoch+1
 if live then live.root:Destroy() end
 live=nil
 testing=false
end

-- ------------------------------------------------------------ pontos de patrulha
-- Corredores da mansao gerada + o meio das salas comuns (desafios ficam de fora).
local function patrolPoints()
 local list={}
 local world=mansion:FindFirstChild("Gerada")
 local folder=world and world:FindFirstChild("Corredores")
 if folder then
  for _,c in ipairs(folder:GetChildren()) do
   if c:IsA("Model") then table.insert(list,c:GetPivot().Position) end
  end
 end
 local salas=world and world:FindFirstChild("Salas")
 if salas then
  for _,m in ipairs(salas:GetChildren()) do
   if m:IsA("Model") and m:GetAttribute("Tipo")~="Desafio" then
    local base=m:GetPivot().Position
    for _,off in ipairs({V(0,0,0),V(5,0,4),V(-5,0,-4)}) do
     local q=floor(base+off)
     if q and math.abs(q.Y-base.Y)<1 then table.insert(list,q) end
    end
   end
  end
 end
 return list
end

-- Lugares para revistar perto de onde ele acha que o jogador esta: esconderijos e corredores.
local function searchSpots(s,center)
 local spots={}
 for _,part in ipairs(Collection:GetTagged("Invokyr_Esconderijo")) do
  if part:IsA("BasePart") and part:IsDescendantOf(mansion) then
   local d=flat(part.Position-center).Magnitude
   if d<22 and d>2 then
    local toward=flat(center-part.Position)
    local q=floor(part.Position+(toward.Magnitude>.1 and toward.Unit*3 or V()) )
    if q then table.insert(spots,q) end
   end
  end
 end
 for _,pt in ipairs(s.points) do
  local d=flat(pt-center).Magnitude
  if d<18 and d>4 then table.insert(spots,pt) end
 end
 for i=#spots,2,-1 do
  local j=rng:NextInteger(1,i)
  spots[i],spots[j]=spots[j],spots[i]
 end
 local pick={}
 for i=1,math.min(3,#spots) do pick[i]=spots[i] end
 return pick
end

-- ------------------------------------------------------------ criar / remover
local function start(tester,look)
 filter()
 local points=patrolPoints()
 local center=board.TAB_Caixa.Position
 local player=tester and human(tester)
 local pos
 if tester then
  if not player then return false,"Aguarde o personagem aparecer." end
  local forward=flat(player.CFrame.LookVector)
  if typeof(look)=="Vector3" and math.abs(look.Magnitude-1)<.01 and flat(look).Magnitude>.1 then forward=flat(look) end
  if forward.Magnitude<.01 then forward=V(0,0,-1) end
  forward=forward.Unit
  local eyes=player.Position+up*1.1
  for _,angle in ipairs({0,20,-20,40,-40,65,-65,90,-90,120,-120,150,-150,180}) do
   local dir=CFrame.Angles(0,math.rad(angle),0):VectorToWorldSpace(forward)
   for _,dist in ipairs({10,8,6}) do
    local q=floor(player.Position-up*2+dir*dist)
    if q and math.abs(q.Y+3-player.Position.Y)<1.8 and clear(eyes,q+up*4)
       and clear(q+up*.2,q+up*6.55) and clear(q+up*2-dir:Cross(up)*.8,q+up*2+dir:Cross(up)*.8) then
     pos=q
     break
    end
   end
   if pos then break end
  end
  if not pos then return false,"Sem espaco. Afaste-se da parede e tente H." end
 end
 if not pos then
  local near={}
  for _,pt in ipairs(points) do
   local d=(pt-center).Magnitude
   if d>22 and d<52 then table.insert(near,pt) end
  end
  local list=#near>0 and near or points
  if #list>0 then pos=floor(list[rng:NextInteger(1,#list)]) end
 end
 pos=pos or floor(room.Colisao.COL_Mesa.Position+V(8,-1,0))
 if not pos then warn("Husband: sem piso") return end
 stop()
 local root=Instance.new("Part")
 root.Name="Husband"
 root.Size=V(1,1,1)
 root.Anchored=true
 root.CanCollide=false
 root.CanTouch=false
 root.CanQuery=false
 root.Transparency=1
 root.CastShadow=false
 -- no teste ele aparece de COSTAS para voce, sem saber que voce esta ali
 local face=player and flat(pos-player.Position) or V(0,0,-1)
 if face.Magnitude<.01 then face=V(0,0,-1) end
 face=face.Unit
 root.CFrame=CFrame.lookAt(pos,pos+face)
 root:SetAttribute("Estado","Vigiar")
 root:SetAttribute("Postura",1)
 root:SetAttribute("Teste",tester~=nil)
 root.Parent=mansion
 local now=os.clock()
 testing=tester~=nil
 live={root=root,pos=pos,face=face,velocity=0,step=0,points=points,visited={},
  path={},index=1,nextPath=0,busy=false,goal=nil,destination=nil,
  alert={},seen={},sees={},last={},lands={},lastNoise={},lastStim={},
  target=nil,known=nil,knownAt=0,state="Vigiar",stateUntil=now+(tester and 2.5 or CFG.INICIO_ATRASO),
  arrive=now+(tester and 1.5 or CFG.INICIO_ATRASO),nextShot=now+2,lastLaugh=now-8,spots={},searchUntil=0,
  think=0,lock=nil,fireAt=0}
 print("[Husband] Criado",tester and "teste" or "rodada",pos)
 return true,pos
end

-- ------------------------------------------------------------ estado
local POSTURA={Patrulhar=1,Vigiar=1,Escutar=1,Investigar=.9,Procurar=1,Perseguir=.55,Mirar=.4,Recarregar=.5}
local function setState(s,name,t,duration)
 if s.state~=name then
  s.state=name
  s.root:SetAttribute("Estado",name)
  s.root:SetAttribute("Postura",POSTURA[name] or 1)
  s.path={}
  s.destination=nil
 end
 s.stateUntil=duration and t+duration or 0
 s.since=t
end
local function look(s,where)
 s.root:SetAttribute("Olhar",where)
end
local function laugh(s,kind,t,chance)
 if t-s.lastLaugh<16 or rng:NextNumber()>(chance or 1) then return end
 s.lastLaugh=t
 net:FireAllClients("riso",kind,s.root)
end

-- ------------------------------------------------------------ sentidos
local function bump(s,p,amount,where,t,seen)
 local a=math.min(1,(s.alert[p] or 0)+amount)
 s.alert[p]=a
 s.lastStim[p]=t
 if seen then s.seen[p]=t end
 if not s.target or s.target==p or a>(s.alert[s.target] or 0)+.15 then
  s.target=p
  s.known=where
  s.knownAt=t
 end
end

local function hear(s,p,where,range,t)
 if t<s.arrive then return end
 local delta=where-s.pos
 local dist=delta.Magnitude
 if dist>range or math.abs(delta.Y)>13 then return end
 local blocked=not clear(s.pos+up*CFG.ALTURA_OLHOS,where)
 if blocked then
  range=range*.5
  if dist>range then return end
 end
 local strength=1-dist/range
 -- ele so sabe mais ou menos de onde veio: erro cresce com a distancia e com a parede
 local err=dist*(blocked and .22 or .12)
 local guess=where+V(rng:NextNumber(-err,err),0,rng:NextNumber(-err,err))
 bump(s,p,.08+.4*strength^1.5,guess,t,false)
end

local function see(s,p,r,speed,t,dt)
 local eye=s.pos+up*CFG.ALTURA_OLHOS
 local to=r.Position-eye
 local dist=to.Magnitude
 if dist<.1 then return end
 local dir=to/dist
 local horizontal=flat(dir)
 local dot=horizontal.Magnitude>.01 and horizontal.Unit:Dot(s.face) or 1
 local char=r.Parent
 local lit=char:GetAttribute("LanternaLigada")==true
 local range=lit and CFG.VISAO_LANTERNA or CFG.VISAO_ESCURO
 if crouched[p] then range=range*(lit and .85 or .6) end
 local inCone=dot>=math.cos(math.rad(CFG.VISAO_ANGULO))
 local felt=dist<CFG.VISAO_PERTO and dot>-.2
 local beam=false
 if lit then
  local aim=char:GetAttribute("LanternaMira")
  if typeof(aim)=="Vector3" and aim.Magnitude>.5 then
   beam=aim.Unit:Dot(-dir)>.93 and dist<CFG.VISAO_LANTERNA
  end
 end
 if not (inCone or felt or beam) or (dist>range and not beam) then s.sees[p]=nil return end
 if not (clear(eye,r.Position+up*1.4) or clear(eye,r.Position)) then s.sees[p]=nil return end
 s.sees[p]=t
 local close=1-math.clamp(dist/range,0,1)
 local rate=(.45+2.6*close*close)*(inCone and 1 or .6)
 if beam then rate=rate*1.8+.6 end
 if speed>1 then rate=rate*1.3 end
 if dist<CFG.VISAO_PERTO and (inCone or felt) then rate=99 end
 bump(s,p,rate*dt,r.Position,t,true)
end

local function sense(s,t,dt)
 filter()
 for _,p in ipairs(Players:GetPlayers()) do
  local r,h=human(p)
  if r then
   local point=r.Position
   local ground=h.FloorMaterial~=Enum.Material.Air
   local last=s.last[p]
   local speed=flat(r.AssemblyLinearVelocity).Magnitude
   if last and t>last.time and t-last.time<.4 then
    local displacement=flat(point-last.pos)
    if displacement.Magnitude<4 then speed=math.max(speed,displacement.Magnitude/(t-last.time)) end
   end
   s.last[p]={time=t,pos=point}
   local land=ground and s.lands[p]==false
   s.lands[p]=ground
   if land or (speed>1.1 and ground) then
    local range=land and CFG.OUVIR_QUEDA or (crouched[p] and speed<5.5 and CFG.OUVIR_AGACHADO or (speed>=12 and CFG.OUVIR_CORRENDO or CFG.OUVIR_ANDANDO))
    if land or t>=(s.lastNoise[p] or 0) then
     s.lastNoise[p]=t+.25
     hear(s,p,point,range,t)
    end
   end
   if t>=s.arrive then see(s,p,r,speed,t,dt) end
  else
   s.sees[p]=nil
  end
  -- sem novas pistas, o alerta vai baixando devagar
  if s.alert[p] and t-(s.lastStim[p] or 0)>2.5 then
   s.alert[p]=math.max(0,s.alert[p]-CFG.ESQUECER*dt)
  end
 end
 if s.target and not human(s.target) then
  s.alert[s.target]=nil
  s.target=nil
 end
end

-- ------------------------------------------------------------ andar
local function route(s,goal,now)
 if s.busy or now<s.nextPath then return end
 s.nextPath=now+.6
 s.busy=true
 local from=s.pos
 local stamp=epoch
 task.spawn(function()
  local path=Paths:CreatePath({AgentHeight=6,AgentRadius=1.6,AgentCanJump=false,WaypointSpacing=4})
  local ok=pcall(function() path:ComputeAsync(from+up*2,goal+up*1.5) end)
  if stamp==epoch and s==live and s.goal and (s.goal-goal).Magnitude<10 then
   if ok and path.Status==Enum.PathStatus.Success then
    s.path=path:GetWaypoints()
    s.index=2
    s.destination=goal
   else
    s.failed=(s.failed or 0)+1
   end
  end
  path:Destroy()
  s.busy=false
 end)
end

-- devolve a direcao do passo, ou nil se parado; chegou=true quando alcancou o objetivo
local function walk(s,dt,t,pace)
 local goal=s.goal
 if not goal then return nil,true end
 if flat(goal-s.pos).Magnitude<1.4 and math.abs(goal.Y-s.pos.Y)<3 then
  s.path={}
  s.velocity=0
  return nil,true
 end
 if not s.path[s.index] or not s.destination or (goal-s.destination).Magnitude>3 then route(s,goal,t) end
 local node=s.path[s.index]
 if not node then
  local dir=flat(goal-s.pos)
  if dir.Magnitude<.6 or math.abs(s.pos.Y-goal.Y)>2 then s.velocity=0 return end
  local side=dir.Unit:Cross(up)*1.05
  for k=-1,1 do
   if not clear(s.pos+up*2+side*k,goal+up*2+side*k) then s.velocity=0 return end
  end
  node={Position=goal}
 end
 local diff=flat(node.Position-s.pos)
 if diff.Magnitude<.7 then s.index=s.index+1 return flat(s.face) end
 local dir=diff.Unit
 -- desacelera para virar: ninguem anda de lado olhando para frente
 local turn=math.clamp((s.face:Dot(dir)-.2)/.65,0,1)
 local want=pace*(.25+.75*turn)
 if s.velocity<want then s.velocity=math.min(want,s.velocity+dt*CFG.ACELERACAO)
 else s.velocity=math.max(want,s.velocity-dt*CFG.ACELERACAO*1.6) end
 local step=math.min(diff.Magnitude,s.velocity*dt)
 local q=floor(s.pos+dir*step)
 if not q or math.abs(q.Y-s.pos.Y)>1.1 or not clear(s.pos+up*2.8,s.pos+up*2.8+dir*(step+.48)) then
  s.path={}
  s.velocity=0
  return dir
 end
 s.pos=q
 s.step=s.step+step
 return dir
end

local function pickPatrol(s,t)
 local best,score=nil,-1
 for i,pt in ipairs(s.points) do
  local d=flat(pt-s.pos).Magnitude
  if d>10 and d<70 then
   local age=math.min(1,(t-(s.visited[i] or -999))/60)
   local sc=age*1.5+rng:NextNumber()*.8+(d<40 and .3 or 0)
   if sc>score then best,score=i,sc end
  end
 end
 if not best and #s.points>0 then best=rng:NextInteger(1,#s.points) end
 if testing and #s.points==0 then
  local theta=rng:NextNumber()*6.28
  return floor(s.pos+V(math.cos(theta)*12,0,math.sin(theta)*12))
 end
 if best then
  s.visited[best]=t
  return s.points[best]
 end
end

-- ------------------------------------------------------------ tiro
local function shoot(s,t)
 local origin=s.pos+up*4.35
 local line=s.lock-origin
 local target,nearest=nil,CFG.ALCANCE_TIRO+6
 if line.Magnitude>.01 then
  for _,p in ipairs(Players:GetPlayers()) do
   local r,h=human(p)
   if r then
    local delta=r.Position-origin
    local along=delta:Dot(line.Unit)
    local miss=(delta-line.Unit*along).Magnitude
    if along>0 and along<nearest and miss<1.45+along*.03 and clear(origin,r.Position) then
     target=h
     nearest=along
    end
   end
  end
 end
 net:FireAllClients("tiro",s.lock)
 s.root:SetAttribute("Disparos",(s.root:GetAttribute("Disparos") or 0)+1)
 if target then
  target:TakeDamage(CFG.DANO)
  if target.Health<=0 then
   s.lastLaugh=t-99
   laugh(s,"RisoLongo",t,1)
  else
   laugh(s,"RisoLongo",t,.55)
  end
 end
 if Run:IsStudio() then print("[Husband] Disparo",target and "acertou" or "errou") end
 s.lock=nil
 s.nextShot=t+CFG.TEMPO_ENTRE_TIROS
end

-- ------------------------------------------------------------ cerebro
local function turnToward(s,dir,rate,dt)
 if not dir or dir.Magnitude<.01 then return end
 dir=flat(dir)
 if dir.Magnitude<.01 then return end
 local angle=math.atan2(s.face:Cross(dir.Unit).Y,s.face:Dot(dir.Unit))
 local limit=rate*dt
 s.face=CFrame.Angles(0,math.clamp(angle,-limit,limit),0):VectorToWorldSpace(s.face).Unit
end

local function update(s,dt,t)
 if t>=s.think then
  sense(s,t,math.max(dt,t-(s.lastThink or t)))
  s.lastThink=t
  s.think=t+.1
 end
 if t<s.arrive then
  s.root.CFrame=CFrame.lookAt(s.pos,s.pos+s.face)
  return
 end
 local p=s.target
 local a=p and (s.alert[p] or 0) or 0
 local r=p and human(p)
 local visible=r and s.sees[p] and t-s.sees[p]<.25 and true or false
 if visible and r then s.known=r.Position s.knownAt=t end
 local dir,rate=nil,1.6
 local state=s.state

 if state=="Mirar" then
  if not r or not visible then
   if t-(s.seen[p] or 0)>.45 then
    s.lock=nil
    setState(s,"Perseguir",t)
    s.goal=s.known
   end
  else
   -- acompanha o alvo com atraso; no fim da mira trava e atira
   if t<s.fireAt-.22 then s.lock=s.lock:Lerp(r.Position+up*.6,math.min(1,dt*3.2)) end
   look(s,s.lock)
   dir=flat(s.lock-s.pos)
   rate=3.4
   if t>=s.fireAt then
    shoot(s,t)
    setState(s,"Recarregar",t,1.7)
   end
  end
 elseif state=="Recarregar" then
  if s.known then dir=flat(s.known-s.pos) look(s,s.known) end
  rate=2.2
  if t>=s.stateUntil then
   setState(s,(a>=.75 and "Perseguir") or "Procurar",t)
   s.goal=s.known
   if s.state=="Procurar" then s.spots=searchSpots(s,s.known or s.pos) s.searchUntil=t+rng:NextNumber(10,15) end
  end
 elseif a>=1 and visible and r and (r.Position-s.pos).Magnitude<=CFG.ALCANCE_TIRO and t>=s.nextShot
   and clear(s.pos+up*4.35,r.Position) then
  s.lock=r.Position+up*.6
  s.fireAt=t+CFG.TEMPO_MIRA
  setState(s,"Mirar",t)
  look(s,s.lock)
  s.velocity=0
  net:FireAllClients("mira",s.lock)
  if Run:IsStudio() then print("[Husband] Te viu. Mirando.") end
 elseif a>=.75 and s.known and t-s.knownAt<14 then
  -- sabe onde voce esta (ou estava): vai ate la
  local name=visible and "Perseguir" or "Investigar"
  if state~=name then setState(s,name,t) end
  s.goal=s.known
  look(s,visible and r.Position or nil)
  local arrived
  if visible and (r.Position-s.pos).Magnitude<8 then
   -- perto demais: nao encosta, fica encarando com a arma pronta
   s.velocity=0
   dir=flat(r.Position-s.pos)
  else
   dir,arrived=walk(s,dt,t,visible and CFG.VEL_PERSEGUIR or CFG.VEL_INVESTIGAR)
  end
  rate=visible and 3.2 or 2.3
  if arrived and not visible then
   setState(s,"Procurar",t)
   s.spots=searchSpots(s,s.known)
   s.searchUntil=t+rng:NextNumber(10,15)
   s.alert[p]=math.min(a,.7)
   laugh(s,"RisoArfado",t,.35)
  end
 elseif state=="Procurar" then
  rate=1.9
  if t>=s.searchUntil or (#s.spots==0 and not s.goal) then
   -- desistiu: ri baixinho e volta a rondar
   laugh(s,"RisoContido",t,.6)
   if p then s.alert[p]=math.min(a,.2) end
   s.target=nil
   s.goal=nil
   look(s,nil)
   setState(s,"Vigiar",t,rng:NextNumber(2,3.5))
  elseif s.pause and t<s.pause then
   dir=nil
  else
   if not s.goal then s.goal=table.remove(s.spots,1) end
   local arrived
   dir,arrived=walk(s,dt,t,CFG.VEL_PATRULHA*1.1)
   if arrived or (s.failed or 0)>2 then
    s.failed=0
    s.goal=nil
    s.pause=t+rng:NextNumber(1.2,2.4)
   end
  end
 elseif a>=.3 and s.known and t-s.knownAt<8 then
  -- algo estranho: para, vira para o barulho e escuta
  if state~="Escutar" then
   setState(s,"Escutar",t,rng:NextNumber(1.4,2.6))
   s.velocity=0
  end
  look(s,s.known)
  if t-(s.since or t)>.3 then dir=flat(s.known-s.pos) end
  rate=1.4
  if t>=s.stateUntil then
   if a>=.42 then
    if p then s.alert[p]=math.max(a,.75) end
   else
    setState(s,"Vigiar",t,rng:NextNumber(1,2))
    if p then s.alert[p]=a*.6 end
   end
  end
 else
  -- rondando
  if state=="Vigiar" then
   dir=nil
   if t>=s.stateUntil then setState(s,"Patrulhar",t) s.goal=nil end
  else
   if state~="Patrulhar" then setState(s,"Patrulhar",t) s.goal=nil end
   if not s.goal then s.goal=pickPatrol(s,t) s.failed=0 end
   look(s,nil)
   local arrived
   dir,arrived=walk(s,dt,t,CFG.VEL_PATRULHA)
   if arrived or (s.failed or 0)>2 then
    s.goal=nil
    s.failed=0
    if rng:NextNumber()<.6 then setState(s,"Vigiar",t,rng:NextNumber(1.6,4.2)) end
   end
  end
  rate=1.5
 end
 if s.state~="Perseguir" and s.state~="Investigar" and s.state~="Patrulhar" and s.state~="Procurar" then s.velocity=0 end
 turnToward(s,dir,rate,dt)
 s.root.CFrame=CFrame.lookAt(s.pos,s.pos+s.face)
end

-- ------------------------------------------------------------ ligacoes
local function sync()
 if testing then return end
 if board:GetAttribute("Estado")=="Explorando" and board:GetAttribute("MonstroDaRodada")=="Husband" then
  if not live then start() end
 else
  stop()
 end
end
board:GetAttributeChangedSignal("Estado"):Connect(sync)
board:GetAttributeChangedSignal("MonstroDaRodada"):Connect(sync)
local teste=RS:FindFirstChild("TesteSala")
if teste then teste.OnServerEvent:Connect(function(_,key) if Run:IsStudio() and key=="resetar" then stop() end end) end
local lastTest={}
Players.PlayerRemoving:Connect(function(p)
 lastTest[p]=nil
 crouched[p]=nil
 loaded[p]=nil
 if live then
  live.alert[p]=nil
  live.sees[p]=nil
  if live.target==p then live.target=nil end
 end
end)
net.OnServerEvent:Connect(function(p,cmd,look)
 if cmd=="modelo" then loaded[p]=true return end
 if cmd=="postura" then crouched[p]=look==true return end
 if not Run:IsStudio() or cmd~="teste" then return end
 local t=os.clock()
 if t-(lastTest[p] or -10)<.4 then return end
 lastTest[p]=t
 if testing then
  stop()
  net:FireClient(p,"teste","Teste encerrado.")
  return
 end
 local ok,created,result=pcall(start,p,look)
 if not ok then warn("[Husband] Erro no teste:",created) end
 if ok and created then
  net:FireClient(p,"teste","Husband perto de voce, de costas  -  H para remover",result)
 else
  net:FireClient(p,"teste",ok and result or "Falha no teste. Confira o Output.")
 end
end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,p)
 if live then
  local r=human(p)
  if r then hear(live,p,r.Position,CFG.OUVIR_INTERACAO,os.clock()) end
 end
end)
local elapsed=0
Run.Heartbeat:Connect(function(dt)
 elapsed=elapsed+dt
 if elapsed<1/30 then return end
 local delta=math.min(.1,elapsed)
 elapsed=0
 if live then
  local ok,err=pcall(update,live,delta,os.clock())
  if not ok then warn("[Husband] erro:",err) end
 end
end)
sync()
]======]

local NOVO_VISUAL = [======[
-- Husband - visual local (v2: andar furtivo, passos e voz novos). O movimento e decidido pelo servidor.
local P=game:GetService("Players")
local Run=game:GetService("RunService")
local AS=game:GetService("AssetService")
local RS=game:GetService("ReplicatedStorage"):WaitForChild("Invokyr")
local net=RS:WaitForChild("HusbandEvento")
local function postura()
 net:FireServer("postura",P.LocalPlayer:GetAttribute("Agachado")==true)
end
P.LocalPlayer:GetAttributeChangedSignal("Agachado"):Connect(postura)
postura()
local mansion=workspace:WaitForChild("Invokyr"):WaitForChild("Mansao")
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local scale=.351
local function at(x,y,z) return C(x*scale,y*scale,z*scale) end
local keys={"Torso","Head","Gun","ThighL","ThighR","LegL","LegR","BootL","BootR"}
local function make()
 local model=Instance.new("Model")
 model.Name="Husband_Visual"
 local data={model=model}
 for _,name in ipairs(keys) do data[name]={} end
 return data
end
local function add(d,g,p,cf)
 p.Anchored=true
 p.CanTouch=false
 p.CanQuery=false
 p.CanCollide=false
 p.Name=g
 p.Parent=d.model
 table.insert(d[g],{p,cf})
 return p
end
local function mesh(d,g,pass)
 local boot=string.sub(g,1,4)=="Boot"
 local name=boot and ("Leg"..string.sub(g,5)) or g
 local buffer64=script:WaitForChild(name,8)
 local raw=buffer64.Value
 if string.sub(name,1,3)=="Leg" then raw=string.split(raw,"|")[boot and 2 or 1] end
 if g=="Head" then raw=raw..script:WaitForChild("Head2",8).Value end
 raw=assert(string.split(raw,":")[pass],"Dados incompletos")
 local buf=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(raw))
 local nv=buffer.readu16(buf,0)
 local nf=buffer.readu16(buf,2)
 local editable=assert(AS:CreateEditableMesh(),"Memória de malha insuficiente")
 d.pending=editable
 local vertices,colors,cache={}, {}, {}
 local offset=4
 local min,max=V(100,100,100),V(-100,-100,-100)
 for i=1,nv do
  local v=V(buffer.readi16(buf,offset),buffer.readi16(buf,offset+2),buffer.readi16(buf,offset+4))*(scale/1450)
  min=min:Min(v)
  max=max:Max(v)
  vertices[i]=v
  local r,b,c=buffer.readu8(buf,offset+6),buffer.readu8(buf,offset+7),buffer.readu8(buf,offset+8)
  local key=math.floor(r/8)*1024+math.floor(b/8)*32+math.floor(c/8)
  cache[key]=cache[key] or editable:AddColor(Color3.fromRGB(r,b,c),1)
  colors[i]=cache[key]
  offset=offset+9
 end
 local center=(min+max)*.5
 for i,v in ipairs(vertices) do vertices[i]=editable:AddVertex(v-center) end
 for i=1,nf do
  local a,b,c=buffer.readu16(buf,offset)+1,buffer.readu16(buf,offset+2)+1,buffer.readu16(buf,offset+4)+1
  local face=editable:AddTriangle(vertices[a],vertices[b],vertices[c])
  editable:SetFaceColors(face,{colors[a],colors[b],colors[c]})
  offset=offset+6
  if i%1400==0 then task.wait() end
 end
 local ok,clone=pcall(function() return AS:CreateEditableMeshAsync(Content.fromObject(editable),{FixedSize=true}) end)
 if not ok or not clone then
  if pass==1 then error("Falha ao compactar "..g) end
 else
 assert(clone,"Não foi possível compactar "..g)
 editable:Destroy()
 editable=clone
 d.pending=clone
 end
 local p=AS:CreateMeshPartAsync(Content.fromObject(editable),{CollisionFidelity=Enum.CollisionFidelity.Box})
 p.Color=Color3.new(1,1,1)
 p.Material=Enum.Material.SmoothPlastic
 add(d,g,p,C(center))
 d[g].source=editable
 d.pending=nil
end
local visual=make()
local ready=false
local failed=false
local root,prev,dist,aim,listen,shot=nil,nil,0,0,0,-9
local spark=Instance.new("Part")
spark.Name="Husband_Faisca"
spark.Shape=Enum.PartType.Ball
spark.Size=V(.32,.32,.32)
spark.Material=Enum.Material.Neon
spark.Color=Color3.fromRGB(255,199,109)
spark.Anchored=true
spark.CanCollide=false
spark.CanTouch=false
spark.CanQuery=false
local flash=Instance.new("PointLight")
flash.Range=13
flash.Brightness=5
flash.Color=spark.Color
flash.Parent=spark
local function pivot(x,y,z,r)
 local cf=at(x,y,z)
 return cf*r*cf:Inverse()
end
local function move(k,pose)
 for _,entry in ipairs(visual[k]) do entry[1].CFrame=pose*entry[2] end
end
local function smooth(v) return v*v*(3-2*v) end
local function flat(x) return V(x.X,0,x.Z) end
local speed,cf=0,nil
local function approach(cur,want,rate,dt) return cur+(want-cur)*(1-math.exp(-dt*rate)) end

-- ------------------------------------------------------------ sons
-- Os sons novos ficam em dois arquivos (Husband_Voz.ogg e Husband_Corpo.ogg). Depois de enviar
-- os dois no Asset Manager, cole os IDs nos atributos SomVoz e SomCorpo DESTE LocalScript.
-- Sem os IDs, o Husband usa os sons antigos de reserva.
-- Cada arquivo guarda varios sons em sequencia: {inicio, duracao} em segundos.
local VOZ={RisoLongo={0,5.015},RisoContido={5.265,2.892},RisoArfado={8.407,3.737}}
local CORPO={Passo1={0,.516},Passo2={.666,.504},Passo3={1.32,.578},Passo4={2.048,.529},Passo5={2.728,.587},Passo6={3.465,.469},
 Fungada={4.084,1.6},Ferrolho={5.834,.781},Tiro={6.765,1.651}}
local function idOf(attr)
 local v=script:GetAttribute(attr)
 if typeof(v)=="number" then v=tostring(math.floor(v)) end
 if typeof(v)~="string" or v=="" then return nil end
 if string.match(v,"^%d+$") then v="rbxassetid://"..v end
 return v
end
local VOZ_ID,CORPO_ID=idOf("SomVoz"),idOf("SomCorpo")
local Tween=game:GetService("TweenService")
local holder=Instance.new("Part")
holder.Name="Husband_Audio"
holder.Anchored=true
holder.CanCollide=false
holder.CanQuery=false
holder.CanTouch=false
holder.Size=V(.1,.1,.1)
holder.Transparency=1
local preload={}
local function emitter(name,id,minD,maxD,volume)
 local a=Instance.new("Attachment")
 a.Name=name
 a.Parent=holder
 local snd=Instance.new("Sound")
 snd.SoundId=id
 snd.RollOffMode=Enum.RollOffMode.InverseTapered
 snd.RollOffMinDistance=minD
 snd.RollOffMaxDistance=maxD
 snd.Volume=volume
 snd.Parent=a
 table.insert(preload,snd)
 return a,snd
end
-- voz: forte e longe, para a risada correr pelos corredores
local mouth,voice=emitter("Voz",VOZ_ID or "rbxassetid://4810729995",6,75,1)
local reverb=Instance.new("ReverbSoundEffect")
reverb.DecayTime=1.6
reverb.Density=.9
reverb.Diffusion=.9
reverb.DryLevel=0
reverb.WetLevel=-10
reverb.Parent=voice
-- pes: um emissor por bota, com tres vozes cada para as pisadas nao se cortarem
local feet,steps={},{}
for i=1,2 do
 local a
 a,steps[i]=emitter("Bota"..i,CORPO_ID or "rbxasset://sounds/action_footsteps_plastic.mp3",3.5,42,.5)
 feet[i]=a
 local eq=Instance.new("EqualizerSoundEffect")
 eq.HighGain=CORPO_ID and -2 or -9
 eq.MidGain=0
 eq.LowGain=CORPO_ID and 2 or -2
 eq.Parent=steps[i]
 local extra={steps[i]}
 for k=2,3 do
  local c=steps[i]:Clone()
  c.Parent=a
  table.insert(preload,c)
  extra[k]=c
 end
 steps[i]=extra
end
-- corpo: ferrolho, fungada e tiro saem do peito
local chest,body1=emitter("Peito",CORPO_ID or "rbxasset://sounds/action_get_up.mp3",5,60,.8)
local body2=body1:Clone()
body2.Parent=chest
table.insert(preload,body2)
local _,gunSound=emitter("Arma",CORPO_ID or "rbxasset://sounds/impact_explosion_03.mp3",12,260,1)
local token={}
local function playSeg(snd,seg,volume,speed)
 if not snd.IsLoaded then return end
 snd:Stop()
 snd.PlaybackSpeed=speed or 1
 snd.Volume=volume
 snd.TimePosition=seg and seg[1] or 0
 snd:Play()
 local id={}
 token[snd]=id
 if seg then
  task.delay(seg[2]/(speed or 1),function()
   if token[snd]==id and snd.IsPlaying then snd:Stop() end
  end)
 end
end
local voicePlaying=0
local function riso(kind)
 local seg=VOZ_ID and (VOZ[kind] or VOZ.RisoLongo) or nil
 if not voice.IsLoaded then return end
 voicePlaying=os.clock()+(seg and seg[2] or 2.2)
 if seg then
  playSeg(voice,seg,1,.97+math.random()*.05)
 else
  -- reserva: o riso antigo, mais grave e mais lento
  playSeg(voice,nil,.55,.74)
  task.delay(2.2,function() if voice.IsPlaying then Tween:Create(voice,TweenInfo.new(.3),{Volume=0}):Play() end end)
 end
end
local stepVoice={1,1}
local lastStep=0
local function step(i,loud)
 local list=steps[i]
 stepVoice[i]=stepVoice[i]%#list+1
 local snd=list[stepVoice[i]]
 local seg
 if CORPO_ID then
  local n=math.random(1,6)
  if n==lastStep then n=n%6+1 end
  lastStep=n
  seg=CORPO["Passo"..n]
  playSeg(snd,seg,(.32+.35*loud)*(.9+math.random()*.2),.93+math.random()*.1)
 else
  playSeg(snd,{0,.16},(.04+.04*loud),.8+math.random()*.08)
 end
end
local function body(kind,volume)
 if not CORPO_ID then
  if kind=="Ferrolho" then playSeg(body1,nil,.3,.68) end
  return
 end
 local snd=body1.IsPlaying and body2 or body1
 playSeg(snd,CORPO[kind],volume or .8,1)
end

-- ------------------------------------------------------------ eventos do servidor
local impact
local lastRiso=-100
net.OnClientEvent:Connect(function(event,a,b)
 if event=="tiro" then
  impact=a
  shot=os.clock()
  if CORPO_ID then playSeg(gunSound,CORPO.Tiro,1,.96+math.random()*.06) else playSeg(gunSound,nil,.62,.66) end
 elseif event=="mira" then
  body("Ferrolho",.9)
 elseif event=="riso" then
  if os.clock()-lastRiso<6 then return end
  local untilTime=os.clock()+2
  repeat task.wait() until (root and voice.IsLoaded) or os.clock()>untilTime
  if not root or (b and b~=root) then return end
  lastRiso=os.clock()
  riso(typeof(a)=="string" and a or "RisoLongo")
 end
end)
local function show()
 local obj=mansion:FindFirstChild("Husband")
 if root~=obj then
  root=obj
  prev=nil
  aim=0
  listen=0
  dist=0
  cf=nil
  speed=0
  spark.Parent=nil
  visual.model.Parent=nil
 end
end
mansion.ChildAdded:Connect(show)
mansion.ChildRemoved:Connect(show)
show()
holder.Parent=workspace
task.spawn(function()
 pcall(function() game:GetService("ContentProvider"):PreloadAsync(preload) end)
 if not VOZ_ID and not voice.IsLoaded then
  voice.SoundId="rbxassetid://134586245834068"
  pcall(function() game:GetService("ContentProvider"):PreloadAsync({voice}) end)
 end
end)

-- ------------------------------------------------------------ pose
-- Andar furtivo: joelhos dobrados, tronco para frente, quadril para tras, pe que sobe alto e
-- pousa devagar (ponta primeiro). A Postura (1 = agachado, 0 = em pe) vem do servidor por estado.
local AGACHAR=1.05      -- quanto o quadril desce (unidades do modelo; 8 = perna esticada)
local INCLINAR=.22      -- tronco para frente (radianos)
local RECUAR=.35        -- quadril para tras quando agachado
local LEVANTAR_PE=1.0   -- altura do pe no meio do passo
local cycle,crouch,scan,scanGoal,scanNext=0,1,0,0,0
local headTurn,lastState=0,nil
Run.RenderStepped:Connect(function(dt)
 if not ready or not root or not root.Parent then return end
 local target=root.CFrame
 cf=cf and cf:Lerp(target,1-math.exp(-dt*12)) or target
 local t=os.clock()
 local state=root:GetAttribute("Estado")
 if state~=lastState then
  if state=="Vigiar" and lastState~=nil and math.random()<.35 then body("Fungada",.55) end
  lastState=state
 end
 local delta=prev and flat(cf.Position-prev).Magnitude or 0
 prev=cf.Position
 speed=approach(speed,math.min(delta/math.max(.001,dt),7),9,dt)
 local walk=smooth(math.clamp(speed/1.3,0,1))
 local stride=1.8+.12*speed
 local oldCycle=cycle
 cycle=cycle+math.min(delta,.35)/(2*stride)
 local phase=cycle*2*math.pi
 local recoil=math.clamp(1-(t-shot)/.32,0,1)
 aim=approach(aim,(state=="Mirar" and 1 or recoil),6,dt)
 listen=approach(listen,((state=="Escutar" or state=="Vigiar") and 1 or 0),3,dt)
 crouch=approach(crouch,root:GetAttribute("Postura") or 1,2.5,dt)
 -- cabeca: olha para o que chamou atencao; rondando, varre o corredor devagar
 local where=root:GetAttribute("Olhar")
 if typeof(where)=="Vector3" then
  local rel=cf:PointToObjectSpace(where)
  scanGoal=math.clamp(math.atan2(-rel.X,-rel.Z),-.85,.85)
 elseif t>=scanNext then
  local wide=(state=="Vigiar" or state=="Procurar") and .85 or .35
  scanGoal=(math.random()*2-1)*wide
  scanNext=t+(state=="Vigiar" and 1.1 or 2)+math.random()*1.6
 end
 scan=approach(scan,scanGoal,(typeof(where)=="Vector3") and 5 or 2.2,dt)
 headTurn=scan+.03*math.sin(t*1.7)
 local base=cf*A(0,math.pi-1.41*aim,0)
 local lean=INCLINAR*crouch+.05
 local back=RECUAR*crouch
 local drop=AGACHAR*crouch+.35+.08*(1-math.cos(2*phase))*walk+.03*math.sin(t*1.9)-.25*aim*crouch
 local sway=.22*math.sin(phase)*walk
 local hips=base*at(sway,-drop,-.19-back)*A(0,.07*math.cos(phase)*walk,-.035*math.sin(phase)*walk)
 local breath=.018*math.sin(t*1.9)
 local chuckle=t<voicePlaying and math.clamp(voice.PlaybackLoudness/260,0,1) or 0
 local bodyCF=hips*pivot(0,9.55,0,A(lean+breath+.05*listen-.12*aim-.08*recoil+.05*chuckle,
  headTurn*.28-.09*math.cos(phase)*walk,.03*walk*math.sin(phase)))
 move("Torso",bodyCF)
 local head=bodyCF*pivot(0,15,0,A(-lean*.85-.05+.04*math.sin(t*1.1)-.12*chuckle+.05*aim,
  headTurn*.75*(1-aim)+.67*aim,-.14*listen*math.sign(headTurn+.001)+.03*math.cos(t*.8)))
 move("Head",head)
 holder.CFrame=cf
 mouth.WorldCFrame=head*at(0,15.55,1.2)
 chest.WorldCFrame=bodyCF*at(0,12,1)
 local gun=bodyCF*pivot(-1.8,13.1,1.28,A(-.12*crouch*(1-aim)+.02*walk*math.sin(phase),0,.82*aim+.08*recoil))
 move("Gun",gun)
 local half=stride/scale*.5
 for i,side in ipairs({"L","R"}) do
  local sign=i==1 and 1 or -1
  local u=(cycle+(i-1)*.5)%1
  local uOld=(oldCycle+(i-1)*.5)%1
  local STANCE=.58
  local swing=math.clamp((u-STANCE)/(1-STANCE),0,1)
  local reach=u<STANCE and (half-2*half*(u/STANCE)) or (smooth(swing)*2-1)*half
  local z=reach*walk+.38*sign*(1-walk)+.08
  local lift=LEVANTAR_PE*math.sin(math.pi*swing)^1.5*walk
  local toe=(.28*math.sin(math.pi*swing)-.10*math.sin(math.pi*math.min(1,swing*1.6)))*walk
  local footX=sign*(1+.08*crouch)
  local down=8-drop-lift
  local dz=z+.19+back
  local upper,lower=3.88,4.12
  local L=math.sqrt(down*down+dz*dz)
  local knee=math.acos(math.clamp((L*L-upper^2-lower^2)/(2*upper*lower),-1,1))
  local thighAngle=-math.atan2(dz,down)-math.atan2(lower*math.sin(knee),upper+lower*math.cos(knee))
  local thigh=hips*pivot(sign,9,0,A(thighAngle,0,0))
  local shin=thigh*pivot(sign,5.12,0,A(knee,0,0))
  local boot=base*at(footX+sway*.3,1+lift,z)*A(toe,sign*.12,0)*at(-sign,-1,0)
  move("Thigh"..side,thigh)
  move("Leg"..side,shin)
  move("Boot"..side,boot)
  feet[i].WorldCFrame=boot*at(sign,.18,.25)
  -- a bota encosta no chao quando o ciclo dela recomeca
  if u<uOld and walk>.25 then step(i,math.clamp((speed-2)/3,0,1)*(1-.5*crouch)+.35*(1-crouch)) end
 end
 visual.model.Parent=workspace
 if t-shot<.13 then
  spark.CFrame=gun*at(4.41,6.36,2.39)
  spark.Parent=workspace
  if impact and (spark.Position-impact).Magnitude>.05 then
   local tracer=Instance.new("Part")
   tracer.Name="RastroHusband"
   tracer.Anchored=true
   tracer.CanCollide=false
   tracer.CanTouch=false
   tracer.CanQuery=false
   tracer.Material=Enum.Material.Neon
   tracer.Color=spark.Color
   tracer.Transparency=.4
   tracer.Size=V(.036,.036,(spark.Position-impact).Magnitude)
   tracer.CFrame=CFrame.lookAt((spark.Position+impact)*.5,impact)
   tracer.Parent=workspace
   game:GetService("Debris"):AddItem(tracer,.08)
   impact=nil
  end
 else spark.Parent=nil end
end)


if Run:IsStudio() then
 local input=game:GetService("UserInputService")
 local ui=Instance.new("ScreenGui")
 ui.Name="HusbandTeste"
 ui.ResetOnSpawn=false
 ui.DisplayOrder=90
 ui.Parent=P.LocalPlayer:WaitForChild("PlayerGui")
 local button=Instance.new("TextButton")
 button.AnchorPoint=Vector2.new(1,0)
 button.Position=UDim2.new(1,-18,0,68)
 button.Size=UDim2.fromOffset(151,33)
 button.BackgroundColor3=Color3.fromRGB(25,18,15)
 button.BackgroundTransparency=.24
 button.TextColor3=Color3.fromRGB(242,219,175)
 button.Font=Enum.Font.Garamond
 button.TextSize=20
 button.Text="[H]  Husband"
 button.Parent=ui
 Instance.new("UICorner",button).CornerRadius=UDim.new(0,6)
 local label=button:Clone()
 label.Size=UDim2.fromOffset(370,33)
 label.Position=UDim2.new(1,-18,0,106)
 label.Visible=false
 label.Active=false
 label.Parent=ui
 local count,last=0,-10
 local function tell(text)
  count=count+1
  local n=count
  label.Text=text
  label.Visible=true
  print("[Husband]",text)
  task.delay(4,function() if count==n then label.Visible=false end end)
 end
 local function test()
  if os.clock()-last<.65 then return end
  last=os.clock()
  if failed then tell("Falha na malha. Veja Husband no Output.") return end
  if not ready then tell("Carregando o modelo do Blender…") return end
  tell("Chamando Husband…")
  local n=count
  net:FireServer("teste",workspace.CurrentCamera.CFrame.LookVector)
  task.delay(3,function() if count==n then tell("Servidor sem resposta. Confira o Output.") end end)
 end
 button.Activated:Connect(test)
 input.InputBegan:Connect(function(key)
  if key.KeyCode==Enum.KeyCode.H and not input:GetFocusedTextBox() then test() end
 end)
 net.OnClientEvent:Connect(function(evt,text,pos)
  if evt~="teste" then return end
  tell(text)
  if not pos then return end
  local mark=Instance.new("Highlight")
  mark.FillTransparency=.86
  mark.OutlineColor=Color3.fromRGB(255,211,122)
  mark.FillColor=Color3.fromRGB(225,105,45)
  mark.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
  mark.Parent=workspace
  local untilTime=os.clock()+5
  repeat
   mark.Adornee=visual.model
   task.wait(.1)
  until os.clock()>=untilTime
  mark:Destroy()
 end)
 print("[Husband] H habilitado no Studio")
end
local function release(d)
 d.model:Destroy()
 for _,k in ipairs(keys) do
  if d[k].source then d[k].source:Destroy() end
 end
 if d.pending then d.pending:Destroy() end
end
task.spawn(function()
 for pass=1,2 do
  local d=make()
  local ok,err=pcall(function()
   for _,g in ipairs(keys) do
    d.current=g
    mesh(d,g,pass)
    task.wait()
   end
  end)
  if ok then
   visual.model:Destroy()
   visual=d
   ready=true
   net:FireServer("modelo",true)
   if Run:IsStudio() then print("[Husband] Malha do Blender pronta",pass) end
   return
  end
  warn("[Husband] Carregamento",pass,d.current,err)
  release(d)
  task.wait(.45)
 end
 failed=true
 warn("[Husband] Sem memória para a malha. Teste suspenso.")
end)

]======]

-- 1. backup
if servidor:GetAttribute("HusbandVersao") ~= "v2" then
	local bk = ServerStorage:FindFirstChild("Invokyr_Backup")
	if not bk then
		bk = Instance.new("Folder")
		bk.Name = "Invokyr_Backup"
		bk.Parent = ServerStorage
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Husband_antes_v2_" .. os.date("%Y%m%d_%H%M%S")
	servidor:Clone().Parent = pasta
	visual:Clone().Parent = pasta
	pasta.Parent = bk
	print("[Husband v2] Backup guardado em ServerStorage > Invokyr_Backup > " .. pasta.Name)
end

-- 2. codigo novo
local SES = game:GetService("ScriptEditorService")
local function trocar(sc, src)
	local ok = pcall(function() SES:UpdateSourceAsync(sc, function() return src end) end)
	if not ok then sc.Source = src end
end
trocar(servidor, NOVO_SERVIDOR)
trocar(visual, NOVO_VISUAL)
servidor:SetAttribute("HusbandVersao", "v2")

-- 3. sons
local function atributo(nome, valor)
	valor = string.gsub(valor, "%D", "")
	if valor ~= "" then
		visual:SetAttribute(nome, valor)
	elseif visual:GetAttribute(nome) == nil then
		visual:SetAttribute(nome, "")
	end
end
atributo("SomVoz", ID_VOZ)
atributo("SomCorpo", ID_CORPO)
pcall(function() game:GetService("ChangeHistoryService"):SetWaypoint("Husband v2") end)

local faltando = {}
if (visual:GetAttribute("SomVoz") or "") == "" then table.insert(faltando, "SomVoz") end
if (visual:GetAttribute("SomCorpo") or "") == "" then table.insert(faltando, "SomCorpo") end
print("[Husband v2] Instalado. Servidor: " .. #NOVO_SERVIDOR .. " caracteres, visual: " .. #NOVO_VISUAL .. " caracteres.")
if #faltando > 0 then
	print("[Husband v2] Falta o ID de: " .. table.concat(faltando, ", ") .. ". Ate la, ele usa os sons antigos de reserva.")
else
	print("[Husband v2] Sons novos ligados.")
end
print("[Husband v2] Teste: Play, depois H perto de um corredor. Ele aparece de costas, sem saber de voce.")
