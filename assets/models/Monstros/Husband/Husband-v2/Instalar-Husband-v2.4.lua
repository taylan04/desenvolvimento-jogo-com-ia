--[[
INVOKYR - Script 27: HUSBAND v2.4 (roteiro do video com a cena da Mumia) + MODO VIDEO
==============================================================================
Rode na BARRA DE COMANDOS (View > Command Bar) com o jogo PARADO.
Pode rodar de novo quantas vezes quiser: nao duplica nada.

O que faz:
  1. Guarda o Husband atual em ServerStorage > Invokyr_Backup > Husband_antes_v2_<data>
     (so na primeira vez; rodar de novo nao enche o backup).
  2. Troca o codigo de ServerScriptService > Husband e de StarterPlayerScripts > HusbandVisual.
     As malhas do Husband (os StringValues dentro do HusbandVisual) NAO sao tocadas.
  3. Cria os atributos SomVoz, SomVoz2 e SomCorpo no HusbandVisual. E ali que entram os IDs dos sons
     (se voce ja colou os IDs, eles sao mantidos).
  4. Cria no script Husband os atributos do MODO VIDEO e liga ou desliga conforme MODO_VIDEO abaixo.
     Para jogar normal de novo: desmarque ModoVideo no Husband (Properties > Attributes) ou
     rode este script com MODO_VIDEO = false.

Sons: envie Husband_Voz.ogg e Husband_Corpo.ogg pelo Asset Manager (ou create.roblox.com).
Cole os IDs abaixo e rode de novo, OU cole direto nos atributos do HusbandVisual (Properties).
Enquanto os IDs estiverem vazios, o Husband usa os sons antigos de reserva.
]]
local ID_VOZ = ""    -- ex.: "123456789012345"  (Husband_Voz.ogg: as tres risadas)
local ID_CORPO = ""  -- ex.: "123456789012345"  (Husband_Corpo.ogg: passos, fungada, ferrolho e tiro)
local ID_VOZ2 = ""   -- ex.: "123456789012345"  (Husband_Voz2.ogg: risadas v3, mais humanas; se preenchido, substitui o SomVoz)
local MODO_VIDEO = true   -- true = proximo Play abre no roteiro de gravacao; false = jogo normal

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
-- MODO VIDEO: marque o atributo ModoVideo deste script (Properties > Attributes) para gravar.
--   Tela limpa, o Husband rondando um corredor sem atacar e, depois, o Salao da Bailarina.
--   O roteiro fica no fim deste script. Desmarcado, o jogo funciona normal.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Paths=game:GetService("PathfindingService")
local Collection=game:GetService("CollectionService")
local RS=game:GetService("ReplicatedStorage"):WaitForChild("Invokyr")
local mansion=workspace:WaitForChild("Invokyr"):WaitForChild("Mansao")
local room=mansion:WaitForChild("Salas"):WaitForChild("SalaPrincipal")
local board=room:WaitForChild("Tabuleiro")
local VIDEO=script:GetAttribute("ModoVideo")==true
local VIDEO_PERCEBE=script:GetAttribute("VideoHusbandPercebe")==true

-- ------------------------------------------------------------ ajustes
local CFG={
 VEL_PATRULHA=3.5,      -- studs/s andando agachado, procurando (o jogador anda a 8, agachado a 4)
 VEL_INVESTIGAR=5.0,    -- indo ver um barulho
 VEL_PERSEGUIR=6.6,     -- quando tem certeza de onde o jogador esta (ainda mais lento que voce andando)
 ACELERACAO=4.5,
 FARO=.9,               -- quanto a ronda puxa para perto dos jogadores (0 = ronda as cegas)
 FARO_ERRO=16,          -- o faro e vago: erra o lugar em ate tantos studs
 PREVER=1.3,            -- ao te perder de vista, segue para onde voce estava indo (segundos a frente)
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
local function start(tester,look,at,facing)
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
 if at then pos=floor(at) or at end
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
 local face=player and flat(pos-player.Position) or (facing and flat(facing)) or V(0,0,-1)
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
   -- a luz so entrega se ele estiver mais ou menos de frente (ve o clarao no canto do olho, nao na nuca)
   beam=aim.Unit:Dot(-dir)>.93 and dist<CFG.VISAO_LANTERNA and dot>-.3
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
 if s.cena and not VIDEO_PERCEBE then return end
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

local function hunch(s,t)
 -- faro de cacador: uma ideia vaga de onde tem gente, renovada de tempos em tempos
 if s.hunchAt and t-s.hunchAt<18 then return s.hunch end
 s.hunchAt=t
 s.hunch=nil
 local bd=90
 for _,p in ipairs(Players:GetPlayers()) do
  local r=human(p)
  if r then
   local d=(r.Position-s.pos).Magnitude
   if d<bd then
    bd=d
    s.hunch=r.Position+V(rng:NextNumber(-1,1),0,rng:NextNumber(-1,1))*CFG.FARO_ERRO
   end
  end
 end
 return s.hunch
end
local function pickPatrol(s,t)
 local best,score=nil,-1
 local guess=hunch(s,t)
 for i,pt in ipairs(s.points) do
  local to=flat(pt-s.pos)
  local d=to.Magnitude
  if d>10 and d<70 then
   local age=math.min(1,(t-(s.visited[i] or -999))/90)
   local sc=age*1.4+rng:NextNumber()*.55+(d<45 and .2 or 0)
   -- segue em frente em vez de ir e voltar no mesmo corredor
   sc=sc+.35*math.max(0,to.Unit:Dot(s.face))
   if guess then sc=sc+CFG.FARO*(1-math.clamp(flat(pt-guess).Magnitude/60,0,1)) end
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
 if target and not VIDEO then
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
 if visible and r then
  s.known=r.Position
  s.knownAt=t
  s.fleeVel=flat(r.AssemblyLinearVelocity)
  s.predicted=false
 elseif r and s.fleeVel and not s.predicted and s.knownAt and t-s.knownAt<1 then
  -- acabou de te perder (dobrou a esquina?): vai para onde voce estava indo, nao para onde estava
  s.predicted=true
  local ahead=s.fleeVel*CFG.PREVER
  if ahead.Magnitude>12 then ahead=ahead.Unit*12 end
  if ahead.Magnitude>1.5 then
   local q=floor(s.known+ahead)
   filter()
   if q and clear(s.known+up*2,q+up*2) then s.known=q end
  end
 end
 local dir,rate=nil,1.6
 local state=s.state

 if s.cena and (s.cenaAim or not (VIDEO_PERCEBE and (a>=.3 or state=="Mirar" or state=="Recarregar"))) then
  -- roteiro do video: anda ate o ponto que o roteiro mandar e, chegando, fica vigiando
  if s.cenaAim then
   -- tiro do roteiro: levanta o rifle (ferrolho), segura a mira e dispara; no video nao tira vida
   if state~="Mirar" and state~="Recarregar" then
    s.lock=s.cenaAim
    s.fireAt=t+CFG.TEMPO_MIRA+.3
    s.velocity=0
    setState(s,"Mirar",t)
    look(s,s.lock)
    net:FireAllClients("mira",s.lock)
   elseif state=="Mirar" then
    dir=flat(s.cenaAim-s.pos)
    rate=3.4
    if t>=s.fireAt then
     s.lock=s.cenaAim
     shoot(s,t)
     setState(s,"Recarregar",t,1.8)
    end
   elseif t>=s.stateUntil then
    s.cenaAim=nil
    look(s,nil)
    setState(s,"Vigiar",t)
   else
    dir=flat(s.cenaAim-s.pos)
   end
  elseif s.cenaGoal then
   if state~="Patrulhar" then setState(s,"Patrulhar",t) end
   s.goal=s.cenaGoal
   look(s,nil)
   local arrived
   dir,arrived=walk(s,dt,t,CFG.VEL_PATRULHA)
   if arrived or (s.failed or 0)>3 then
    s.cenaGoal=nil
    s.goal=nil
    s.failed=0
    setState(s,"Vigiar",t)
   end
  else
   if state~="Vigiar" then setState(s,"Vigiar",t) end
   if s.cenaFace then dir=s.cenaFace end
  end
  rate=1.5
 elseif state=="Mirar" then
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
   s.searchUntil=t+rng:NextNumber(12,18)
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
   setState(s,"Vigiar",t,rng:NextNumber(1.5,2.5))
  elseif s.pause and t<s.pause then
   dir=nil
  else
   if not s.goal then s.goal=table.remove(s.spots,1) end
   local arrived
   dir,arrived=walk(s,dt,t,CFG.VEL_PATRULHA*1.3)
   if arrived or (s.failed or 0)>2 then
    s.failed=0
    s.goal=nil
    s.pause=t+rng:NextNumber(.6,1.4)
   end
  end
 elseif a>=.3 and s.known and t-s.knownAt<8 then
  -- algo estranho: para, vira para o barulho e escuta
  if state~="Escutar" then
   setState(s,"Escutar",t,rng:NextNumber(.9,1.8))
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
    if rng:NextNumber()<.3 then setState(s,"Vigiar",t,rng:NextNumber(1.0,2.4)) end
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
 if testing or VIDEO then return end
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
 if VIDEO or not Run:IsStudio() or cmd~="teste" then return end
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

-- ============================================================ MODO VIDEO (roteiro)
-- Cena 1: voce aparece num corredor comprido. O Husband surge la no fundo, vem agachado na sua
--         direcao, para a alguns passos, ri, levanta o rifle e atira (passa raspando, sem dano)
--         e volta. Repete ate a cena acabar.
-- Cena 2: a Mumia se arrasta no corredor, da meia-volta, te nota (de pe), grita e ataca com o facao
--         (sem tirar vida). Agachado ela nao te ve.
-- Cena 3: tela escurece e voce aparece na entrada do Salao da Bailarina, olhando para ela.
-- Tecla N passa para a proxima cena (1 -> 2 -> 3 -> 1). Atributos deste script:
--   VideoCena2Segundos (duracao da cena da Mumia; 0 = so troca com N),
--   ModoVideo (liga tudo), VideoCena1Segundos (duracao da cena 1; 0 = so troca com N),
--   VideoHusbandPercebe (se marcado, ele pode te ver e mirar; tiro sem dano),
--   VideoEsconderHUD (esconde tambem vida/folego/inventario),
--   VideoTiro (desmarque para ele nao atirar na cena 1).
if VIDEO then
 RS:SetAttribute("ModoVideo",true)
 RS:SetAttribute("VideoEsconderHUD",script:GetAttribute("VideoEsconderHUD")==true)
 local videoNet=RS:FindFirstChild("ModoVideoEvento")
 if not videoNet then
  videoNet=Instance.new("RemoteEvent")
  videoNet.Name="ModoVideoEvento"
  videoNet.Parent=RS
 end
 local CENA1=script:GetAttribute("VideoCena1Segundos")
 local TIRO_NA_CENA=script:GetAttribute("VideoTiro")~=false
 local CENA2=script:GetAttribute("VideoCena2Segundos")
 if typeof(CENA2)~="number" then CENA2=50 end
 if typeof(CENA1)~="number" then CENA1=45 end
 print("[Modo Video] Ligado. Cena 1 dura",CENA1>0 and CENA1 or "ate apertar N","s. Tecla N troca de cena.")

 -- o corredor reto mais comprido da mansao montada (pecas Reto_ vizinhas na mesma linha)
 local function straightCorridor()
  local cells={}
  local world=mansion:FindFirstChild("Gerada")
  local folder=world and world:FindFirstChild("Corredores")
  if not folder then return nil end
  for _,c in ipairs(folder:GetChildren()) do
   local i,j,kind=string.match(c.Name,"^C_(%-?%d+)_(%-?%d+)_(.+)$")
   if i and c:IsA("Model") and string.sub(kind,1,5)=="Reto_" then
    cells[i..","..j]=c:GetPivot().Position
   end
  end
  local best={}
  for key,_ in pairs(cells) do
   local i,j=string.match(key,"^(%-?%d+),(%-?%d+)$")
   i,j=tonumber(i),tonumber(j)
   for _,axis in ipairs({{1,0},{0,1}}) do
    if not cells[(i-axis[1])..","..(j-axis[2])] then
     local run={}
     local a,b=i,j
     while cells[a..","..b] do
      table.insert(run,cells[a..","..b])
      a,b=a+axis[1],b+axis[2]
     end
     if #run>#best then
      filter()
      if clear(run[1]+up*3,run[#run]+up*3) then best=run end
     end
    end
   end
  end
  return #best>=4 and best or nil
 end

 local current,token,spot=0,nil,nil
 local function placePlayer(p,pos,dir)
  local char=p.Character
  local r=char and char:FindFirstChild("HumanoidRootPart")
  if not r then return end
  local ground=floor(pos) or pos
  local at=ground+up*3.1
  char:PivotTo(CFrame.lookAt(at,at+flat(dir)))
  r.AssemblyLinearVelocity=Vector3.zero
  videoNet:FireClient(p,"olhar",flat(dir).Unit)
 end

 local function sceneHusband(p,my)
  local run=straightCorridor()
  if not run then warn("[Modo Video] Nao achei corredor reto comprido; usando o primeiro corredor.") end
  local points=run or patrolPoints()
  if #points<2 then warn("[Modo Video] Mansao sem corredores.") return end
  -- voce fica perto de uma ponta, olhando para a outra; ele nasce 5 pecas a frente
  local playerAt=points[math.max(1,#points-1)]
  local far=points[math.max(1,#points-6)]
  local dir=flat(far-playerAt)
  if dir.Magnitude<1 then dir=V(0,0,-1) end
  dir=dir.Unit
  spot={pos=playerAt,dir=dir}
  placePlayer(p,playerAt,dir)
  local ok=start(nil,nil,far,-dir)
  if not ok or not live then return end
  live.cena=true
  live.cenaGoal=nil
  live.cenaFace=-dir
  local near=floor(playerAt+dir*9) or (playerAt+dir*9)
  local home=floor(far) or far
  task.spawn(function()
   local function waitArrive(limit)
    local untilTime=os.clock()+limit
    repeat task.wait(.2) until token~=my or not live or (live.cenaGoal==nil and live.state=="Vigiar") or os.clock()>untilTime
    return token==my and live~=nil
   end
   task.wait(2.5)
   while token==my and live do
    live.cenaFace=nil
    live.cenaGoal=near
    if not waitArrive(30) then return end
    live.cenaFace=-dir
    task.wait(2.4)
    if token~=my or not live then return end
    net:FireAllClients("riso","RisoLongo",live.root)
    task.wait(4.5)
    if token~=my or not live then return end
    if TIRO_NA_CENA then
     -- mira um pouco ao lado do seu peito: o rastro do tiro passa raspando, visivel na camera
     local char=p.Character
     local r=char and char:FindFirstChild("HumanoidRootPart")
     if r then
      local side=flat(r.Position-live.pos)
      side=side.Magnitude>.1 and side.Unit:Cross(up) or V(1,0,0)
      live.cenaAim=r.Position+up*.9+side*1.6
      local untilTime=os.clock()+6
      repeat task.wait(.2) until token~=my or not live or live.cenaAim==nil or os.clock()>untilTime
      if token~=my or not live then return end
      task.wait(1.5)
     end
    end
    live.cenaFace=nil
    live.cenaGoal=home
    if not waitArrive(40) then return end
    live.cenaFace=-dir
    task.wait(3)
   end
  end)
 end

 local function sceneBallerina(p)
  stop()
  local world=mansion:FindFirstChild("Gerada")
  local hall=world and world:FindFirstChild("Salas") and world.Salas:FindFirstChild("SalaoDaBailarina")
  if not hall then warn("[Modo Video] Salao da Bailarina nao esta na mansao montada.") return end
  -- a soleira fica em Z=+133 no espaco da sala; o salao se estende para Z negativo
  local pivot=hall:GetPivot()
  local pos=(pivot*CFrame.new(0,0,124)).Position
  local dir=pivot:VectorToWorldSpace(V(0,0,-1))
  spot={pos=pos,dir=dir}
  placePlayer(p,pos,dir)
 end

 -- Cena 2: a Mumia. Voce fica numa ponta do corredor; ela aparece mais a frente, de costas,
 -- se arrasta para longe e da meia-volta na sua direcao. De pe, ela te nota: olhos, grito, facao.
 local mumiaCmd=game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
 local function sceneMummy(p)
  mumiaCmd=mumiaCmd or game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
  if not mumiaCmd then warn("[Modo Video] Script Mumia nao encontrado; pulando a cena dela.") return false end
  local run=straightCorridor()
  local points=run or patrolPoints()
  if #points<3 then warn("[Modo Video] Mansao sem corredores para a Mumia.") return false end
  local n=#points
  local playerAt=points[1]
  local spawnAt=points[math.min(n,5)]
  local farAt=points[math.min(n,9)]
  local dir=flat(farAt-playerAt)
  if dir.Magnitude<1 then dir=V(0,0,-1) end
  dir=dir.Unit
  spot={pos=playerAt,dir=dir}
  placePlayer(p,playerAt,dir)
  mumiaCmd:Fire("cena",floor(spawnAt) or spawnAt,floor(farAt) or farAt,floor(playerAt+dir*3) or playerAt)
  return true
 end

 local ORDER={"husband","mumia","bailarina"}
 local function goTo(n,p)
  local my={}
  token=my
  current=n
  videoNet:FireClient(p,"fade",0,current==1 and 0 or 1.1)
  task.wait(current==1 and .1 or 1.2)
  if token~=my then return end
  stop()
  if mumiaCmd then mumiaCmd:Fire("parar") end
  local name=ORDER[n]
  if name=="husband" then
   sceneHusband(p,my)
  elseif name=="mumia" then
   if not sceneMummy(p) then
    task.spawn(goTo,n+1,p)
    return
   end
  else
   sceneBallerina(p)
  end
  task.wait(.5)
  if token~=my then return end
  videoNet:FireClient(p,"fade",1,1.4)
  local length=n==1 and CENA1 or (n==2 and CENA2 or 0)
  if n<#ORDER and length>0 then
   task.delay(length,function()
    if token==my then goTo(n+1,p) end
   end)
  end
 end

 local director=nil
 local function onCharacter(p)
  task.wait(1.2)
  if current==0 then
   goTo(1,p)
  elseif spot then
   -- morreu e voltou: reaparece no ponto da cena atual
   videoNet:FireClient(p,"fade",0,0)
   placePlayer(p,spot.pos,spot.dir)
   task.wait(.4)
   videoNet:FireClient(p,"fade",1,1)
  end
 end
 local function hook(p)
  if director then return end
  director=p
  p.CharacterAdded:Connect(function() onCharacter(p) end)
  if p.Character then task.spawn(onCharacter,p) end
 end
 Players.PlayerAdded:Connect(hook)
 for _,p in ipairs(Players:GetPlayers()) do hook(p) end
 videoNet.OnServerEvent:Connect(function(p,cmd)
  if p==director and cmd=="proxima" and current>0 then
   task.spawn(goTo,current%3+1,p)
  end
 end)
end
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
-- ACABAMENTO: cada vertice traz sombra de contato (assada fora do jogo) e o tipo de material.
-- A malha de cada parte e dividida por material para nao ficar tudo com cara de plastico.
-- Para trocar um material, mude o nome abaixo (ex.: "SmoothPlastic", "Fabric", "Leather").
local MATERIAIS={
 {nome="Pano",material="Fabric",uv=.55},
 {nome="Pele",material="Plaster",uv=.18},
 {nome="Couro",material="Leather",uv=.5},
 {nome="Madeira",material="Wood",uv=.35},
 {nome="Metal",material="Metal",uv=.6},
}
-- sombra de contato + material de cada vertice (gerado fora do jogo, nao editar)
local ACABAMENTO_DADOS=[==[
Torso:XV5dU1NSUVReXl5dXFxcUVJSUk5bX19UU1dcX11dXVlVVVJRVldWWV9fUFJXWV9WV1VfXV9eWFZVVl1fTl9fTl9GTUdEQ0NCUF5YVF9fX05OUkFAUEdBVk1PT15cXlRTU1JNUV5eXFRTUVFQWF1eUl1fX19TVFRJS01LTlBPUUtRT0
9MXUxJUE9RUlJVV0tXU1YWBhQaCQISDBMWEwsYDQMUGRMVDQYICwgKCQcPDw8TFxMMDhITGxMFERcXDhseFB4eEA4ZHhkZGRkZGR4eHhsbHh4eHR0dHR0cHBwdHBwdGxsbGh8ZHx8fHBsbGRofGh4dHx8bGx8fHhoaHh8bGx0fHh0fGhoYGR
gYHR0dHBwcHx8fHx8fHh4eHh4eHh4eHh4eHhkcHxsYGBgbGhscGxwbFxsdGxIXHBoaExAaFBwLGRgYGBcYBAkIGg0JFBwdHRwbHBsdHB8cHxoaGhsaFxYXGBcXGRQTFRcTFxQVEx4aDBsSGB4dHw0TExMPDQ4PDw8MEBgJBBQMBwcPFAcNEg
oFCRESDw0NDBQTFBUTFAcJCQkJCgcIBgcJEwkHEwcGBAsKEwYZGhkVFBkICQkJCgoMDAsMCwsaGxsaGhoJCQkMDAweHh4dHR0WFx0eDxMZExQbGBgcGhEcGxoaGx0dHBwcHB0fHB4cFx8fHx8fHx8fHx4eHh0dHR4eHh4eHh4eHgwGBg4XEx
0UGRkdHh0dHBwbHxsaHxsaGB0cHx8eHx4eHRIYGhsXERwZGB0cGxoaFxgXEBMPDw4KCA4SDxYUBgkJGhsMDBoaCwodHRcaHRwfHx4dHx4eAAABAAAABAkNGhIRGRwbGBkVHh4ZHx8BARkBARUeHx8eHB8fHxoEAgMEEh8fHx8CAwQMHRgfHx
8fFwUEAwIdBx8fHgIDBgEBAgMfHx8fHx8RDR4BAgwfHx8fHx8fFxICCAABDxkeHx8fHx8fFwgOARsfHx8eFQECHx8fHwAMBRsfHx8eHBsKDBsfHxYPFAsAAgQCAwEGDhsZHB8eHx8eHh4fHx4fHx8eHh8fHx4VHQ0WBw0GAgMNCw0RHR8eHx
8fHx8fHxsXEBUbHhgdGBkXHBQcDxAEEgEBAQEAAQ0dHhYeHh8fHwEBEh4fEh8ZHx8fHx8fHwMCAwMfHx8dHwcDBRofHx8fHx8fFx8EBQQeHx4fHx8fHwwFBBEcHx8fHx8cExADCRwTHh8fHx8fHx8eGwoTBhUHHhwfHx8fHxIcHB8fBQsHGh
8fHx8MFwoeGh8fHx0GFB8BAQYeHx8eHx4fHx8eHh4ZExUVEwkUBQUFCAwIGx0YGR8fHh4fHh8fHh8fHx8fHxceDQkHCBceHR8fHx8UAgEWDAMBAAAZGRocHBwbHBwcHh8UHx8fHx8SDg8QCRoWGxoPDgwLBQgHCl8fXx8eXh8fXx8fHx9fHh
8fXx8fHx9fHx8fHx8fHx9fHx9fHx9fXx8fHh8fH18fH19fHx8eHx8eHR8fHx4eHB8fXx9OSUdOTUpLRklISEdTSkZKTklISU1MSEtGSExJTExER1lOCUhGR1BNTltRV0tRTU1MUVFKXlhWTVZOXVxNUE9bUV5QXE5MTk5MUllSX1teTEpKSk
pKSk5DREZFRERIVE9PTk9QUFBMS1xbW1xcXl5dXV0SGQ8QGhwTEwcYFRQZFxcTHRgWGhMFBAIIDQYCDwYIBw0EBQYOEg0SExQcHBgXHhEPDxgeHh4OBwkPChIGCQwJCRILFwwICgYJCAUOCAgKBQgHBAgLDQQHBBAICwUJEAgKDhMPGQgSEg
sRGxMTDwwLGRUXGBwSHQ0JHA4cGA0NChwSHQ8UGxoeChweBhMeFBUVFhYWEw4NCxsZCBMTExQMEwUHCAUHHh4eHgUKDQsNCwsJBAUDBgUGERELCg8REBMTDBwbFRgcHBkeHRwcHR0VFRYXEw4OBwcGDxIYGwkdHQkeDhQbHhQTGhkbGh0PEx
UcHhwUAwUSFBMTGBMRCwkKDA0cGxMUHx4RFBIeHhgaEhsVHB4XGBEEGhUGBAcCBwMCAwIOBQURBQkDCgsOGRELEB0dGB4dBwQFFRgFBQUEEwgHFAYVBAQJBgYGAwcGBAUEBwUFCAUJBQQBCQgHCQQEBwUFCAUEBQIFBgMHBAMFAQICAw4ICw
MBBQgFAwEAAwIBAwQFAwICAgEBAgMEAw4MDR0XGhAPDw8aGRkLCRgeCh4eCBMLCwUVGBkaGhcZGgsLCxobCRsbCw8MChwaFwgIDRsbCxgZGRQXDgwSEA8bGBsaGw4aGhcaGhkaGQsPCxIZGhcVGRsYGRoaGxoIBxYbExIaGhESGxscHA8PHB
4aGgwPHR4UFBQTExISEhAUEhISExASERIRBQMECAYJBwUEBQICBQQFBQUFBgYFBwgICAgIDQwfCwoJCgkJCwsfCQkKHx8fCQkJDAwLBwgfCwsfDAwMDAwLCwsLCgkKDAwMDQ0fDg8OEA0fDQ0NDQ0MDRYMDAwMDQsNDQ0ODR8ODg0MDA0QEA
8JCQoJCgkSEhIGBgUHCAcICAcGBwYNDQYEBAQGBgUGCAcICAgICAgICQcKCAkJHx8LCQkJCgoKCQoICAkHCQkJHx8fCgkICgkJCwsKCwkJCgoKCwoKCQkJCwsKCgcJCwsLCw4NDREQDw0NDQ0MCh8fHwwLCR8fHw0NDQoLCQ0NDAsNDg4LCw
wLCwsdHR8LCgoKDAsJDAsLCgoKCgoJCwsMExARHx8fHx8fEA0OFg8OHw8OHx8fHx8fDhAOGg4LHx8fHwoNCh8fFA4LHx8XFx8eCQgdDBQSDA8VFBMZHh8QExEfHx8SDA4fHx8fHw4KHx8cGhEfHwsKHx4fHxIMCx0eBxsSHh0LCBkJGhoFBw
QEDgkECg0NDhIaDQ0MDB0OHx8MDB8fDAwfHxAPEB8fHxESEw8fHxMSHx8fHx8fEBAfExMQEBAQER8fHR8fEQ4NCwoMHh4fDAkLDB8KHx8fHx8MDAsNHw8QDw4OHx8PDQ4QEA8fHx8QDx8fHx0QHw0PFwYICxceGBkbFAkdFgYbBgQODg0NEw
wSFB0MHh0ZGRIeGR4eBRsNDg4NAgMFAh0FAhwbBgYDBAgIDgoEAwEGBgUFAxofHRMdEw0NFggHChsaCg8YGhsJEQ4ODg8PDw8OExMSEhEDBwQCBAYGCAgfCggfCR8ICR8fDQsLCwsLCg0fDx8ODQoMCw0fDwwOCQoSBwgJBgkFBgYICQkJCQ
sKCgkJCx8LCgoJCwoJCAsOEQ0OHw0fCw0OCgofCgsMCwsfEx8UDBISHhETDw4NDxINHxIfEg0QFRoPCQQODg0fDAwfHxITFR8fER8PEA8PDwoKEx8fHw4fGx8fHh4NDgwMEhsHEBwWDQUKGBwSHRgRCRcdBggHHhoSHhQfHB8bHBsfGhkXEB
4QHQ8KEB0cEx0bGBgaEgoPCgoTCR0UHh8fHx8bGxgZFQ0KGxQeHR8dGBAbDgsCCB4dHx4fHh8PGRcZCwQXHB8fHxscGxUOCRkcHh8fHh8fGRkVCgsLChAYHhwfHx8fHxseGxIJCQwRDBwdHx8fHh8cGhsaCQ8ODQsSHx8fEAYJCBYTFgcbHx
4fHx8fHR4ZEg8HERILEQgFGx4fHx8cExQcDgMDHx8fHx8XGQUDAwQEFBwUAwMVHBAfHx8fHxsKEhMbHR0eHxwCBx8fBgIGAg0UHgEdHx8fHx8dHh4eHh8cFx8fGhAaHh0aARsbHx8dHh0fHh4dGxsbHB4eHhwfHB0dHB0aGhsbHhMUFhscGh
saFxYQExEUEhoWGwwOERQbDQ0GEhIRERAPEBoKBw4cHR4fHh4KHh8eHh8eHR0eAhAFBwQfHR0bGxsGFQMQBx8dHx0eHhkXHBEWEBARCw4FBRccHR4cFBYYEBQLCgUZBR4cHh4VBwkDBwoKCQkKCgweBwwKDhISGhsKDRkbAh8XDQ0EDBccGR
wZHRsTGB0eGxYeDwIHCA0cFhgXHVwUERwUHVxaXF1VWwxPREFdX1ZeUVdYV1tcXl1bXFxeX19fX19fX19cW1xaGENERkdSRltbXl1aWlpWU1dYVFlXXl5dW11fX19fX19fX19fX19fREZVSE8UWhBDQU5KSVVHVVJaWxlXWlRSXVNcUllQV1
ZWGVdSX1hVV15QS05MTE9YWl4dX15eWlhVUlcMWVRdW1pdW19fX19fX19dS0pITkxNTlhLXFleXh5eX15ZXVlbWVJTVk9UVVlcXVtcX18fX19fH19fQkNOSERJTEdMSk1OUVBQTFJTVlxbXVcYWFxcWVdNUVRYVE1SVlNWUVVfWFhWVl9XUV
NKH15aW15fX18fX19fX19fX15cTlNaUUpURlJJR09HUUpTXFRdWUVGX11IXV9eXl9OTFFTXlJMXkNGUkRJRVBOS15LWUlXX11XW1tFTF9VQ0RQTkVETlFMU0ZLSE5FQkNJUUhHRU9bRlBdXk1TWFJeV0JLTEZMXl5TW1paVVxfUlpTWFlUWF
RRGlpaW1BZX19ITEtNUVZSXB1VWFhXSEtKSkZJSUdIS0pJSEkHRklKSkYESUlLRkNGSktLSUhaV1lcX19TU1NZX1lXXFhaVF5TWFVXTVBfX11dXl1dXl5TUU9RSk9QS0xPSkxKUk9IWFtQXlxRUk9cXUxRUUdXSFVLX1hfX01ZU0VZSV1ZX1
9fWFtfT1tPT0VbWl1fX19fQ1FRXVtaVVxaEg0UExQTGRQSCQwJFhQVDBAHEAcXFRUZGRkXGBkXGhcRDhkVDgwNFhUbDQwQDg8VERYQFQgSFBQYGQkICR8fHxMWFRofHwwSDR4fHx8fDBAMHx8fGxsbHx0fGhwaHx8fHw0NDh8fHg8MDh4eHx
8XFRgeHxcXHR0MDAoVFxIRExINDgwRCxAIBwgQEgcJCQ4PCgwLDRELDAkLDQsPEgsOCAsIEQoQBwoIExAREgoNDRYSCwwMCwgHCh8fHxUWFR0fHxAOEB8fHx8fEQwRHx8fFBcVHx8fFRYVHh0fHw0ODx8fHQ8OCh4eHx8ZGRkaHxkZHx8SEx
UZDBkZDRYXFxYRDhcIDxgbGhkfHxobGBkfGxoQEA4SDQ4TEQoODg0VCwwHDRgeGB8fGRgXGB8XFhgTEw8NDxoQFQ8NDgsMDQwPDxwSEhYRCxAWDhgNEggRCxoXFBsLGBgZEA0OFBceExkfGB4fHh8eGBgdHxEVEBsbHR8KCAYMEwsPChALDQ
0MCAYDDBAODA8LCQwNChYSDxsZHB4YEh8fHxsbGB4XGh8dHw8LERQOEQgIDRIZFQ4ODRUQDhANGBYYEA0NFhkaGg8SERIPGhYREQ8THRUPDxEPEhYPDAgKCREKChYYDQ0NHhwPGxQcGh0UFw4dHR0dDQ8VDA0MEQwLEgoGEw8MGRkeHhMVEh
gWGx8VHx8ZGhcYHR0fHR8fHRQPBAwJEBobGwwaChQMCgkfFB0SHRAbHRwMHg8XHwoMGQsHEwgNCA0MDAoMEgofGBwOHgwWHxYPHRIYHRQOFhMXFhMKDRodHx8aHw4SDhENDBEMBx8fHxgfERQYEw4PDw0PDB0XGxgYGR8fHw4MCwofHxATFx
8fCgsPChATHQ8RGg4KEBAfFx4dHQwKBwsNDh4cHx8THRISHx8fHwcHBwgICAgICAoKCgoKChcQERwXBxsICQkNDQ0ODg0LCwsKCggSDAoSDxQHDAcPDA4JDQgQBwwKBw4LDgwKCQoFBAQEBAMDBAMDBAMDAgQDAwICAgICBAIEBAcFBQYFAQ
UEBAMECwMPBAYHBQQGAwcGDQYFBAQIEAwTBQgWFgQICAMJEQcIEwYIBxMIBxgYGBgYGA4ZFxUMDRsKCBcWEwgICA8YFhgPGR0dEBsOHh0QDw4NDRIREBISEhwPHRwNDRwNDxASEBAQFBMTExMUGR4eDBALCgsMFQweHh4eHhgZFxkaGhUVFB
MTExISEhISEhQTFB0dEBgZGRkSHRodGxAZGhUfHh8QHhEZGhoaGxoaGhkaGQ4NDRoaGRkZGhkQGRofGR8ZGRkZGRkeGR8fFxkeFxoZGh8ZGR4fHxkfHxkTGh0fHxoZHxkaFxkZGBYYGR8YHx8fHx8fHxUfHxoXFxcXFxgfHxkTGR0TGBkfHR
ofFB8fHx0THx0fHx8ODg8ODg4ODg4ODg4ODg4PEA4ODg4PDg4QDxEPDg8aHh8fGh4bGhsfHR0ZHRwYFRkfHhYfHh8fFR0PDg4ODhkbHh8fHB4bGx4fHxseGhwNDQ0ICAgGBgYKDg4cGBkFBgYIDQwNDA0MDAsNDg4ODwcOCw4LDhAGCQIJDA
oLCAsLCQYFBwcFBQcHBwUFBAICAQQEBAIBBQMFBAgFBQgEAgcHAgcIBAsFCggGCwIIBwMGAQoGBAIJBBIFFQYEAgMEBAMEEQMDERMXFxYXGBcXFhEDDwkRBxcYBwgKGBsYGQYZCw0aGxoJDhwLDxcXDwsHDhkZGg4YHR0JGxoGCx0LCwsLDw
4PDw8PHg8dHQoNHAkNDQ0MDAwTFBQSEhITHR0JFAgJCQcUBx0dHR0dFhYVFxcXExQTDxAODg0NDw0NEhESHR0OFhcYFgwMDxIQEA8PDw4ODhkaDRgYGBkYGRoaGhkZGRgZGRgZFxcOFxofGR8XGBgYGRgfER8aHxAfGxkdHxEaFxsfHh4YHh
8YHhoZGRgaGBgYGRkZFxgXFxkXGB8eHx8fHx8fEx8fGBUXFxYXFx8fFhEXHBEXGB8cFx8QHx8fHBIfHB8fHwwMDAwKCw4NCw0LCwsMCwsMDAwMCwwMCgwKCwsLChgeHx8YHxkYFh8dHhAbFxQbHxcNHxIfHR8YHxgMDA4MCxUYHh8fGR4ZGB
4fHxkeFxgMDAwODg4NDQ4EBAMFBgUEBAQICAcFBQUNDAwNCg0NDQwMDAwLCgkLChUJCBQTCQkUDgwYFwYVEBkTEw4aEA8JCQgKCgoKCggICAgKCgkKCgkICAkLDAodHhwcEh0RGx4cHBYUChgcHBYOCQkdHRoWFhgWFBYcER4XEREfHBEdER
4YFhEeGBAWFxcLCQkIER0dFxEIER4eHhERHhAJCAkJFhcdHQsYEhgYHR4YCw8cHRcRCh0XGwwWChYeHRgZHR0fHh4XFxcYGRkeEh8ZEhAXDQ4NDw8NFxcXGBgYFBQUERERCwsLExIREBEQFxYVGBcYBgYGBAYGBgYGBgUIBwkJBwYFGRkHCQ
kLCQkZGRkaGhoYHBgREBAREBofGR8eEB8THx4TGR8RGRkZCwwLGR8OGR8ZDh8bHh4SHxQfDh8ZHxceGR8ZGRMUHx8fGxkVHh4eHhkeHR8dGBkRGR8aGRIaHhoUGh4fHhofEhoeHhseDAsaGRoZGRoZGRoZGRkdGh4PGRkeFh4aFRkZGx8WHx
8WFh8WHh8fHh4eEx4eGRMMDAsfGhseHwseGx4eHhMeHx0eGx0eHRIfFh8eFxYfFwwLDAkLCgwMDA4OCwwLCw8PDwwMCx4eHgodChkcHhsODBYQEBAODg8EAwQGBgUHBwcJCQkICQoLDAwLCw4ODgkMDAwMDAwMDg4NDQ0ODQ4NDBAPDxAPCw
wNDA0MDhgYFg8aFQwNDQwODg4NDg4ODgwcHxsVFh0dHhgdHBYPCx0PEh4dFREfEhwTHxIYHx4cEREfDh4YHh4YGB4eHREbGBEXDh4YHRkZCxgeHh8PGh4QDAsLDRkWHh4NGBQYGB4fGAwYHR4XDA4eGBwNFgwZHh4YGR4eHx4eGBgZGBkXHh
sfDxkREBAREhEaGRkYGRgXFxcUFBQQEBAUExQTExMYGBgaGhsICQgLCwsKCgkLDAsNCw0MDQ8PHBwOCwwPCwsaGhoaGhoZGRkTExMUFBofGh4eHxofEh8aHxEbGxsaGhoPEBEaHxMfExsTHx0eHxQfFR4SHxkfDx8ZHx8VHx8fHBoXHh4eHh
8eHhgfFBkZGhoaGhoaER8aFx8VHx4eFRIbHxIeEB4aFRkXDg4aGhoaGRkfGxobHxAaDx4VHhoVGxobHxYfHxYWHxYeHh4eHh4XHh4aFg8PEB8aGh8fDx8VHR4YHh8eHhwdHh4SHxwfEx8YHxgPDw8PDg8QDw8PDw8PDw8QDw8QDxAfHx8JHg
kdHR8aEQsTExQSExISEhIRExMTExMSFBMTGBwcHhUdGxscHhwXFxwbHhweHh4cHB0bHBsYGBYWFxYVFRUWFhUWFhUWFhUUFBUVFRUUExMVFR4THhwUFBAQEBATEhAQEBETEhERERITExAQERAQERAQEBAQEBERERAQEAcQDBAIDAwICgoKEQ
oLCgoODg8PDg4QEBAXGBgWFhcaGhocHBwdHR0eHh4eHh4aGxsbGxsbERsbGBsbEhETEREREhESERARERASEhESBwkICgoHDQ4LDA4SBAwJBQQEAwMEBAMXGBkNEBIPEBQUCgsMHh4ZGhYTEhMTEBgZGhoaDRoZGhkZHx8MGh8fHx8XGRofDg
4SDg4RDg4QDxEPDQcFBg0MDA0FCAQHBgUCDQYFAhcXFxcEBQsYCRMYDA0PDQ0TEgkIBxwdFxcTDw0PEg8WFw8SEA4aGRgZGhgZGRoZFxcfHx8WFxgfDgsMDAsMDAwMDAwMDg0FBQYIBg0NDAwJDRYMCgwICgsICxwWHRYWFhgIGBYWFx0XGA
4PFhgUEQsTERcXBgYHBQkJCRkaGBAQHhoMGRgeHhgYGRoaHh4aGRkMGhkeHhoNDAsfDwwODxAOBAYHCQgKCQ4OCQ4NDQ8LDQ8ODg4cHRcWHR0eCxgWExYeGBkWEhIRGRgXFhEUExgaCQoLCwwLGhoYEhMTGRobGhAZGhkfHhkaGhoaGRoZGR
AOGxkeHhoPDx4PDxIPDxIUEhITExMdHBwbHhwdGRYVFhQXFRcUFB4QEhASERMQEBAQERAJDQgNCg4PEBgVGh0dHh4bGxscEhASEA8S:R1RUTlxOTU5EXl5SU19ESEdPUU9PT09HUlBQUVhVFhgUCxgNBBYZFBYMBgYDCAoJEBEQHR0dHh4QE
BkdHR0dGxsaFxcXHx8fHx8fHx8fHx8fGRkZGhkZHx8fHx8fHx8fFxcXEhccGRsbGRkYGBgdHB0cHB0fHx8aGxsVFRYUFBUfHx8PEA8NDQ0OCQgOFAcNDw0FFRYVFRQTCAoJCwoLFhcWGBkYFxkYGhoaHR0dHR0dDAcJEB0YHhsXHx8fHxkZH
x8fFxEaGB0cHxsVEx8QDQoHDRYUCAoWGRcaHR0AAAAYGhIYFxwfFh8fHwIDHB4DAh8fGw4BHx0fHBwEDwEfHxoSHx8fHg0TCRAQCwIKBR4EHx8eHx8fHwYQFAQQCh8fHx8cHBMXGxsfFRUfAwAAABUfHAQaHx8fAgQcHwIUHx8fDx8bHxMfH
x8SBR8fCBkdHx8BBAkfHx8dHwMRBRAdHh8fHx8fGwsYChofHx8fAAEBAx0AABodHRgeGB8dDxEeGAUUDh9fHx8fHx8fXx8fHh8fXx8fHx8fHx8fHhxfXx9fH19fVEpIUkxSR0dIR0lGSU5RTk5LR1dTS1tLXFVJXVZNTVhdX1JYUkdMSU5GS
1NLWRAdGhkbFBQRGA8XHA4FCwIDCwgGFxkWGBgZHhMMBwgNCQYEDgcHBRILFBoVHRwOExEeHRsWDxQWFAYNEhsREQoPBwUQDREGChwXGRAXCh0OGx4cHQUGBwUDBQQRCwYKAxgGBAMHBQcGCgYICBIHBQoHBgMDBwgGBAYJCAMFBggKBQMCB
gYFCQQEAwIDBAUFAgQDBQMdHh4eGh4dGhsNCwsJERscGxkaGRsaDhIQDA8REgocHBIcHBsbGxsbGxsaHBwLDQwQFhMfHR4fHxsQFhURER8eHh8fHxETDR8fHx8MDgoLHwwMCx8eCggSDQ0OGh8fHx4fFRAOHB8SDB8dDxENEh8dDR4eCAgZG
RoGDggEBQUECgcKDQ8QERALHx8fERESHxUTEx8fExUWExERExISEhAODhIRDxkfHhARCh8fHx8fFA4NEBEOEBAQEBAQDx8fHxAPHx8fEhAPEBAdHRsHBwUGDg0NDgYODw4PAgoZBwUIBgYKBgUEBQkFBwUEHRsLDQodGxkbGxsbGRkcHh8YE
Q8fHxEPFxMUDRYOHx8PHx4bCgcPDw4OEA0fDB8fHx8THx8fHx8TDx8fEBAQEAkfHx8fFA8QDg4ODgsHCRcdBggOHx4WHxsfHx0VHhgXHRwYDwwODBQfHx8LGx4cEBkFDR8fHR8YGxsXDggfHR8fHh8bHQ0IDQsJGR8XGh8DGhMDBx8DFB8fB
A8dHhoVGBkeHx8fHh4eHhYeHR4cGBkdGRMVHBoWDhkPEBEUDxgMHhoeHxseHx4eBREECAIeHR0aHAMUAxAKHx4fHR4LDRIHBRcaHREXGhkQGx4eHxEZHR0dGR0aGxgfHx4SHh0ZFhwUWFpbRkReXVpbU1dXX19fX19fX19ZWlxEF0ReXlpXV
FZeXl1cXF9fX19fEhRPS09MTFNcXl5eVhQRVFRaX1xfX18fX09NT11NX15ZXVpRVVVdX15fX19fX1xcXF9fXltbX15fX19fXhlSUFRHR01OWURDTkhdTVNdUkVNX15fXl9JSUdNVFVTWFJDTFZGWFNfWFJMQ0pNUFFRWUdLSkdUTF5eX1FXX
V5dX1tTXF1fQ05bV19SXx9RU0pITU5LSklLR0peX15NVEZVSkZHXlpXWVxfX1RTU1pfW1ZcWFpVXlRZVVhNUF9fXVNQT1JJT09JTE9KTkxSUEpYW1JeXU5ST1xdTVJfWF9OTFtXSEVOWFtYUV1OTkVfUF1bWlVdCQwJERUTEwkRCRQTDxQWG
RkZGRcaFxYVEAwPFhQNDBAVFxcTFxQPFA0SDR8fHx8MEQwfHx8fHxscGx8aHBofHxEQER8fEQ8SHx4XFxgZFxkKCAoLCA4SDxUQDgwNDQ8KEQ0NDQ4RCQoJCxALDAoKDQwLDQwQDxAfHx8fEgsSHx8fHx8VFxUfFRYVHx8QERAfHxARDh8fG
RkZGhkaFw8KFxAQGxcbCxQfHhEfHBwYGh8eCQ0ODw8KDgwLDx8ZHxwfDw8OEBAPEBYMFxgQDw0WGxMPEhEWFBIREhwXEA8QFhUNCgwKCQscGh4dHhsHDw4WHx8WHx0fHhUOERkaGg0KCxIQHB8cDRAfCBcIDg0MEAwXCgoKDgwWHxcREh8RH
RkWCgwfFB8VEg8KDxEQERUODhoVGREcGxsfHx8ICQkMCAwODAkJBAQEBAEDDQcKAwgFCgMDBAEDAhcWFwsKERcUCwkRERESEhIeHRsYHBMYEBIREBAQFhUWFRQVGR4eDBALCwoLFg0eHh4eHhobGhMTFBMTEx0dEBobGxsfHx8fHx8fHx8YD
hkYGBgfHx8aGhobGxsaGhoGBgYGBgcNDQ0NDA0EBgMUFRUJCRQXEAkJEBAQERISHhwaGRwSGA0NEA0NDBUVFRMTExUdHQkUCQgICBMHHRwdHR0WFhYPDw8QEA8cHQ8YGBgXHh4eHx8fHh4eHx8fFRUVHx8fGRoaGxsbGhoaBwgHDw8PDQ0NH
BwcHBwcHR0dHBwdHR0dHR4dCgkJDAwLGBgYHR0fHR0dFxMRHRgbDRgLGB4dGBodHh8eHh8THhkTFxcXGBgYFBQUEhQTEhMREhIRFxgXGBkZBwcHBwcHCAcIBwUJBwkLBwkJGRsKCQkNBggZGhoZGRkYHRkTERIUEx4eHhkeHhsRHR4eHh4eH
h4eHh4eHh4eHx4eHx8ZGR4eHh4eHh4eHh4eHh4eHh4eHgwMDB8aGh4fDR4aGhoeHh4MDAweHh4HCQkKCwsMDAwKCggPDg8cHBwdHR0dHR0eHR4YFxgNGA0eHh4MCwwNDQ0YGBgeHh8MHh4eHhgbDxcNGR4eGBoeHh8eHh4aHg8YGRkZGRkZF
xcXFhYUFBQUFBUUGBgYGhsbDg4OCwwODgsNDQ0PDQ8MDg4QEBscDQ0LDwwMGhsaGhkaGBkZFRMTFhUeHh4QEREeHh8PHh4eHh4eGx4eHx8fGR8fHh8fGhofHx8fHh4eHxwfFR4aFR4eHh4eHg8PDh8aGh4fEBoaGh4eHhEQEB8fHxMTEhQUE
hQUEhQUEhQUERQUEhgcHB4WHBsbHB4cGBcbGx4cHh4eHBwcHBwbGRkYFhYWFRUVFhYWFhYVFxcWFBQUFhYVExMVFRQeFR8cFRMRERETExMRERETExMQEBARExIQEBAQEBAQERAQEBAREREQEBAJEQwRCgwMCAkLChEJDAoKDg8PDg4PEBAQF
RUVGRkaGxsaHR0cHR0eHh4dHh4eGxsbGhwaGxEbGxgbGxISEhERERISEhIRERISEhIQEQgMDQQBAgIWFxESEBEVFQsLDR4eGRYUEBwZHx8fGQ8PDxERERgfGhsaBgcNDAcVFxASDw4UEwkJCRwdFhAQDxkXHh8eHxUfGhsaCA4QHBwdHB0eC
AwdDRcdGRcYFBMUExgXBwgHBgoJCRkZGBMTHhoQHh4eGhkeHh4eHh4eHgwaHg4eCQwMCg8cHR0eCw0eGw0NFh4XGRkXGBUUGBoOCw0NDAsbGhgTFR4QDx4eHh8eHx4fGR4eDx4aHhAfFBQUFBQUHRwbHB4cHBkWFRYUFxQXFBUeERMRExATE
BAQEBEQCgwIDAwNDhAVFxodHR4eGxwbHBIQEhASEA==;Head:FhYWHx8fGhcWHx8fFRUcGhYaFx8fFR8fFxkZHxYfHx8XGRwcHh8fFh0fHx8XGBofHx8ZFhgfHxkdHx8ZGx4YGhwZHx8aHxYfHhgcFx8fGhkfHxsdHx8cHR8YHxcfHx4cGBs
aHx8fGRgYHx8ZHB8fHx4XGBsZGR8cFxwaGxYbHx8ZHx8aGhsZFx0fHx8fHBcaHxceHx8ZGRoWFx0cHx8fHx8VHRYYHx8cGx8fFBcZFR8fHhkXHx8UFhcaGR8fGhgfHx8dGBsWHx8dHx8YGR8eHxkWHxYfHx4eHRcYGBoXFx8fHB8fGBoVGRY
UHx8fHhYcGxgWFxcXGR8fHB8bHB8fHxsfHx8aHh8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fGB8XHRkcHR8bHx4dHx4dHx8eHx8fGx4dHx0fHx0aHh8eHxweHB8dGR4ZHxkeGh8fHx4eHRwcHxoZHh4eHB4cHx8eHB4bHxg
cGh4YFBgfFxUVHxoeGxwcGhwcGR8dHR0fHx8fHx8fHx4fGh4fHR8aGx8fHx8dHR8fHx8fHxAREB8fHxAQER8fHxMfHx8XFREfHx8TGBoUHx8fHxIUHRwcFw8PGBEYEhoYHw8fHx4YGxsdGx8cHRsdHx8fHx8fHx8fHxURFRQfEBASFh8fHxc
fHx8fHxsdHhoeHx8fHx8fHx8fHx0fHx8bHx4fHx8fHx8QHxIbDx8OHQ4ODg0NDQ8NDg4PDQ4ODhAODRERHxANDg8OEBAQHh4eHx4eEB8QER8fER8PDxAeHh0eHh0eDw8SEBETEBAQHxwPDh8dHh4QEBEREA4PDxESERAREB4eHg8QERIRDws
aDh8YER8fHx8fHx8PEB8REg8REQ8RDxEQEQ4QDw8NDRAREQ8NEA4QEBEQEQ4PDhAPHA8QEA4ODQ0MFxcNFxQUExUXFhgWFhcNDQ0NDhUeEhAdHxwcHRsQHB0XGxcWFhYXExQaHBwZHxwODx0fHBsMDw8ODg4WFRYVFhUYHRYYHR4YGx0dGBs
eGBgPFRUfGxkfHBoYGxgaHx8fHx8fDx8SEA8QEA4fHx8fHx8fHh4fHx8QDxAQEA8REBEWCBYaHxUVFhITEhISEhASERAQEBETExAPEB4eEBEPEBAQDxAPDxAPDw8QEBEQEQ0NDR8REhIbHxAcHw8cHxMcHhoVEx8aHx8YExseEg0OHxMPHh8
UHxQXGBQUFRMTExQUFBISEhQUFBMTExITExMTExITGhgYGBoaGx8NEB8fHB8UEx8PFBQeHw8eGBkaGxQUFBMTFB8eExMfHx8dHx8fFRUVFhsWFBoUHxUfHx8fHx8fFBMTFBMVFhMUFBMUFBQUFRQTEhMUFRUSEhMSEhQTEh0UFBQUFBMTExM
UExISEhESERMTEhMUEhISEhESHx8TER4fHxsfHx8fERERGhofHxocGxsSEhISEhITGxQfEBQVHxESER8fHx8SExMTEhIRExMSExMTExMSEhISFBISEhEfHx8fHx8aExQfGh8YGxscHxobHx4SHx8fHx8fHxwcGh8cGR8fHxYZFh8UGBgXGRk
ZHRQTHw4ZGBUUFBUTFBQVFRUVFBQfGxARHx8bHxUVFRMTExUUFBMTHxUTExMTFBMUEhMeFBQUEhITFB8UFBITExQSEhISEhQTFBMTHxQUExMTHxUUGRYZFBcfFRMfFBMTGxMTHw0eFR8VHx8VHx8dEhYdFxcXFxYZGRkXGBcYHx8fGRkfHx8
ZGh8fHx4fHx8fHx8fFhsfHx4dHxkaGhoaHA4MGRgaGh0fHx8fHx8dHxgeHx8eHh0fHx8aHx4fHx4fHxweHhofHB4dHh4eHh8fHh8fHh4fGh8XHx8aHx8fHx8aHxofHx8fHxscGx8aGR8eGxoYCw0VFhcVFRQXGBcUHx8fHx8WHR8fHx8fGR8
fHx8WFx8fHxobHxkdGxkZGxoZGQ0PDB8fHxseHhkfHx8dFR4ZHx8fHx4fHRkTHxgYGRoXFxkaGBcODR4fHh8fHx4eHx4bHx8dHx8fHxwYHx8dHx8bHx8fHxoZHRsaGR4dHx8fHx4fHh8fHx8fDg0OEA4OHA4QHh8OHhEQDxEPERAQERARHx8
ZDxAQDw0QDA8QDh4PDxAZFxYLDQ4VFx8PEBEfHh4fEBAfFRITERESEA4RDxANDREOHxMTFBITExMTGBgUGRkUEx8fFBYfHxMVFBQVEhQSEh0UExMTERIREh8REhQfFBMfHxMSExMUEhASHx8fHx8fHx8XEx8UFBUUFBMUHhMUHhMfExQSFB8
TExMfGR8fFxofHxwbHx8dHx8dHx8dGwwOGxgeHx8fHB8eHxwaGhMfHx8fGR4aCxYVGBsfHB8ZGBcXHx8eHx8fHx4cGwwNDg4XGR8fHx8fHx8fHx8fHh8eHhwcGxwcHB8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHxgcHRkcGx4cHhoeHBs
bHhobHRwZGxkVGhkdHRUeFxkeFxsfHx8fHx8fHx8fGB8fGh8fHx8fHxUfHx8fHx8fHx8fHx8eHx8fHx8fHx8eHh8eHh8fHx8eHh4fHx8fHh4eHx8fHx8fHx8fHx8fHx8fHx8eHh8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8
fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHBwdHB0fHR4dGxsdHR0fGBkWGBoZFRoWFhcVFxYZFxkaGxobGhwbHBwdHhweFRscCBMQHBw
QBw8OHBwSDR0cFQsSFgkDCRQEEh0dDwocCxAeHA8dHRwNERwOBAcYHRwJFxgcDxgeExUdHREOHRsVDB4aDwcJGB4cERAUER4ZGB4VFhwdFg4dHR4TBAwNFRAQGxkfFB8QHhIdHhwdHREXHgwHDgwUDxIbBB4WHhAdEx0eHB0dEBQeDAoLFh0
bEwwXHhEWHhIRHRsVEBseGAkdGRcGCAUdGxMIERwdDxIRER0bDw4dGhcLHRcJCAkKGQQcExwNChwSERwcDB0dEAkcEgQMBwsbAxwNGg4HFxESHA4XHQsGFgwEDAsQAxoMFA0BEgoLGBYQGQwQGQMDDxcMCxEbEQoFFwkLHBoaGRAaDxsDBQc
dBQoVExsMDB0QFBsdDx0QGhwSHAIKDxoLCxwUDx4dEQ0SFR4YHR0TFBwHCBYcFhEcHRMMExQdHRoSHR0UHRkPBQgIFx0OGhAJHREMHREUHR0XHREcHRUEFBEUHAYSHRsRGxARERIdHB0cDxIWBA4GFhcYAggPGx0NBw0NExgcDBsMDgIOARI
CCxcbCQgXCwwbGQkcFwgNEgICChIRBQEWCxUKBA8OGRQbEgQXDwEFBQkHBgYHBgUHBwYGEgoHCQoJCAcGCQkMDAoMCgwKCQcKCQ8OGQwLCgUNCwkNDAwUDg0NDQsLCwwLCxQOCg0JCggKCAoKCwkNCgoJCgkKBwgFCwcFBwcKCQkMCgURBwY
JBwcHBgwIAw4HBgcEBgUGBAQDBBMFBQUGBQYDCQYGCwkFBgYGBggHBgYGBwcbCAoKCgsFBwcICw4aDAoLCwoKCRkKCwsMBwcKCgcRGQsKCwUFBQUdFwUGBggFBQUCBxEGBgQHBAIJDQUFBQQDAwAAAwgKEhAXEwsFAAAAAAECCAAAAQAAAAM
AAAAAAAECAAAAAAECAAAEBAAAAA4IBAQSAQMOChYYEwANGRsJABMbGxQaBAoIFBQAAAAEFwAOERcECRMWEgAaCA4XGxQEFAsAAAgaGRgbFxkXFhwdHh4fGB0WGxgXFRoOEA8MDA4ODg8RExYTFxMbGRkYGxYcFh0YGx0ZHR0bHhweHR8bHRw
cHR0eGx0bGhocHBscGhwaGxsZGxYcFxYZGBgZHB0UDxUVEhQbGx4dHh0eHRsXHBcbHBkSFA8NDBMbGh0cHBYcGxwcGxwdHx4fHBUTFRUVGxIMCB0XHR4dHh4dHB0bHBsdHR0cGRgaEBAPGBwcHR0cHBwcHR0bHRoUExwcHB0dGhwbHQ8XHA4
cGx8dHR4RFBgOEQoZHR0dHhwcGxwaGhscHB0eHg8ZCw4MDQkNChUeHh4eHx0cHBocGBkXGxkeEQUGCRYbHR4dHBsaGhwbFRgaHBwcHhwYBgQXExwaHh4dHh4dHR0eGxYMHAwZGgsPFRcUFhUQGhYcGxodHhwXCgkGGgwOGhcaGg0bHBccGx4
eHx8fHx8fHx4YFAQICxQHFhscGxscGhoYFRsWHBwfHx4YDxMPFBYNEQ0RGhgcGxwcGhYWDxoWGQ8QFR0fHh8eHgoVDxUYFhcUFRwcGhYdGx4eHx8fGBoXFxkVGREUExoaHR8dHh4cGBQRBxgRDxAQGBIeHx4dHRscGxkXERwWFB4eHh8aGhY
ZEhodHBwcHBkZExkXEBYVFRUbHRoeHh8fHh4eHhISEhEUGhwbGhwcHRwcHBseHh4dGBQXFBYMDA4LGxwOGBMLDhwZHAoNFBwaChsHDBQdHBEJDAoJHB0cFBcXEg0QHQwYBB0dDhEZHRwUHR0cHhYXFBccHhMbDhgdGRcXHBYfGh0dGQwVFxs
PHRsZHB8aHRsZDxQdDxQeHhkZHhweGh0dHB4aFhUcHR4PFBwaGR0WHRYZHBsYFBMeDxQbGhUYGhsYHhgeHBsYHBodHRgMExgNEBkbHBgaFwkODBAcGxMZGgwRGQoQGxAOEB0dEBAJDx0dHRYVCgweEwodEB0dCBQJCB0dEwkdHRMWEx0dFh0
VFRMJDh4UCg0eHhIVFxYYHh4WHx4WGBAaCA4cHx8VHxAbGRkLER8fFA4PHx8VChAdERgNHx8bFh8fGxcOEx0QER8UHx8ODx8fDw8ZFQoQHx8QHxUTEQsOHx8RGRAfHxkYEQocHh4WDw0XEAkeHh0dHRUVFxQeHRYUEwsKHR0LEwccGxUXERo
aFhMaGxsdFBQGDRMKCxAdHQgMHR0MEBIVCAsbHR0TEhMVDxEQHBocDhQcFBwSGhARHRAQEQ4WEhIGDBYTFhIXGRUcHBQDDgcKGRccFxUZFgYIFhoJDgQTFxcUGhgZHRUOEBIVCAwZGRMaGRwVGxITDhEbEhMaGRwXDxQbHRcOEx0ZGRcREhU
XHRgXGBkYHBoMFBcOFBsXHBIeEx4dBRcXGxYVHhISHQ8SGBgcHRwZGRoYBhAaDA4WHRwTGBwcBQ4RHgkUDxIYFBENHBsRHR4QER0SEhQWDA0eHhALEBwbDBwbGx0IHR0TDBQLCwwUBhYdHRUYFh0dEhQUDBAcHRYGEBQUGhkTHRwZHhQVER4
eEhIeHg8dHhMUHx8TEBAeHxMfEBISCx8fEA0ZHxQVER8fFBUUFx8fEw0dDB0eHQwfHx8ODh8fDgwfGBERCg0dHREeHx4dEh8fCxAQCwgYDwwdHRYeHhkWEhgXEQUIGxsIEQceGxEUExsUGxoSExIGDREJCQwaGhoaGwgMGBwNEhEJCxscGhs
REw8SFhoVERQQERgTGBkZEhoMExwRDxoLEhIPBRMQExgYGxcIDQsNFAcJFA4YFxYSGQ8JFhgKFQYSGhkWEhgZDQsTDQsSGxoPCQ0RFhcbHB4cHR4TGhwTFAwPHh4SFB4fHhMQERQTEhkXEx8eDw8dHhIVEhgaGA8RHB0XFBQdHRoUFBkcGxs
ZGwwSFxkdFRAPFR0YGBcYCQ0VGgYPFhUbGAIMGgUKFhgQGBMWAgoOFRUFFgQQDQoYFw4aGQ0NGxIRBwwVFAgLGxkSFxYJGAQWFhgZGhkECQwRCxQCFxAZEhgZGBcUFhIVDw4WHBYGDhsdExQUFw4NExwdFA0eHhIfHxETHxITER8RGxAfHxE
UER8fDw0fDxQSHx8XEx8fEA8ZFBEfHxoRHx8TEA8SFhERHx8QHx8QDxUREBIcHx8fHBAVDw8KHh0dCxgSGB4dHhwWHBoWFhIYFxAHCBobCxYFGxIRGBsaGRgRExYYFhQCCxAFCQ4WCxoDCxoWCxMPCA0ZGhANCwwKGAoPCxUXGAoODBYZFg4
YCgwLEwwWAw4IBw0GDgwLExMQCAYTFQ8TFBMOBwoSCxIYGBITGxEPCBIQBw8aGxsNDA0OHB0cEBUMFxgdHg8QHR4SDx4eDxETGRIeHhkVFxAPEB4eER8eEBETDx8RFhcaHh8RDhgWDx0RHh0eGhwbGB4cGxkeDhASGwoWEgoZCxUTGhkVERQ
TEAsYFRYPBxcXFRQWFRAOAwYFFRQMDxYMBgcGCxkZChkZCgobEBAJBwwOCQcbGRAYFBcTERISFQMIBw4IDwYMFg0VDxcSFBUWGhoREQ4KFBwQFQocEQsaERccHBodHhcaDhIYEB4eER4eDg0fEBMPHw8bEB8fDRUNHx8NCh8LEBgUHx8LHx4
ODxkRER8SHx8SDxQRHx8QHx8VDg4UER8fDhEbHx8QEA8cHh4PCgsZEhoeHh8dHhUcHRYdHA8ZEBUKExkdGhUZGBcaGBUGCxcRBxgTFRYWEgYJFxsNGAoUDg0GCRsPGwsZFAQEGAkNDQoZGhoMGBAKDhodGgoPDRsZBwYGCBAOEAsVGRgGCBk
YFxYSFRUUChoaDBQTGhwTExUXDBscFxcLGxsWGx0YFxkNHR4KFxYeHh0TEhgUGhoVHQ0dHgsYFx4eEhUYFx4fFxwLHx4bFw0XEhwdFBgaHh8THgweGxoWCRQSGBMWFRscGRIbDBkYGxUSCBIUFhQSFRYWEhITExQHFQoHFBMSExIREhAEAwY
REQ0OCA0EEQMJFAkNGBEZGRoYGBIPDQ4IDhEIGBUWEwUTFxQTCQYRDg8UERIUFhMSFBQIBQoUDRIVFxQVERIQChsYDgodHRASFxUYHR0YHhEdDxoXFR0eER8fDxYfFhYWEx8QHBUfHxEYEh8fDx8PEBkWGh8fEh8fEh0XFB8THx8WERkWGBI
fHxQfHxIRERgWHx8RFx0fHxwYHh8eHhYfHxYMGBQaHA4dHRYeHRYVGhcVFwgXCxURGBwVFhUXFRUWFhUTFgoJDg4HDRMUFxgTGAYJGQoTDxUIBxoZDAcFBgoSEh0cGQ8PBhAWDQkBGRkdGxYFHRkSDRgVAwEGEAAUGRELAgMKBgIHAQoGAwM
HDAwLCwUCBAgMCwoFBQYLCQUDBwkEBgkODgUGAQgSFRMCAhoTBQEIDxkbHh4fHx4eBQ4GDxkbHR4fHx8eDBUSFhoXExgZExQaExgUFxUWEg0VFAIdHh8fHh4dDAkDFhcdHh0fHh0eHh4OBBIUFRQUGRcZFxobHRwcFxcbGBgRGRYVFhYXHRo
bGxUNBxwcGgkcCA0GCggcDgsIHgsKDAoPCwwLCw0dDRQNHA0TDx0KCwkIDw4OCgoKGRsJHQwMDAkeHQkTCA0JHQcJCgwKCgseBhMQHwkSDgsMHx4KDAgMBA8GCAkICgkGBxwKHA0TFQkdHgQGAwEEGQIHAwQOCggcDQ8ZFA4REQsNDhAKDAw
NCBoJCBcNCgYHBgUGBQQECgUHHQ4eHh4ODh8YFBQfFAoMBggFCgMCHAgFDxoDBgkGGw8TEBMOChwQCRoECwcKGBAbCxMKDR0NEg8eDxMbFQ4KDRsSBQkDBhYCFAgFGQAABAECBgkJFhkeEx8RHxoUFxkWFh0eHhQcDRQLAgQDCAMYFgkLDAo
RFgoODw8PGxAbEQ4VDhQeEhATEQ8eHRsQFBMQDhASEhQOCQUOEAoUDAwJHBgSFxYRHREeFR8YHBcTERcfGhgVHhoQExcTFwgPDQkWDAsKBggHERgXERIVFBQZGxocFxsXHRoaHRcdGRceFR4WHB0XHRQbExoZGxMZDBoNExEIEw8EFQ4ICA8
GEgoLDBgbERMYFh4cHxwfGx0aGx8bHhobHBQbFBEREw0SDRIKGAwZDAcGBwcWHgMeHxcXFhkXGhsbHD09PTs9MDo8ODk1NS46Ki8+PDk4OTs7ODk3Mzw7Nj48PDc5Ozw7Ojo6PT0/Pj8+Pj8/Pzw+Pj4/Pz08OjI4Pj8/Pj4+Mjo5MTU6PDw
5PDo8OjgyNTw9PT07PDY1PD41OzgsLSw0OjY6PT0/PT07Ozs9PTo6Ojk4NzQ7PTMpMT49PT03Pj85MyoyNT08PDA5Pj84My4+Pj88Oj03LTQ9PSw+PT48PC81Ly43Pz4+NjU+Pzw9Pj48PD49PTs+PDcuOi8yMiUgIS0iLyAhJCA9OCAhICg
nITIrICAgNTAzICAgICAgISA/Pz88PCwyKTg6MTcrLygwJiAgICAiOiMwISIiLiI2ISEgMTc3MSgxNi81ODw3Oz07PT09PDc7MzAqOzs7PDw7LisuKCImLiotMC8pMjc2PDs8PDw8PT09PT09LTc7LjIxNyEhIzgzLDo7PDszLTo+PT08PDs
1NSoiOysrKSk0KDYwIjs0NDAyLTUqOTo4PD0mJyYwLDMsPjw9ODcyKjk6PCYuKjIuOzs4PDA0MSQvMzggNiEiISE2LyouIiIuNCciIiwoIiMkJDgwNCAiIiMjICIjISMkIiEjIismJyMiJSQlICAjJiktICEgJCEjICAgIiYgJTs+OTY7OT4
+Pj0+ISgnLCY5KCcgIiEgICEsPj8/PT0+Pj49PjQ9PT0uKzAgICE1Njw1PTk5OCkuLT45PTA9PjQkICAgPT07Nz8+Pz8/PTw7PTcyPj07Oj05Mjo5Ojg+Nzo+PD09Ozw9PDIgIDMxJD49PT0+PTI8PT0+Pjg1NTg7Oz4+Oz0/Pzw7Pj08Pj4
/PTs/PzkuOjw4Pzw9PT09PDw8PD07PDwmKD4+Pj4yPD4+PT4/IiM8OiQpJiAiISQiPj49PT49MjE+JiAgICAgIiM+Ojs0JjA+OisoMTw7LCo7ODYqLjM2Ni89Nz0+PTs6OjQxOz0yLiI8PT0+PDs7OjAvKzIwNzk5MjAtODg3PDo6OzEyMCw
6Ozg7Pz8/MzEzLTg0Mjs6OTMxOysoMzwvPT01Ojw9PDo5Ozs8PDI5Mjc7PDc5KzArLDY9MjE6NDcoMi4vLzk2OzQ1NDAzNTo4ICwgNTc7OS0vPDYvNz04OikrLzA7PT47PTg9NDc2Nj05PDo5OjUyODM6Pjs9PDg5PDs9PT49OTo5PT4+Pj8
5Ojs+Pz48Ozg/Pz87OTw6ODg4OjA0ODovNDM2NjI9NzQ0NDUsPDs9PD4+Mjo9OjUsLTQuOD42PD07PDI6Nzs7Mj05Oyk+PTs7NjI+PzkrMD4vPT09Pjk7Kjo0LTUsLzA7LTY+Ojw8PDw1Ly8+PTA0Mj06PD8+Pj47PD47PTc9PT09OzkxLzk
vKjYqKSw+Pj4hIi4iICAhKCUgISA2MyAiIyAgICAgISAgICAhICAgIC8oMDAjJCQgISAhJy0tLCUmNDQpKzIrIiIhISsiIiAgICEiISAiJCI9LDcqMTM6Ozg1Mzw8ODg5Pj0+Pj87PDs3LzI6Ozo1Pj0+PT0sIyIgICEhISMhISElOz08Pjg
1ODcyPDw2ODw4Pz8mJDs5ODs6Ojo7Pz8/JSMxMC8pLyEqNTExPj0+Pjk8PD48LCw5KCgrLS0zIzk4PCo3OS0kMCYlNTg4PSwzPDwsJysjOzw6OCUxLTk9OyIgKjE4LyAhIiAgODcyLjUiLTMpJCQjIiEjKyQkNDI2LywuIyEhISMhKyogIiA
oJiMlJSkiISUmJyAiIyogICcvISMhICMgIiAgID09Pjw9Pj0gJSEkJSAhISAhPT89PD48Pjw8Pjs8OzgyNTAtICAgICAhIDI4OzciITs8Ny07Njk6PC85OD49PDg6OTY1Mzg7Pjg5Pj06Oz45Pj4+Ozs7PD09PTo8PTwuMjUvICIgLSAiPj0
7MzY5Pjw9PDs8LDMsNjM4OD0nMCs8PDo9Ozs5Njs7Pj4+Pjo5OTk4MzU6Oz07OTs7Ozo8PTs9OD45MjA+PTcjIyI6KiQ8PT0rPT08PDw7OTk9Ni4+Lz4+PjkgICAgPSAiICA9PD41MDg+Pz80KiooMzY5NCs0NCwrOysyKC42Jzo6PDk7Oyk
8PDY6MzQ8OTs7PTw7PDw7OTc8PTc7OS8rMy4tNDo5OTo7Ny4sNTo3OS8tJjw9PDw+MjIvLjA0OC4qLS47OywqOzEpMC86Ozw6Ozc4NDY4OjA5NTc6OzQ6OjgyPDk8MS4wLis7LyMqLisuOTQwMi45NTEzLCEsMjc8NzY0NSwwPDMjMyo4MDQ
yMTA/IiAhISIyNT0xISEgISI7Mjc+Pj8+Pz4+Nzg7JjgxPDY3PTw3MTc+NzY6PDw2NTw+Pz0+Pzc0Mjw1Ojg4Mz4+NzgzLzE1PTE6NTMwPTIqPT05Oz48PTwyPjk9PiAgISE2ISE9Kz09PSwoMjU5Kz4+PTA3Mi8qLj09Ljs5Oj03MiAzNio
uKS0qMjoxMzkgICEgICAgICAgICI1ICAgID8hIisvNSs5ICAgISAgIDYqLSAgLTAhICEnMSwtJSMhISAgISIvPTkgMCcjJCUiJjMmJiM4ODs6Pjw8PT07PD48PT09PT4+PT4+PT4+Nzo9OTI9PD08Oz46MTQ5Nzo2Ozg0OTs3PTo7PD08PSE
iJCEoNyo9Oj45PD45PT09Mzk7PDo7Ojk3MT4+Njs+Pj8/PT8/Pz89ICAvPT0/Pz49PT0/PyQhOC47Oj8/PD0/Pz89PT4+Jz8/Pj4+KCIgIyQiISEgIiEgISIjIyEhICAhIyEhICAgICAhISEhISEgMzQpID8/PD49LzIoJSsnMzc4Nyg6Oyw
pIzMhISAgISEjICAgLy4gICAsISwgICAgICEjIiYgOz06PTo9Pj4jPDw8PCIxICQkIycoIDk5NzgnICAgJjE1NjY8PjorOS89Ojs3Ozs3Pjc4Oz00ID0zNTEqNTg7MzwzLzAxPDczOTw9NjA8Mjo5LzMuLjA9NzMpLSosMTo7ODUxKjkyLDw
+KSwtKzw+MTw8PjcwMjQ8Pjk+Ozw7PiogLzYnJSUuKy4qMiEhID0+Oj8/PisxNysiLCkmNistPDkmMDwiJyQjOi4vNC07MSUhOTs9PT0uKCsvLj8/OjgvLjwtMDEyLCswNTY1MiMlKCsiKTAtMio3MzQhITAsMy43JDMyLy87Ozk2LyMgOjs
3Pj08Pz8+PT0/MDEpKTQvNDY5Nzs6Mzg1My05PD48NDI4Mzw/Pj4+LCopLTQuLTEyLzcrPTQ2Nzo5OD4gICA/ICE+OT0nPSssMjozPjQ+Pj43KCg9PTw8Ozs5Ni8uLyo3OTUgICEgIiApISAiICU0LSAjKSctKSEqJyApIyAgISEhID8/Mzc
4ISEgOSIjNjk3MjY7OT09PDw9Pj0+Pj4+PD8+Nj49OC89Oz48PTo5Njs3Ojk6NjYxPDc0PDo8Ojc4PT07NjM4Lzw+Pj8+Pz8hIjw/Pz87Ojc/Ojs9PyUjIyQhNik1PD88Pz8+PD09OD09Pz4jPz8/Pz0+OT8wKyU1LDAqOTkwPTw7NyEgIyc
gITIgICAjICEkIC4iIiAhICIgIiQmJCYiNTg8PTg6Oj4mOzw9PC0lICknJColIyUlIyQhNjMzLyEnLzYvOzk0NzU3PT06OTEqODI9ODg0Nyo5Ozg4Njo+ODovNjw8Pj4xPi0wNTE6OC89Nz09PiwtMCw8KzQvNTw3Ly49PTo7PjA0MzM3ODM
9MDgqLT49Ojg3NDoxOzU2MDs1PDk7IjQoJC0mMCE+PjopLjQvICElPjwoMjk0Ly8vJCEnMSs0NSQ0MzcpJio0JzM6ISUvPTgtJCE6MTUzJzgzLC8tLD08OzAqKy8yMCozJywoKTQuKy4hLio4NS0sOTEtLSsqIDk6OTUtISkmICAiIjMkICA
gJSEhIiUhIiEkIiMhJCAlISEhIyAjICAlISEhIiElISMhIyEmIiMhISUhJSMuMyM1LDo7LjAlOiM1IiwjICEgICAgIiQhIiEhICAgICQwNjs9Pjs+Oj06JjMrICEgISEhJjI4NjMvKCEgIyAgIis0OTs9PT09PDs4MyApISEtKyAyLDc7NT0
9PDk2MC4wOjw6Njc7OzkyODk6NzIhIyMzOzo5OjgwICAgICc3OCU4NjQ3MjM+Oj00NT47PiQkOC8iNTc2Oz4wNzY1NjshKTQ8LTU9PiMhIjU1ODM9OzMxLj40Li8wIyshKCIhIiEkISEhIiEhICEgICAgISE4Mjg4Nzc6Oz4oLC04Oj0zNjQ
9Kyw1Njg9Pj0+Kyw4Pj4sOTktPTw7OjU1PiwuPj48PTw0NDAzPDs+Pjw8PDsxOzE2ODMtND4+OjozNCs3NDg1NTs1PT08PDUzOzs7PT07PDM1MzQ7Oj0yPj49PTI8LjY7MS4qOy4zPD4/Pz82PD4+Pj09PT89PT09PD0zNjE7Ozs9LzEzOzo
7NjU9PTQ2PTs4NTsxPTw8Ozs6OTo7ODU+PDw7Ojw7Oz08OTc9MTY7PDMyOjo0PDQ4Ozs5NzQyNzc8OzA1NDw8OTg4PDw6MjI9PTc1PD89PjU3Lj02Ni0qPTw1Nz0yNS0tMT09MzQ1Njg0Ojo6OzUzOTk6OTU2ODU1NDMpKSshJCAqLTY2NSE
jMjEyNDYhKSUoJzc0JiQvJyAgJjEiIiIlKDMzNyMzKCM4OTMpKyswLi88Oy49Pj06OjEyLy86Oj4+MjQxLjo8Ozw4NC88ODk9Mj08MDI6PT04ODw9Oy8tODo9PDw9PDU0NDExNjo7Oi40PTw9OjQ1OTk5PT00Njs7ODE0PTs7OzQxOzo5OzU
3Lzc9MCw5MTw7Pj4+Oz08PDc4NTs6Oy41Nzg3Ojo5Ojo2NTk5OTM5ODQ1NDk6ODkyMjk4Ojs2NzgwMjw3Mzs9NDEvNTU6OzQ1LCwyNDowMzQvLy8yMC42Oj45OTk5ODktLDwwOzk6NDU5LCc3NzYqKDc4NSknOjQzKjw9Ky89NDg8LzgqOzk
4NzIzNDAvLikvNzY2JjY0Myw3NyYzJCEkICIqLDAuJCEgISAhIS8hICknICcnKikqISEnJSAgICAhISEgIyAiICAxMio4OTQ+NTwxPjY1OjorPjs6PTU0NTAvOzw+PjszOzw1Nj02Ojo6MDs9ND0qMz0yPTo6NCwzNTggLSovOjouMz09MDY
xOys9MS4wMCw+Pjk+Oz09PTU7ODs2PDQxPTw7Njg7NDUyOjA9OjU2LScuPTEnLSAgISEg:HxwfHx8fGhkYFRkXGRcfHR0fHx8aGRYZGh8ZFxofGx8fGR4ZGR8fHhgXHx8fHx8XFB8aGRgXFxkWFR8fHxwXFxYfHx4YGh8fHRkZHR8YGBoXFh
cfHR0YHh8UHxYfHx8WFBcXGB8fHx8cHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx4cHBYfHx8YGR0fHx4fGxYdGR8cHRUeFh4dHRgaHx8fHx4eHR8eHR4cHx8fHR4fHR8fFR8eHxsbHB0dHhwfHxQeHx8fHh8fHx8eHB8fHh8XFxcfHx8TFRUTEx
MfHx8fHx8fHx8YGRkUFBQYGRkVFhcXFxgYGRgZHx8fGRofHx8aGh4fHx4fHx8fHx8fFxsfHx4cHxobGxobHA4MGRgZGR0fHx8fHx8eHhgeHx8eHR0fHx8aHx4fHx8fHx0eHRofHR4dHh4eHx8fHx8fHh8fGB8YHx8aHx8fHx8bHxofHx8eHx
sdHB8aHB8fHBsaDA4WFxcVFRUYGBUWHx8fHx8XHR8fHx8fGR8fHx8YFx8fHxkZHxodGhkZGhoZGQ8PDx8fHxsdHhkfHx8dFR4ZHx8fHx4fHBkUHxkZGhoXFxoZFxUNDB4fHx8fHx4eHx4bHx8eHx8fHxwYHx8dHx8ZHx8fHxoZHRsbGR4cHx
8fHx8fHx8fHx8fFh8VEx8fHxkUGB8fFxofHxwdHx8dHx8dHx8eGw0OGxofHx8fHR8fHxwZGBYfHx8fGR4aDRcVGhsfHB8XGhYXHx8eHx8fHx8dHAwODw8XGR8fHx8fHx8fHx8fHh8eHhwcHBwcHB8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx
8fHxofHxofHB4dHx0bHh4cFx8fGB8fGB8aGB8VHx8fHx8fHx4fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHx8fHh8fHxwcHxsaGRsdFxcaGBkaHBodHRwUFBUcGxcbGBoRBh4UFRcdGh0bGx0NDAceExMWHRscHh0YDB
4VFx0bHB0QDB4XGRwdGxofHB0RHhgZHR0cGh4dHRIeFxgcHB0cHhwbCh0PFBsbHhsdFRsOCQgdCw4cGxYYHB4JGgsOGxwKGxwdGg4FFxAPERoUERoZEwkGGw8TFBkXGhwUGAkdDhQbGxcbGh0cERQdHRwZHRUbDR4XGBseHB0dGxwOCR4XGB
0cGRwdHgodFRcbHRodHRQaEQsHFRAVFxkXHBoKDhUZFxwaDBUNBQUYCAgVFxcaChQBDQkJCAYPCggIBQ0dHRgLBwsWDw8LDBYPDwkLCwgQEggJFgsKDAkJBwcFAgQFBAYGBhMJBwoHCgUHBwwKChkHDwsUDAccHBYICgcBBQEEAgoFFQAABw
AAAAEAAgAABgkBBAAWFgQaCxIZAgAUAxsVCBQUABgYHh4XHhoSHBAVGhYdHBoeGh0dHRkdHxwaHh8bHBweGhkdGRsbHRoaExkdHB4bHxsYHhwcFxoeHx8eGR0cHB0YHBoeHhseHhsdHB0eCxkXEhwbGhgdFxkXExocHxwQGRUfHx8ZHBYeHw
8cGxgcFhgVFA4UFxUbHR0eHxUfHhofHx8fFRcYHBULHBQQHRsaExQcHBkbHRcXFBwaHx0eHh4bHB0dHBwZHB0cHR0dHBwdCBwLDx0aERANBgsUDA4MEgwSEh4eDxUfGxsVExQXFB4WHxITFxYbHhYXFBMVHxEVFhIUFBUeHQsdHh4UBxITGB
QZHB0aCgkKDRMMDx0eHhANEAwdGx4cDA8eDQ4OHR0LERkJDB4eHh4KDhQKEQ8REhAPDxAPDxARHg4MEhAaGg4fHg0ODx8fEhETHx8TCw0NDhwcHR4eHQ8NCRwMDBgbHQsQDxQcHAkKCRoXDwkWFRYdHBwcHBwJAw4NGxwLHBobCwwIDhgECx
MQHRUdFhwQDx0ZGh4dGxcUFBcPERAUHA0UFBATHhgcFBUaHBsOERgNDxgZDxgXFRwcHR4dHg4NDwoKCx0dHRQMDQkTExQSHR0YFhYdDxIRCxgUFBcPEAkKGBgcHhQXCQsJFAoMCRwcCgsOEAgbGxscGggGDBoRGBMaGQcLDxQJEhccCAcOGh
wdHR4dDQ8ODhQeHh4fGxkXFBUPEBEeHRQdHBQUGR0cDhEZHR0NEBAODw4ZGQsKExAQGwwHGhsaGhobEQsRCRkZGxsKDQ0bEA0QEBEbHg8RHR8fHx8fHx0PEhUWFA4fEx8dGh8fHhEPDwoeHR0ODRAeHR8JCBcLCg0dFwYMDA4PBw4IFRsbFh
kXBAMGEhUYBwoKDRkaFhoYBggMCwoJEhweFQ0QFRweHRUSDxwfERYfHBweFhEOExYPEQ0NEAwKGhkcDA0dGhkFBgkRGRQIFRUbExwTExwDBQgbBwkOHBsIChEYDQkdHR4OHR8fFhcaHx8VEBYfGxsQHx4fHx8eDgsOHh0fHRwdCwwYHRsaGA
sbGhsbGRscGh0aBAkGCRscHAsLDBsdGw8OCgwOHg8bHh4NFRMeHh0QEAwOHx4OERceHxAPCxAPDx0LDRwbEAkKHRUVDg4TCwwbGhgLBggKCBERBAQUDRMUCxkbFxsbFQ0QCAYSDBUaBg4XGAoHEwoYAwIICgoXDBodGRkREhARHR8fEA8VFh
IcHhwTHx8eFh4QFh8aHx0fFBQUFB8fEBMQHx8SFw4MDh8dHgwfHh4HFw0LFxkHExAYGRsNDQcHBwUGCAgaHBoMDgMaHA8GAhYFCQwCCwgFCgQPCBAKFAEFERwfHx4TGwgfHx4XFxoTExoSHhYYFAIeHx0dEhQCHR4fHB0DFxIZGBseHBwcGR
0dFhsWHQsNCxEdDw0VBRwIGg8eExIfExIPCxUNEhAdFRUVHRwKHQ0eEw0bEhodExANEhkRDh8dEwocCREUFRUWFB0dCw4LBA0GDw8NDhQODxgTFBsXHRscEBAUDRUMER4cFBYOFxsLHBITHBcdHBEHGxwOGR8aFhAbFQ0VEhccCQgEHBwfFR
0RHh4QFgoLGxYODhYbFxINHBwcHggcBxUEGxYLGxAeDQ8RFh0fCxcQDAweDwgaDRsZEhQSHAoLDQsbHB0NHw4dFhMRDBMVCAQGGR4WExMfHh8fERkfExgaHh8RChUXFxcaBwUFHgMdFxw7NyA6Pjo8ND48Pj05PD4/Pj0+Njs7MTo8MD05NS
04OT46Ojs+PjM9Pj4+PS80Mz49PTo9PT49OzE8OTQ9PD4oIiwgLSQgJSYgICEgNzo1KiMgIDw8PDw2Kzs8PDk9Ozo+PjwuLiAyLjw8OCowMTk+OjcmMTsrMi47ICE1LDQsLicoIiUhIiMhISIoJiUgISEoLDo8PTQ9PjIgIyIhIj0+PT09Oz
AnLjY7OzswKjw+MS4gNCEhID4+OTs/PyA6Njk8PDw9PT09PC4rKD0+PT0/PzoqKSMiJj4+PyAgIDg3LCo9NTM9PTs6ODo5Mjw0Oy00MjAyMD09MSk9PDw6MCkuOzo+PDA5MTUnMzs2NS0sMy83NTEoKDcrKy0pMzk6Nz06ND47Pj4+Pj46Oj
0/Njw7Oj47NTo2NjY9PT4rLDA+PjA3Ozw4Kzs/PDw6Pis2PDw5PT4yPjM8PjY7PT45PTwqLT8iIyAgICAgICAhLjQmNyUgITk8PS8sIyEhITo8Ozk4Mzw5Njw7OSMhIj0+Pz8xNzs/PDM4OjYmMDoxNTwkMiYyNzouIS4gICYjKCUnISEjIz
EnMSYmJCkiKyEiJjo+PiUkPjs6PDovKSYhICImOC47NzAqIDw6Nj4+OCQhISo9OTk+Mzk5PT07Ojg3NzIvPys+OiU7PT49PjggICAgICAhIiAhLzExOyo7PDQtJTs8PTs8Oz0zNjQvNTMwKD48PDUwLy4pLCwoOzc6OzoxKS4sLzo1MCwwLC
EpNzk1NjgqMzg4LjYsKicmICEjJSIiPTE/PjM7Pjw8PTg9OTA2OTMyODw+PzYtLzo0PD4+LTssPTQ1ND09PT09ODw8KysqOT48ND0+KjIwLDk+PT48IDU3PjI5LyAgICAiICAgMCAgICAgLSEwICEgITAoKiAhLSo1IyIjNDg6PT49Pz0+Pj
Q+Oj09Nzw6OCEmIDwgPjc/Pj8+OD87ISAgJSQiISEgICAhJCUmJiEgLiAiISAhISAhISAhISEtISEgIiAgICEgISEiISEhLCI8LjAnMC8mNTwwIC0lIiEiIDozICQjIiIiJSkgICEqIyElJD4iISQ8Pj43PDg+OyA9Pjs5PT0uPT0uMjQ/ND
wvKzo6NCopPz40Ky47ODUqKD0wPCwsLTw8Iy49OjggJzoqOTouIyokIi4rLywkOCw4PDE5PD86KC4vPTonLDQpLyozMDIsMy0hITQvKi00LCooOTo9PDs7Ozw8PD4xPjQ0Ozw3KjMpLTAxOTQ0NDc5Njs8Lz0zMT08Mz08OjQ9ID49KDo8PD
YvKjI5IiIgICAgICAsKSAuICA6ND4/PzI+PjsyNzkgPTs7Pz8gJiA/Pz0uKiUyMzMtPTYgNyAjJDghICkiISQgJCEgJyY+PTwmJSEjJSEgPT08OT0gPTcwNTkoMjstLzEsPDMzPjMrOzsjJjA1Piw2ID4/KiYvKDI3Lig7KTIzNDM0KDAqPD
QvLTAvIS0nLzEiLiwmIS4jIiAhICEgIiEiIiEhISIiIyMrMyI7JCAhISIhIyMhISA1PT44ICEgMig6ICU+OzUhICExLTw9MjY8OzY5OTwkNjo6MiAjNTo9PSoxPSEhJyslIT47JSMgISEmKiIkJCo0OTE6PDE+NDQ1OzkzMzM3MCU1Njc+Mj
w8KyYhOy8jISMiJycmJSQiIzQ5ODw0NToxMi0vLTA3JjI0NDEwKys3ISIkOSMhIiIiISIhISIhICEgICE7PT08Ojw7Pz8+PikrLzc3Nyw7PD45OjstLzo7PDw8Ozo5NzMsOjo8PT09Ozs5OjkwLjA7Ozs3NTguMS88OzY9PTw5Ojo7Ozo8Oz
c5ODw7PT4+PTc3OTg2Oz02LSo8PC0tLDw8NjY0OjU6NzI4MDAiICAgLCUsNTQhID47PD4+PjwtLzYvOys3OT49OTg4PT09Ozw0NDA8PT06OTY0NTk8Ozs3OiwtOzo8ODg2PDs8OjQzMjk4ODYzOTY5ODksLjg3Ky4tOTk5Mzg4Nzg3Oj00Oz
s4ODoqOTYpNi4oOCkqICEhIjUoLTk9Pj4+PDw8PTg4OzowOzs7PCwrOzk+PTs0Lzs6NDMzNz46Mzs0OTk3Oy4uMjMzMyAkNCAgICYtLS8qPj48OTQsODk8PDw9Njg1Njc4ODw3Nz43PT0+Mj4rKys8PSgoLyw6KzIrOCgrICEgICAiIiAlJi
Y=;Gun:T05GXVRZX1xfWlx6fllKUkFBQ0JCUEJaXl9fW01RZEdCQmdbX19wYUdOWExOV11PX15fU09fXk1SX35UT1lRW3NwS1RPVVVZXURKVklPUlNUVFhbXX9/XlpdTVlMWV5fXF5TX1pfXnBUXFRZWFBac05bS1BSUkpZTUxeV35RW1tUb
FFKXVNeXlteWXpTUVV/W1BLWn1cW05GXlpYWFJSTUxXX1xdX1daXX1dWVVbW1lTUU5cXVRTTVZRVFtvXk5ZUUpJSE5YTlBTd1VWX1xOT050T1leXl1WT1dfW11ZWlpbX3ZQV3ZcT3pbT1ZXSVRMXl5ZcXheUFtRc1hSfVleW3h4elxeUnV6W
05QV29cTm1STlBKTlVsbWptYW1NcGpOUGtGSUd0dVZsaWtsc09xTkhIaFtcV1dcWkpcVFlKT1Vfb3l+T1xXX1xaVVlTUnpaWlNNS1xdW19SXVlVWn9vXFNfXVtvWVtcV3VTVlVZX15Re3lcXFtbXF1bWlxbWll/XV5ef19eWUpZVlBZdk9YU
UxTX31cXX9KT1NUUkhNTXVQWVZ7clNWWlFbWVlXfGxaeFpaWHhbWFtXfX1/XFdbWFhYeU1dX19TUVVVSU5RVXFceX5/SEhKUVheV25PSlJXVG9yTFBRU1pXVlZZc1laVUpBQ15cXVx+XF5dW3RsTWNFaEdHRktNXVtQUl5KWU9bTE1qWlR5W
FFTSkpbfX50TklKXl9+TlRVW1tfXldTVnFPWV5cSFZSWllmc3dUWExeWFteX15fWF5dX39/Wl5XWlRbXl1eW11efVtbX19fdVJ3WFxYXV5eXV9bT1RZX19fX1ldX19aX3ldV1NfU19celxYXl9fXl9+XVlcXV1bXV9eX1xfVn5fX1t+Wl5fW
l1/Wl9fW39bWlpbX1hUVF9/Xl9fX19/X19ZX1pdX1x/X1hfX1xeX1xffV9YXXlfXn9+dl1/XXxef3pedV1ffF9eXV9cX19ff31fX19bVl5WW1lPf193X1l5c3tOZnFEalR6V1ZbeWlTWX1adFVzcHFYUlRaUFledE9bXldWcnJff3Bef1p6X
n9fX1l7fl1dWXpcX19fX19eX15eV1ReX11eXl1eXF98X3xfX19/f3t8WVtcfF56ellZXl5afl14WVh7VVl6XF93XFx9X15ff39zVlh0Xn59WF5XWHt9fUhobndzWV91ZFF6V1JpbURGV1J7d3FOeGVySFVSdVFUVm5yenNMeXh6VVVUeVlaX
H1deVNYal1XWV1cX19eanBVfll8WXVed158XFxaekxTVVNUeFRVVXRWeHB+WHhUd0ZVd1VYV11pb05NS0dOWFh1WFdZWE1ZW11HVX1dc1BNWVhaX1taWXJSUHFFSEhbXldNWUpPXVJ+Wk5cWFF/UFZZUnJyUXNRU0tQUE5SU1pOVlhkSE1KS
V1df1xeXl5aX1xfXl9YXl5dfX9eXl9/Xlt6fV9ffV1QTm9yX1x+XF9fX15XfVxbW15eX11Udl59RkZHR01OakpqZEpndnZaV1dSdUxUXl5de1pGRk1FSVBST1NrUkNSXE9UWVxbREFNVlJSWkReU0ZMSU1KS1xUS0pITU5LTUhHSEdGU0JQS
Tw/PzUvOTEiPz8/Oj4+Pzw9Lz8wMz0wOycvISI/Pzw3IiM5Pz4/JCEhIz4/PiUlKDszPjs4JC0gIC4/Pz4/PT4zIjclIzkuPDs+Pz8+PzA8Jj04OT8+IjkoOzU8Jjo9MjI3Jz0xOz88Py0+Pz0/Pj0+Pj8+ODg4NDc4OD8/PzovIyI2ITMiM
iYpLjk5PT09ODk7TYeQg4GZlEV+m1+cWYWYmJ6bn5+cXpdJhptInZufn5+dn56en1efn5+fn5+fn3+fn59fn5+fn5+fn1+fX5+fn5+fn5+fn5+fX59fX5+fn1+fn59fX5+fXp+fi02Ojp6cnp+fn5panp6XmZdfnZqZn5+bn5+eXp5/n4uPj
1+fjJKXnl6efp6fkGyKnp6fjW2PnV6dm5OUnV5+Xl+SlVZfXp+WXl1ef1+ZmV1fX31dXl6fn12eVJR0Xl90VJtef5ydTpNXQ4GClpSCgoSUm5qVk510m5yTU05Sko6dnZSbTpxUTp2UdVaShp9/n4hKS0tLjU6OTU2MjUtLn5+fn5+NnVGcT
Z2eR5+VVJ6fX3dYX19eXl+eVFNSk1lZk4KSgJNOj5FVlI5fXlVeX19SU1JeX1ZSX19eXl9fUlJdfV99fH9UUFJSe3tpdEJFRUNAZEFER0lHRkBkSklHSEpRRlJsTFJtTFVOdWV2ZGpLSUFmXlFeXVxKSUJJRUpDQ2VBd318bnRlY21xa3pjd
WV+f399fn9/d397aWZidm1ydnpweHt+f39pZGd9fnZ6bG1sYWBgYGF0aH5/bn5/fn5kY2dtbXx/fnd+f3F5fGl+en5/fn58Ynl3Zm92bnx3eGx3b21wf39/fn9/f39+f319fnF8anZvdnt3fHZ/fn9wcG9xf39/f39/f39/f39/f39/fn9/f
39/f39/f318fn9/f3d+fX53enl5f3l5f39sam9/b3tva3pvfX94enp/f39/d3lwaHRwfnR4f399fX9/f3V7d29ucn9+eH5+fXt/fnd5dn9/fH16fX99dHB6fnh2c3l/fn99endhZGxsfHpkdHdycnN2cHJ0fnx4e3lyfXF3cXNzf355enxyf
np2b3l5eW9zdXF5d3Z/f3d7c35vbnN0eXxwc318bnNrbWxxc3F6e21xc3h+cX11f394f3N5dG1saXx8c3t7fnl/cHR0ZGdnYXhhZGZlZ2lgYmNjY2JiYWNhYWFibmpxaWxyZGRnY2pwY2RkbW9xeHJ3d2d4dHJ1f297e3N2dnh6eXt5b3lwe
HV4d3Nycm5tY2NlbG5rbnFsZ2Rpb252e3Fvb29ub29vcW5yb39+cnFvcXBwcnRwcHBvcH9/fX9/f39/f39/f39/f39/f39/f39/f39/f39/fn9/f2t8fH9/f39/bH9/f39/f394eXNwe3d7fn1/f3h+e35/eHd+fn1ua3N0c39/f395f39/f
39/cnFkZGJiYWFiYmVnZGZjdHd0c3R4nZ5fWJFajIqOiISDS5JhgZuei5GLTI1cn5+fn5yfXV+eX1SdVUyWlV2YmF9fnY+NkE9QXJ9/X5+fn59fn19fX19fn5qdn5yen5+en1+fX55fn5+fX1+GRYNFiIRLTUtMjE1KiISFTk5fnZ+fkJ9QU
FJRkFGSj1BPUI9PT59/Xp9eXp5eX59fX5+fX39/fX1/bmtrYWFgY29vYm9hf31/f39/f39/eH9zamNjYWVqZmp8f39ue314fWNnd3x+e25wYn1zcmlif2Jib3l/eX9+f3tudWh+f39mdWZxfn59eXJ7f3xtfH51c3lsfXx/eXl+f399en9/f
391fXx+c3h7fX9ve3d2eHp5cGxtbWxuX19fX19UWlFLTk5ST0tKSkpRUk5RUVJVVFRTU1NfX15OXlBNXllMT0xPSUhLSktNUVRT:S1V+XVtJX19CU0tcRlFDel9/Vm9SQ052SVxPXl5bXVBbUFlQSVheTklTS1xVXF9/XF5XT1xRWFNUXVRU
WF9MU35RUUt0UH1fXHFdd1pefF9XT1FRWlBzUFJQWVNrSlV0cVh0c3JuWVFZW19dXll+W3pTVkpcTHVed1R6VUdZXV5dXUpVUHJZTlBfeX9aUlNNSHhQe1pPd15WXXpdXXpZTl9xUFBPcFpfb1FNVnRJSVVUcnlaUFtTdmtdT1VWTV5MXV5M
cFpdUVFGXlhRSklaW3RYXlpca05fX3d9XVtcXE9eXlVYWX1ZXE9aeFVdX11eWV9ZVF1fXX1bXVxeX1ZYf1l5Xn9/X19eXF9fWVtWf198XXtcVVlfX15ZfFdfX3tYeEV6UlhXVk1SXFp2eXdfXn9fWF9ffVtaX11XW1x+XFxaU1xbWVldXX92
eFlCeGdvV3tXbEZYUHV1VVJ3elV7dVlfW399W1FORFJuUnl8fF54WHpaV1pOcE1YWnhcX0tdUHN7U09Od1NIV19be1BUeFJYWFpWf3VyUU9RVFVSXl1ESVpKR1xdfl9dWVxff1tYW39dX19cX1tXX11dWX9YX1pZR0lrbWl6dVhXUnZUWVxZ
SkZET29aQVVDVl1HUltWT0xpS0tZR0tIQk49Pz4xJj8/Nys8PD8/KDsnJjA4PTk+IzAiPz8/PCwqOzw/Pyk6Ni4zOzohPj8+ODg3PyQlNDg8SJ1Hm5+Kn5+fn5+fn5+fn5+fn1+fn5+eS4xOnp6fn5+fRZ6MmFmen5qTmYqQnJCfn5+Lk45f
i5GOkG2Ln41sj59fn1+flFZVX1+XmZhfn15Uk3RVi4OYmYODgZudn56UVZRXm1RXVntMUJufn5+XmZ+fn41fUUxJlZidXVVeUFBTWVhYWYOBV1WaWF9fX3xffV59VFVbVFNUaWlKQG5BY21BSk9FSE9GZmZmX3tUX01tTEpAZmNLaUhvQUFB
QWZnfHl/f2hjeG5zen9+c3h7dn1/Z25oYWNocH97cH5/eX58eHRybm5+f35/f35uenV1fn9/f39/f39/f39/fn1/f39/Y35rdn13fnl1eWxzd21/f3Bsf2l8f3N/fn1/fn90c396fn98eX5/f2Fhb3R8eWZ4b3h5eXt9e3x0d3x8fXx5eXl4
eXl9fX1+fn58f3B/cXtzZ390Z25lYmhkYWJiY2pxcGhocHRyfHZwbX92enl4eHJxfn9scG1nbGxsY3FubXV1f3Bzcn9/f39/f39/f39/f3h2bnlwf3h0fnd5fG9ucW1zc3J1enBxZWFpel9fhVdPTIhNYZ5Wn5yXjY9PT5FfX19fn56fn5+e
nV9fn52EhIRLkkdTX19ffZNRUlJbnl5eX19iamN/f39qfnlta2V/en9/fX5/eXpif2ljanN+fX9/f3J4f3t4bX1/fH9yf3Z4e39yb21UXllOW05TX1ZOTFhN;ThighL:FBAdHA4YHB8fGRwVFB0dDw4PHR0dHR0dFxcXCgsLDQ0NGBcYFhYX
HBwcFR0bHh4UChgdGB8dGBgYHRoYHB0NERERDg8PDw8QDhAODg0ODg4OHR0dHB0dHR0dHBwcGhobGBcXFBYWFRUVGhsaGxwZHBwcHR0dFBQUFhYVFhcWFxkXHhIWEh0eDx0SHQ8cDh0QHRMREhcWFxcYGBgYGBwcHB4dHR4eHh8eHx8UFhIe
HRAfFx8bGB8eGB8aGxsbFhgZGR8ZGRkZGRoYGBgWFRYeGB4eHxkfHh8aHx8eGR4eHR4dHh8cHR8PDQ0fDhkPDQ0NDg4OCw0NDg4NEA4ODg4ODQ0ODQ8ODw4NDgwNDA0NDw0ODw8PEBARERAQEQ8REA8RHBwcGxsbGhoaGBkbGhkYGBgXFhYX
GBEUFBUWFhcVFhgYDw0REBMRGBYWGRkZGBYYGBgYGRkZGRoaExMYGRkZFxYXFxcXFxYXFxgXGBgZHh8YGxsbGx0dHRwcHRERERETERERERASExESExETEhERExARERMQERAPEBEQEBAPDw8RDxEPDxEXCg4YFhwfGB8RDw4OHR0cHBkWFBQb
GxwcFBQWFxgYGxweHhobGBgYGRcWDR4NDQ0NDg4NDg4NDA8ODw4SDhwbGhsYFxEWFhETFhkYGBkaExkXFxcXGBgaGx0cEREQERESEREQDw8OGQ8YCQoJWVkaFBkUVBQVFhgXGRkEGBgDCBgYGRsKFRAHEg8GCBETDgcJCFscHx8fERZZVxIc
HxweHhkWGxseHh5dHRhZGB0dXBwYGxVeHR8fHx9eHx4eHx4eHh0dHR0dHB0eXhxbHVtZGxkVGRYcHR4dHRleDxcaEg8PRRAQFg8JCQxGCAkJCAYICwcECA0UDxEVDAYYAksRCQYTAksIBQcDFA4NDQxSDR8LCQ0EBRQfGxUfHh0eHh4fGxsb
GR9YDRcVFhcUExMXE1QUHR0dHhgaGx4eHh8eXh8dGhwfXB1fHx8bHh8fHx4eVhocHh0eHx8fHx8eHx8fHx8fH18bHR4fHh8fHh8fHx8fHx8eHx4fHRseH18fHx8fXl8fHx8eHx8fHx8eHx8fHx8eHQ0MExYeHhsNFR9dHh4eHx0fHh8eHx8f
Hh9fHx8fHx8dHh0bHRwdHl4fHx8fHh4fHxodHh4fXl8fXxxbHx0fHx9fHl5bHFgdHxMTGh0ZHxsdGhsYHlcSHF0cXh8fXgkGGRoFGFIRExkSBQsFBwUIUwYJSwYMCwsGVx9XHRIdFV4aFFYZFxodHR4fHRweHRwcWR0dHhwbGhsdEhoeHRwb
CAgIVRMUEQZJBQUSEkcDFBERCgsFBEIDBx4eFxwaXRtZWRkYGx4cEx4cHBccXB4eHBsbXB8fHx9fH18fHx0fHR4fHx8fHx8fHF0fHx8fFR4fHx8fHh8fHh4dHR5dHR5dHRYfHx8fClQIFxcaGRoWDx1eXx8bHkYXXB1cHh8eH1wcGhZeGRoc
Gl0ZXF0cGx0dXRpcXB0fHx8bFx0eExNfHx8RGxsaGx4dHx8fGRlbGxgZGxoeHx4PHVATBRYXSwVDGhNdHBweXFscXhwXDhsYGFoZGhsaHR1LEQ==:HBoUGx0dHh0XHhwcHBsbHRwcHBwcHBkYGRkYGB4cHB0eFxwWHBwYGBgVFRUYGBgWGBY
dHR0TExMTExMcHBwcGRkdHBcVGBccEhJdWR0dDx0XEx0EBQcUGxwcHx8fXh4dGRwSHh0fHh9fHh8dHloZHB1RDBQNCQsLBgMISwlVQxkSGAoQDAYGHh1eHxhfFBcTHx4dHR4eHh4eHh1eHx8eAwsCER4cHl8fXR8fHx8fHx4fHx9fHx8fHx8
fHx8fHx8eXRwaHx5VFBofHx8cGx8fHV4fXh0fHx9fHhcJVxwdHh0IAwdNEwQfFVgTHlwaHh0dHRwdGRwbGBIWEx4FRAcFEAsNAxMfSxUbFxsbWR4aBR1fHh8fHx8fHx8fHx8cHx8eCQ0QHhwYRhwfHh5eXRwaGl0eX1wYGh0aGxwXGlsbHR8
eGxwfXFoeH14eHx8fGxYZGx0=;ThighR:ExMbExgeHx0dHhwdHx8QDg4fHx8fHx8fHBwbGhoZHBwcCAkJEhIRFBQUGhsbHh4eHR4dFB8UEB8eDx8aGRoaGhkfDRAOHx8PHh8NEA8eHw8eHxITEx8RHx8RHxELHx4MHhkaGRwcHB8fHx8fHx8
fHx8fHx8fHx8fHxcXFxcXFxgZGBcXFxgZGBcXFxEREREPERASERAOEA4PEBIQEBASExIQERARERARERMSEhISEhISEh8SHxASEBIPEREREBEREQ8PEA8QEBEPDw8ZGhkYGBgYGBcYGB8aHB4dHh4eHh4eHx0dHR0dHR4eHR0fHx8fHx8fHx4
eHR4fHx8eHh4dHR0bGxAOFRITEg4QEB8fCgwQDRATExIfHxcWGBcXGxsaHR0aGhweHh4eHh4eHh0dHh4eHh4eHh4eHxESExISEhITEhEQEBATExIQExATEhIQER0aHAkUFBseHRkaGRwfHx8fHx8YFxgXGBgRDxEOEQ4QERMVEhISGxIPERE
QERAZGRgfHR4fHR4fHx8dHx4dGBQQDA0PFBcWGBwcHh4eHh4eERITERMREhAfHx8fH10fHl8fHh8dHFsbHh8fHx8fHx8fHx8fH18fHR9fXx8fHh8eHx8fHx8fH18fH14eXx8fHx8fHx8eHRwfHR8fHx9fHx8eH15eHlodGB9fHx4eXB0aHx8
eH18fHx1eG14dWRgUFxsdHBUTVBhXGBYbGFUaFFYSGBYYEhYUFBQdXRcRDBUaGRoZWhIPEhERFRobHBlcHFwaBhAGGRcUFA0SFhAbGRYUBg4WFhweHVtQGBwMCQgOCgUQFA0BCQgHXRsUGhgXFBsXGRkXCwgYHRBUHBhfHx9fHh8fHx8fHx8
fG18eHh4fHx8fHx8fX18fHx5fHx8fH19fHx8fH18fHx8fHx9fHx8fH18fHx8fH10fHRgYGhgXGBYZGRpYHhlaHRoNExAUFxtaGxQSFhgYExNRH10VEB8THx8fHh8fHx4fHxcSFhpXGRscFA8OFBAWGxtXDRUKWhoaWk8OChwbGBoTBgUFFxE
TFxVSEg8fHBISFRAcWFcZGxweHgxNDB0fHx8FGx8cH1sfHhxfHwoKFhQOB1QIHl8eHh4eHl4ZGB8fHx8fHx8fHx8eHh4cHBAbGx0ZXRsWGRFTHR4UEhFaXVxUWxMXDhARDgNQBQxdHRkODg8QCBoWG0ULHh4fHx8eHx8fH18WH18fHh0fHh8
eHh0fHx8dHx8fHx8YWhZXExUWFVkVGhUYF1UbGBQVEVoXEFoWDBQZEBcZAgNFBR0bGBgXEhUfHxAdXB0dXgtfHh8fHx8fHx8fHx8fHx8fHx8fH18fHx9fHx8fHx9QFx8fHx8fHx8fHx8fHx9fHx8fHx8fChkNHx8PHFQYGRcbXh8fHx8fHxZ
YHhoVHx8fHx8fHx8fHx8fGRAeHxULEg==:HB8ZHB8TFh4fHw8dHRwNGRsbDxEaGhEfDwsfHgweFBQWGRkZGRgZGhsaHB0dFBQSHx8JDxMVFBUWFhgYGRsaGhwcHB4eHhISEhsRExkYGh0WDg8SFRkaHB4SXB8fHx8fHx8fHh8eHx8fHx8fHx
9eHx8fHR0fHx8fXx0bXR8fHx9fGFsbFhNSFwcTWBsUGxUZFRsdExEXVxsaWhMTDhAWGVkXRBBJBxIZDRtbGlFXBRcZFxZPC1QWBgUHWRxZVB4fHx8eHx8fHx8fHh4fHx8fHx8fHx8fXh8fHx8fFxVXFBYaFxtaGF9fHxoYGx8fHh8SGBsdFF
QUF00RVhwFBB4CFRIXBQtTSBsdGB8eHx5fD1YFHx8fHx8aHlULUBEVFAUOHx8fHx4XXx8fHx4eXx8fFBcUUxYXFxUfFhNXHBYeHglfHx8fHx8fXx9fGB8fHx8fHx8fHx8fHx9fH18fSRwfHx8fHx8fHx8f;LegL:X19fXlpaX19fX18fX19a
WV1YVFhdVF1eX19eX1tfXwpLTF5fXl9fX1scW1lKVlNfX19fH19XR05TUlwPW19fXU1fSkxfX19fX19fX19fX19fX19fX19fX15eXFleV15ZWF9WX01LT0pMSUtOXl1ZTElMS09MTVBPVU5LUE1VUUxNTE1QX19fX19fWF1XG19eXl9fX19f
X19fX19eWVdcWVdZV1paW1xcX19fX19fX19dV1hbXV5fXV1fX1pWWF9fX19bX19fX19fWVZaXl9eXFleX19fX1xYX19fX1xZVFVfX19fX19fX19fX19fX1pRVFhVW15dX19fX19fX1pfX11eVkpPS0hOTVdXV1ZXVUxKTVlZWEpQTEpaWFJU
UFNXT05NU09PU1hZWFZYW1xQWVdZWUxbXV1SSUtMWVhXWVZaSl5eXlheT0tLWl1cWl5MTE1bWlhRWF1eX0xVXlxeWVdWWV1fXV5bVldUU1deX1VPTFJTUk9ZVldYWFRSVVhYVUtRWVRaW1lcXVxOTktaUltcWl5OSk9OXV1fU1BYTV1fX19f
TFxUT09fWl5eXkxNX19dXF9fX05KUEtTTUxMS01XTUpYWldZTk9XV1paTExKTkZMSl1eX1ZWWFlVW1tbXF1dX19QUR4MEhQUEhsdHh8ZFxwcGh8fHx0VGRgcEh4dHxweHx8dHx0fHx8fHxMRHx8fHx8fHxscHBgYGRocGxgYFx0XFxcYFh4e
GBgWFh4fFRYVFh4dHRUdHh4SFh8fHR0dHR8fHx8fHx8eHxsfHx8fHx8fHx8fHx8fHx8fHx8fHx4YHRsXFxYdHg0PDQkICh4fGhwaHx8fHh8REREODg4HDQ8IHB0bHRsUCAgZGB8eHwMNEQMPEAQXFhcDRAtZXx8aEg8PHx8eHx4fGBsfHh9b
G1lSVRQfSAhfRwRHHBwcEg9HEh4eD10bGhseXR0dHh8=:X15fX11fXV9fX19ZUV5WWl9PCkxKVl9XX19fX19fT0hVVVlJX19fX19fX19XS05NS1NZU0xPX19fX19fX19eX19cWVdWVVdbXV1cX19fX19fX1lfX15fXlVfX15XV19fX19fXVN
RXV9fUFZWVlZUW1ZOW0xISVhdXF9dXlhHUUpLSlVUXV1YXlBWUFpaV09SU1FVVlNKXF1fT1xdXF9fX19fXV9OSVNMTFdaV1lWVVRUVFVTVVBUTFZRW0xJV1pdU1lXWltcWFpRWlVNXl5fGB0fHx4fGBUfFRgeHRsTHx8cHBwYGBkaHBsdFxc
WFhkWHh4YGBcWHh8WFhUWHh4eFR4eHhIYHR0dHx8fHx8fHx8eHxofHx4fHx8fHx8fHx8fHx8fHx8fHx4dGhcXFxceHgsMCwoKCx4fGx0ZHh8fHh8SERENDA0aGQMXGwwaGh8NEQ8IFgcaFRBPHx8fDAwPHx8fHx8=;LegR:V1hWVldWWVxeW
15fX19fVF9fXl9eX1laXVlKSklXUVZZW15cHx5fTF5fU1VdUx8fX0xcVFVfD1peXVRLVgpJX19fX19fXx9fX15fX19fX19fXl5dXlhXGlpXV19fX15VXllLTUhNSktNT1heX19MT0pMSktKTFFMCk5IUUpMTUtOX19fX15eWlpXV1dYXF1ZW
15fX19fX19fX11aXF5YXFhYWldeXl9fX19fXl1eXFxdV1lXXl9fX1dYWF9cXl9eX19fWVdeX19fX1dXVV9fX11WXlpfX19fX11YWlRUXV9WU1xfX19fX19fX15dWVVVU15fX19bX19fT19JR1JLSl5fXl9fX0pJTUtQX1tbV1FfXVVaUFBOV
VBOU15dXFlfXl5PWl1eXU1dXl9RS0lIWFlYWVdcTF5eX1teTkxLW11cXV5IS0lbWVhQV11dXk1UW1paWFZWWFxdW1tbV1ZVVFFPVFlYUlJNVVVVT1xXXl5fVVNYX19YTFFbVl1cXV1dXUtRTFtTUFxdW11QTE9PXlxdU09YS15dXVxZS1hST
U9aV1dXWUpKVldfXlZfX11US0lOSFFKSk1MTl5NSV1eX19PUV5dXV1IS0hPSkdIW1lXUF9eXV1XXV1bXV1dXVxOTh8VGwsOChQaFxkfHx8fHxofEhgWERwXHx8dHh8eHx8fDxkfGx4fHx8fHx8aHBweHx8bGx4fHx8dHx8fHx8fHx8fHh8fH
x8fHx8fHx8fHx8fHx4MDgwWGBwdHh4YFhgWFRcYHh0bHxcXGBgaHx8XFxkeHhYWFxcfHx8eHB0eHx8fHx4QEQ8YFxsdGx8YHxAfDw8PCgsMHh4eHgUGGwVDHwsVBRBYChxUGwkDHhwZBRobUhkXFlgWGBcYFxkUFx4eHx0QDQsbCAYPFRYMR
w0fHx4eHh4aHxMPCRQYWRVVUB4=:V1xWX11WVl9YX19eX1hbXkxNSVRTUx9fWl9QTVpXUlJaS19fX19fX19eXl5cW19YS0haUEtLVFFLT19fXlxfX19eXldaX19fX19XWlpeXVxfX19ZV1heX15eWldYV19fVVdUX19fXV9WWV5JX1tWWFlJ
R0lbXV5fXV5XRlJJTElVU1xaWV5SV1RfX19RVFJUWFlUTFxcXk9cXVtaWVpdX1hWX0tLUEpPW1pZWl5eXl5XVldXTlVQTE1XUF5ITVlaXk9eX15cXVdaVFtWTFpaVx8fFxEUGB8fFB8fFAwaGx8fGxwcHR8fGxweHh8fHx8fHx8fHx8fHx8f
Hx8fHx8fHx8fHx8fHw0ODR0eHhgXGBYVGRkZHh0bHxYWGBgaHx4WGBkfHxcXFxcfHx8eHh4fHx8fHx4PEA8ZGBsdGx4ZHxEfDxAOCgoLQg4HBVUbGhQHCVgIGg8cEw==;BootL:X19fX19fX1teX1pZWVZfX19cX19fX19fX19fXlpfWF9fX
19fX1dXXV9fXl1aXFpdX19fX19fXl9bXVldX19fX19fX19aXVhWXV1eX15fX19fX19fX19fX19fTV9fV19fVl9fX19fX19fX19fX19fX19fX19fX19dX1pfXV9aX11fX19fX19fX19fX19fX15YXV5eX19fXV9WXV5fX19JX19eXFZcV1ZNX
19BX19fX19eX19eWVlXV1dbUFpdW11fX19dXkdKR0xNT01ZWllNTkpYWltZTlVQWFhcXVBWVFBXXVlTTFtdXVJeXElIUFpWSk9OXVdLXk1MWFBNSltGW0xMSV9MTExMXl9eXltfSkpeXl5eX1xfX19MSktJSEtMSk5MTFddV1ddTE9SWUxMX
llQTE1aWF9ZXl9fX19fX19fXl5eXl5eXl5eXl5eXl5eR19fXFxGR0pRS0dTS0pXVlpbSUpaTVRfX0tMSkZM:X1ddX19fX19fXV5fX19YWV1fX19dX19fX19fV15cX19fX19fX19fX1ZfX19fX19fX15eWV9fX19fX1lfX19fX1xfXF1fX19U
X19JX19fWlxaTldXU1tdXUpfX19fX0lKTFZUVltaWl1dVlVMR0ZPXV1dSk1WVFdVXV5dXl5eTkxYSktcXl1KSkpYXl5fX19fXl5eXl9fX19fXUlJS1hWV1VUVlRTW1xUWlBKSU5MUkxXXQ==;BootR:WVhZXltfX19fX19fX19fX19fX19dW
VpXV11fX19fX1xfWFhfX11dWFddX19dXl1aVllXWFZdX15fXVxWV1ZZXlteX19fX19fXl9ZXFlfX19fX19fX19fX1dfX15eWV9fX19fX19fX19fWVxcXlpfXl9fX19fX19fX19fX19fX15fXF9ZW1dZWVxeX19fXV5fX15eXFZfXV9fV1dIW
lZdXl9fX19fX0hdXkxcQVhWWF5bXl9fX19dX11eWFtYXl9fXVxdSklFSlNTTUtRTFtbXFZOUV1eXlxMVlZeXl5aXVxTSFpdXVhRXl1GSU5aVktMTV1VS11LS1pWU09MXUxcTUxMXEtLS0tbXF1cWFtLS1xbW1taXFhbWktMS0lJSktJT0pIV
15YV15JT1NZS0leW05ISVlXX19fXl9fX19fX19eX15eXl5eXl5eXl5eXl5GV1hfX1ZfXUlLS1NIR1FISV1YXl5JTVpWV1ZZTEtISkc=:X19fV1hYXVdfX15fX15fX11YXVZXVl9dVl9fXl9XWFxfX19fX19bXl9YX19fX19fXl9eXV9bWFpZ
Wl9fX19fX15fX1tfXV9fX1hYWF9fXl1eWF9SX19MV1tNXVBcWFhVTUpLWFdaXFpaXl1UUlFQVUtdXl5JS1hOTFlJTlpbXFtYW0pKS1xeXklJSVpeXl1fX19eXl5fXl5dXlhWSElKWlZaXl5XV1tdXFdKSU5MTVBIWV4=
]==]
local SOMBRA=.70       -- 0 = sem sombra nas dobras; 1 = sombra forte
local SUJEIRA=.20      -- barra da calca e botas mais encardidas
local acabamento=nil
local function readFinish()
 if acabamento~=nil then return acabamento end
 acabamento=false
 local text=string.gsub(ACABAMENTO_DADOS or "","%s","")
 if text=="" then warn("[Husband] Sem dados de acabamento: usando o visual simples.") return false end
 local data={}
 for _,part in ipairs(string.split(text,";")) do
  local fields=string.split(part,":")
  if #fields==3 then data[fields[1]]={fields[2],fields[3]} end
 end
 acabamento=data
 return data
end
local function clamp01(x) return math.clamp(x,0,1) end
local function finishColor(cls,ao,r,g,b,pos)
 local shade=(1-SOMBRA)+SOMBRA*ao^1.3
 local n=.8*math.noise(pos.X*2.2+.31,pos.Y*2.2+.17,pos.Z*2.2+.07)+.8*math.noise(pos.X*7+.5,pos.Y*7+.23,pos.Z*7+.41)
 local grime=(1-SUJEIRA)+SUJEIRA*clamp01((pos.Y-.4)/6.5)
 if cls==1 then
  -- pele: a sombra puxa para o vermelho (como pele de verdade), com manchas leves
  local k=1+.07*n
  r=r*(shade+(1-shade)*.35)*k*1.03
  g=g*(shade+(1-shade)*.238)*k*.97
  b=b*(shade+(1-shade)*.217)*k*.93
 elseif cls==0 then
  local k=shade*(1+.13*n)*grime
  r,g,b=r*k,g*k,b*k
 elseif cls==2 then
  local k=shade*(1+.10*n)*(.9+.1*grime)
  r,g,b=r*k,g*k,b*k
 elseif cls==3 then
  local k=shade*(1+.08*n)
  r,g,b=r*k,g*k,b*k
 else
  local k=.55+.45*ao
  r,g,b=r*k,g*k,b*k
 end
 return math.clamp(math.floor(r+.5),0,255),math.clamp(math.floor(g+.5),0,255),math.clamp(math.floor(b+.5),0,255)
end
local function compact(editable,pass,g)
 local ok,clone=pcall(function() return AS:CreateEditableMeshAsync(Content.fromObject(editable),{FixedSize=true}) end)
 if not ok or not clone then
  if pass==1 then error("Falha ao compactar "..g) end
  return editable
 end
 editable:Destroy()
 return clone
end
local function mesh(d,g,pass,plain)
 local boot=string.sub(g,1,4)=="Boot"
 local name=boot and ("Leg"..string.sub(g,5)) or g
 local buffer64=script:WaitForChild(name,8)
 local raw=buffer64.Value
 if string.sub(name,1,3)=="Leg" then raw=string.split(raw,"|")[boot and 2 or 1] end
 if g=="Head" then raw=raw..script:WaitForChild("Head2",8).Value end
 raw=assert(string.split(raw,":")[pass],"Dados incompletos")
 local Enc=game:GetService("EncodingService")
 local buf=Enc:Base64Decode(buffer.fromstring(raw))
 local nv=buffer.readu16(buf,0)
 local nf=buffer.readu16(buf,2)
 local info=nil
 local fin=not plain and readFinish()
 if fin and fin[g] then
  local ok,decoded=pcall(function() return Enc:Base64Decode(buffer.fromstring(fin[g][pass])) end)
  if ok and decoded and buffer.len(decoded)==nv then info=decoded end
 end
 local positions,rgb,cls={}, {}, {}
 local offset=4
 local min,max=V(100,100,100),V(-100,-100,-100)
 for i=1,nv do
  local v=V(buffer.readi16(buf,offset),buffer.readi16(buf,offset+2),buffer.readi16(buf,offset+4))*(scale/1450)
  min=min:Min(v)
  max=max:Max(v)
  positions[i]=v
  local r,gg,b=buffer.readu8(buf,offset+6),buffer.readu8(buf,offset+7),buffer.readu8(buf,offset+8)
  if info then
   local byte=buffer.readu8(info,i-1)
   cls[i]=math.floor(byte/32)
   r,gg,b=finishColor(cls[i],(byte%32)/31,r,gg,b,v/scale)
  else
   cls[i]=0
  end
  rgb[i]={r,gg,b}
  offset=offset+9
 end
 local center=(min+max)*.5
 -- uma malha por material
 local groups={}
 local function group(k)
  local grp=groups[k]
  if grp then return grp end
  local editable=assert(AS:CreateEditableMesh(),"Memoria de malha insuficiente")
  d.pending=editable
  d.extra=d.extra or {}
  table.insert(d.extra,editable)
  grp={mesh=editable,map={},colors={},uvs={},faces=0}
  groups[k]=grp
  return grp
 end
 local function vertex(grp,i)
  local id=grp.map[i]
  if id then return id end
  id=grp.mesh:AddVertex(positions[i]-center)
  grp.map[i]=id
  return id
 end
 local function color(grp,i)
  local c=rgb[i]
  local key=math.floor(c[1]/4)*4096+math.floor(c[2]/4)*64+math.floor(c[3]/4)
  local id=grp.colors[key]
  if not id then
   id=grp.mesh:AddColor(Color3.fromRGB(c[1],c[2],c[3]),1)
   grp.colors[key]=id
  end
  return id
 end
 local function uv(grp,i,axis,k)
  local key=i*3+axis
  local id=grp.uvs[key]
  if id then return id end
  local p=positions[i]/scale*(MATERIAIS[k+1] and MATERIAIS[k+1].uv or .5)
  local u
  if axis==0 then u=Vector2.new(p.Z,p.Y) elseif axis==1 then u=Vector2.new(p.X,p.Z) else u=Vector2.new(p.X,p.Y) end
  id=grp.mesh:AddUV(u)
  grp.uvs[key]=id
  return id
 end
 for f=1,nf do
  local a,b,c=buffer.readu16(buf,offset)+1,buffer.readu16(buf,offset+2)+1,buffer.readu16(buf,offset+4)+1
  offset=offset+6
  local k=cls[a]
  if cls[b]==cls[c] then k=cls[b] end
  local grp=group(k)
  local face=grp.mesh:AddTriangle(vertex(grp,a),vertex(grp,b),vertex(grp,c))
  grp.mesh:SetFaceColors(face,{color(grp,a),color(grp,b),color(grp,c)})
  if info then
   local n=(positions[b]-positions[a]):Cross(positions[c]-positions[a])
   local ax,ay,az=math.abs(n.X),math.abs(n.Y),math.abs(n.Z)
   local axis=(ax>=ay and ax>=az) and 0 or (ay>=az and 1 or 2)
   pcall(function() grp.mesh:SetFaceUVs(face,{uv(grp,a,axis,k),uv(grp,b,axis,k),uv(grp,c,axis,k)}) end)
  end
  grp.faces=grp.faces+1
  if f%1400==0 then task.wait() end
 end
 d[g].sources=d[g].sources or {}
 for k,grp in pairs(groups) do
  local editable=compact(grp.mesh,pass,g)
  for i,e in ipairs(d.extra) do if e==grp.mesh then d.extra[i]=editable end end
  local p=AS:CreateMeshPartAsync(Content.fromObject(editable),{CollisionFidelity=Enum.CollisionFidelity.Box})
  p.Color=Color3.new(1,1,1)
  local m=info and MATERIAIS[k+1]
  local ok=m and pcall(function() p.Material=Enum.Material[m.material] end)
  if not ok then p.Material=Enum.Material.SmoothPlastic end
  p.Reflectance=0
  add(d,g,p,C(center))
  table.insert(d[g].sources,editable)
 end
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
-- SomVoz2 (Husband_Voz2.ogg) e a risada v3: mais humana, com respiracao e final que some devagar
local VOZ2={RisoLongo={0,6.472},RisoContido={7.172,3.361},RisoArfado={11.233,4.472}}
if idOf("SomVoz2") then
 VOZ_ID=idOf("SomVoz2")
 VOZ=VOZ2
end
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
local fades={}
-- fade: no fim de cada trecho o volume desce suave antes de parar (nada de corte seco)
local function playSeg(snd,seg,volume,speed,fade)
 if not snd.IsLoaded then return end
 if fades[snd] then fades[snd]:Cancel() fades[snd]=nil end
 snd:Stop()
 snd.PlaybackSpeed=speed or 1
 snd.Volume=volume
 snd.TimePosition=seg and seg[1] or 0
 snd:Play()
 local id={}
 token[snd]=id
 if seg then
  local length=seg[2]/(speed or 1)
  fade=math.min(fade or .06,length*.4)
  task.delay(length-fade,function()
   if token[snd]~=id or not snd.IsPlaying then return end
   if fade>.08 then
    fades[snd]=Tween:Create(snd,TweenInfo.new(fade,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{Volume=0})
    fades[snd]:Play()
   end
   task.wait(fade+.05)
   if token[snd]==id and snd.IsPlaying then snd:Stop() end
  end)
 end
end
local voicePlaying=0
local function riso(kind)
 if not voice.IsLoaded then return end
 -- nao corta uma risada no meio para comecar outra
 if os.clock()<voicePlaying-.4 then return end
 if VOZ_ID then
  local seg=VOZ[kind] or VOZ.RisoLongo
  voicePlaying=os.clock()+seg[2]
  playSeg(voice,seg,1,.97+math.random()*.05,.45)
 else
  -- reserva: o riso antigo, mais grave e mais lento; termina num fade longo
  voicePlaying=os.clock()+3.6
  playSeg(voice,{0,3.6*.74},.55,.74,1.4)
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
 for _,e in ipairs(d.extra or {}) do pcall(function() e:Destroy() end) end
 if d.pending then pcall(function() d.pending:Destroy() end) end
end
task.spawn(function()
 -- 1: malha detalhada com acabamento; 2: malha leve com acabamento; 3: malha leve simples (pouca memoria)
 for attempt=1,3 do
  local pass=attempt==1 and 1 or 2
  local d=make()
  local ok,err=pcall(function()
   for _,g in ipairs(keys) do
    d.current=g
    mesh(d,g,pass,attempt==3)
    task.wait()
   end
  end)
  if ok then
   visual.model:Destroy()
   visual=d
   ready=true
   net:FireServer("modelo",true)
   if Run:IsStudio() then print("[Husband] Malha do Blender pronta",attempt) end
   return
  end
  warn("[Husband] Carregamento",attempt,d.current,err)
  release(d)
  task.wait(.45)
 end
 failed=true
 warn("[Husband] Sem memória para a malha. Teste suspenso.")
end)


-- ============================================================ MODO VIDEO (cliente)
-- So roda quando o atributo ModoVideo do script Husband (servidor) esta marcado.
-- Esconde os botoes de teste e a interface do Roblox, faz as transicoes em preto,
-- vira a camera para a cena e manda a tecla N para o servidor (troca de cena).
task.spawn(function()
 local ev=RS:WaitForChild("ModoVideoEvento",15)
 if not ev or RS:GetAttribute("ModoVideo")~=true then return end
 local player=P.LocalPlayer
 local pg=player:WaitForChild("PlayerGui")
 local SG=game:GetService("StarterGui")
 local CAS=game:GetService("ContextActionService")
 local UIS=game:GetService("UserInputService")
 local gui=Instance.new("ScreenGui")
 gui.Name="Invokyr_ModoVideo"
 gui.IgnoreGuiInset=true
 gui.ResetOnSpawn=false
 gui.DisplayOrder=1000
 local black=Instance.new("Frame")
 black.Size=UDim2.fromScale(1,1)
 black.BackgroundColor3=Color3.new(0,0,0)
 black.BackgroundTransparency=0
 black.BorderSizePixel=0
 black.Parent=gui
 gui.Parent=pg
 local HIDE={Invokyr_Teste=true,HusbandTeste=true,MumiaTeste=true}
 if RS:GetAttribute("VideoEsconderHUD")==true then HIDE.Invokyr_HUDJogador=true end
 local function hide(g)
  if g:IsA("ScreenGui") and HIDE[g.Name] then
   g.Enabled=false
   g:GetPropertyChangedSignal("Enabled"):Connect(function() if g.Enabled then g.Enabled=false end end)
  end
 end
 for _,g in ipairs(pg:GetChildren()) do hide(g) end
 pg.ChildAdded:Connect(hide)
 -- interface do Roblox (chat, lista de jogadores, mochila, barra de vida)
 task.spawn(function()
  for _=1,30 do
   local ok=pcall(function() SG:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
   pcall(function() SG:SetCore("TopbarEnabled",false) end)
   if ok then break end
   task.wait(.3)
  end
 end)
 -- teclas de teste (R resetar, T portas, Y dado) ficam desligadas durante a gravacao
 task.spawn(function()
  for _,delay in ipairs({.5,2,5,10}) do
   task.wait(delay)
   for _,name in ipairs({"InvokyrTestePortas","InvokyrTesteReset","InvokyrTesteLiberarDado"}) do
    pcall(function() CAS:UnbindAction(name) end)
   end
  end
 end)
 UIS.InputBegan:Connect(function(input,used)
  if input.KeyCode==Enum.KeyCode.N and not UIS:GetFocusedTextBox() then ev:FireServer("proxima") end
 end)
 local fadeTween
 local gotFade=false
 -- seguranca: se o servidor nao mandar nada, a tela nao fica preta para sempre
 task.delay(12,function() if not gotFade then black.BackgroundTransparency=1 end end)
 ev.OnClientEvent:Connect(function(cmd,a,b)
  if cmd=="fade" then
   gotFade=true
   if fadeTween then fadeTween:Cancel() end
   if (b or 0)<=0 then
    black.BackgroundTransparency=a
   else
    fadeTween=Tween:Create(black,TweenInfo.new(b,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{BackgroundTransparency=a})
    fadeTween:Play()
   end
  elseif cmd=="olhar" and typeof(a)=="Vector3" then
   -- a camera em 1a pessoa guarda a direcao dela; vira para a cena por alguns quadros
   for _=1,4 do
    Run.RenderStepped:Wait()
    local cam=workspace.CurrentCamera
    if cam then cam.CFrame=CFrame.lookAt(cam.CFrame.Position,cam.CFrame.Position+a+Vector3.new(0,-.08,0)) end
   end
  end
 end)
 print("[Modo Video] Tela limpa. N troca de cena.")
end)
]======]

-- 1. backup
local VERSAO_NOVA = "v2.4"
if servidor:GetAttribute("HusbandVersao") ~= VERSAO_NOVA then
	local bk = ServerStorage:FindFirstChild("Invokyr_Backup")
	if not bk then
		bk = Instance.new("Folder")
		bk.Name = "Invokyr_Backup"
		bk.Parent = ServerStorage
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Husband_antes_" .. VERSAO_NOVA .. "_" .. os.date("%Y%m%d_%H%M%S")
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
servidor:SetAttribute("HusbandVersao", "v2.4")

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
atributo("SomVoz2", ID_VOZ2)
servidor:SetAttribute("ModoVideo", MODO_VIDEO == true)
local function padrao(nome, valor) if servidor:GetAttribute(nome) == nil then servidor:SetAttribute(nome, valor) end end
padrao("VideoCena1Segundos", 45)
padrao("VideoHusbandPercebe", false)
padrao("VideoEsconderHUD", false)
padrao("VideoTiro", true)
padrao("VideoCena2Segundos", 50)
pcall(function() game:GetService("ChangeHistoryService"):SetWaypoint("Husband v2.4") end)

local faltando = {}
if (visual:GetAttribute("SomVoz2") or "") == "" then table.insert(faltando, "SomVoz2 (Husband_Voz2.ogg)") end
if (visual:GetAttribute("SomCorpo") or "") == "" then table.insert(faltando, "SomCorpo (Husband_Corpo.ogg)") end
print("[Husband v2] Instalado. Servidor: " .. #NOVO_SERVIDOR .. " caracteres, visual: " .. #NOVO_VISUAL .. " caracteres.")
if #faltando > 0 then
	print("[Husband v2] Falta o ID de: " .. table.concat(faltando, ", ") .. ". Ate la, ele usa os sons antigos de reserva.")
else
	print("[Husband v2] Sons novos ligados.")
end
if MODO_VIDEO then
	print("[Husband v2] MODO VIDEO ligado: aperte Play. Cena 1 (Husband no corredor) e depois o Salao da Bailarina. N troca de cena.")
else
	print("[Husband v2] Modo video desligado. Teste normal: Play, depois H perto de um corredor.")
end
