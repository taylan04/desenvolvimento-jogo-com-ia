--[[
INVOKYR - Script 33: MODO VIDEO NO ATRIO (v1.5)
  Cena 1: voce aparece no Atrio, perto da entrada, olhando para a lareira. O Husband entra pela porta
          OESTE (esquerda), vem agachado, para perto de voce (ou antes, se voce for na direcao dele),
          ri e atira (sem dano).
  Cena 2: a Mumia entra pela porta LESTE (direita, entre as colunas do arco), vem se arrastando,
          te nota de pe, grita e ataca (sem dano).
  Se o Atrio nao for encontrado, as cenas voltam para o corredor como antes.
Com o jogo PARADO, cole tudo na Command Bar e aperte Enter. Depois salve (Ctrl+S).
O codigo antigo do Husband vai para ServerStorage > Invokyr_Backup.
]]
if game:GetService("RunService"):IsRunning() then error("Pare o jogo (Stop) antes de rodar este script.") end
local SS = game:GetService("ServerStorage")
local husband = game:GetService("ServerScriptService"):FindFirstChild("Husband")
if not husband then error("Nao achei ServerScriptService > Husband.") end

-- etapas em ordem (as que ja estiverem aplicadas sao puladas)
local ETAPAS = {
	{
		{[==[-- Cena 1: voce aparece num corredor comprido. O Husband surge la no fundo, vem agachado na sua
--         direcao, para a alguns passos, ri, levanta o rifle e atira (passa raspando, sem dano)
--         e volta. Repete ate a cena acabar.
-- Cena 2: a Mumia se arrasta no corredor, da meia-volta, te nota (de pe), grita e ataca com o facao
--         (sem tirar vida). Agachado ela nao te ve.
-- Cena 3: tela escurece e voce aparece na entrada do Salao da Bailarina, olhando para ela.
-- Tecla N passa para a proxima cena (1 -> 2 -> 3 -> 1). Atributos deste script:
]==], [==[-- Cena 1: voce aparece num corredor comprido. O Husband surge la no fundo, vem agachado na sua
--         direcao, para a alguns passos, ri, levanta o rifle e atira (passa raspando, sem dano)
--         e volta. Repete ate a cena acabar.
-- Cena 2: a Mumia vem se arrastando do fundo do corredor, te nota (de pe), grita e ataca com o facao
--         (sem tirar vida). Agachado ela nao te ve.
-- Cena 3: tela escurece e voce aparece na entrada do Salao da Bailarina, olhando para ela.
-- Tecla N passa para a proxima cena (1 -> 2 -> 3 -> 1). Atributos deste script:
]==]},
		{[==[  placePlayer(p,pos,dir)
 end

 -- Cena 2: a Mumia. Voce fica numa ponta do corredor; ela aparece mais a frente, de costas,
 -- se arrasta para longe e da meia-volta na sua direcao. De pe, ela te nota: olhos, grito, facao.
 local mumiaCmd=game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
 local function sceneMummy(p)
  mumiaCmd=mumiaCmd or game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
]==], [==[  placePlayer(p,pos,dir)
 end

 -- Cena 2: a Mumia. Voce fica numa ponta do corredor; ela aparece la no fundo e vem se arrastando
 -- na sua direcao (como o Husband na cena 1). De pe, ela te nota: olhos, grito, facao.
 local mumiaCmd=game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
 local function sceneMummy(p)
  mumiaCmd=mumiaCmd or game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
]==]},
		{[==[  if #points<3 then warn("[Modo Video] Mansao sem corredores para a Mumia.") return false end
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

]==], [==[  if #points<3 then warn("[Modo Video] Mansao sem corredores para a Mumia.") return false end
  local n=#points
  local playerAt=points[1]
  local spawnAt=points[math.min(n,9)]
  local midAt=points[math.min(n,5)]
  local dir=flat(spawnAt-playerAt)
  if dir.Magnitude<1 then dir=V(0,0,-1) end
  dir=dir.Unit
  spot={pos=playerAt,dir=dir}
  placePlayer(p,playerAt,dir)
  mumiaCmd:Fire("cena",floor(spawnAt) or spawnAt,floor(midAt) or midAt,floor(playerAt+dir*3) or playerAt)
  return true
 end

]==]},
	},
	{
		{[==[  local near=floor(playerAt+dir*9) or (playerAt+dir*9)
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
]==], [==[  local near=floor(playerAt+dir*9) or (playerAt+dir*9)
  local home=floor(far) or far
  task.spawn(function()
   -- distancia ate voce (para ele reagir assim que voce chega perto, sem esperar o fim da caminhada)
   local function playerNear(d)
    local c=p.Character
    local r=c and c:FindFirstChild("HumanoidRootPart")
    return r~=nil and live~=nil and flat(r.Position-live.pos).Magnitude<d
   end
   local early=false
   local function waitArrive(limit,closeDist)
    early=false
    local untilTime=os.clock()+limit
    repeat
     task.wait(.2)
     if closeDist and token==my and live and playerNear(closeDist) then
      early=true
      live.cenaGoal=nil
      live.goal=nil
      break
     end
    until token~=my or not live or (live.cenaGoal==nil and live.state=="Vigiar") or os.clock()>untilTime
    return token==my and live~=nil
   end
   local function facePlayer()
    local c=p.Character
    local r=c and c:FindFirstChild("HumanoidRootPart")
    local f=r and live and flat(r.Position-live.pos)
    return (f and f.Magnitude>.5) and f.Unit or -dir
   end
   task.wait(2.5)
   while token==my and live do
    live.cenaFace=nil
    live.cenaGoal=near
    if not waitArrive(30,20) then return end
    live.cenaFace=facePlayer()
    task.wait(early and .6 or 2.4)
    if token~=my or not live then return end
    live.cenaFace=facePlayer()
    net:FireAllClients("riso","RisoLongo",live.root)
    task.wait(early and 3 or 4.5)
    if token~=my or not live then return end
    if TIRO_NA_CENA then
     -- mira um pouco ao lado do seu peito: o rastro do tiro passa raspando, visivel na camera
]==]},
	},
	{ -- v1.5: cenas no Atrio
		{[==[sync()

-- ============================================================ MODO VIDEO (roteiro)
-- Cena 1: voce aparece num corredor comprido. O Husband surge la no fundo, vem agachado na sua
--         direcao, para a alguns passos, ri, levanta o rifle e atira (passa raspando, sem dano)
--         e volta. Repete ate a cena acabar.
-- Cena 2: a Mumia vem se arrastando do fundo do corredor, te nota (de pe), grita e ataca com o facao
--         (sem tirar vida). Agachado ela nao te ve.
-- Cena 3: tela escurece e voce aparece na entrada do Salao da Bailarina, olhando para ela.
-- Tecla N passa para a proxima cena (1 -> 2 -> 3 -> 1). Atributos deste script:
]==], [==[sync()

-- ============================================================ MODO VIDEO (roteiro)
-- Cena 1: voce aparece no Atrio, perto da entrada, olhando para a lareira. O Husband entra pela porta
--         oeste, vem agachado na sua direcao, para a alguns passos (ou antes, se voce chegar perto),
--         ri, levanta o rifle e atira (passa raspando, sem dano) e volta. Repete ate a cena acabar.
-- Cena 2: no Atrio, a Mumia entra pela porta leste (entre as colunas), vem se arrastando, te nota
--         (de pe), grita e ataca com o facao
--         (sem tirar vida). Agachado ela nao te ve.
-- Cena 3: tela escurece e voce aparece na entrada do Salao da Bailarina, olhando para ela.
-- Tecla N passa para a proxima cena (1 -> 2 -> 3 -> 1). Atributos deste script:
]==]},
		{[==[  videoNet:FireClient(p,"olhar",flat(dir).Unit)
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
   -- distancia ate voce (para ele reagir assim que voce chega perto, sem esperar o fim da caminhada)
]==], [==[  videoNet:FireClient(p,"olhar",flat(dir).Unit)
 end

 -- O Atrio (sala fixa da mansao). Medidas tiradas do place: soleira da entrada no meio da parede sul,
 -- portas Leste/Oeste a 23,7 studs para dentro e 15,8 para os lados, lareira no fundo.
 -- at(r,f): ponto a r studs para a direita (leste) e f studs para dentro, a partir da soleira da entrada.
 local function atrium()
  local salas=mansion:FindFirstChild("Salas")
  local room=salas and salas:FindFirstChild("Atrio")
  local col=room and room:FindFirstChild("Colisao")
  if not col then return nil end
  local function part(prefix)
   for _,c in ipairs(col:GetChildren()) do
    if c:IsA("BasePart") and string.sub(c.Name,1,#prefix)==prefix then return c end
   end
  end
  local e,l,o=part("COL_Soleira_Entrada"),part("COL_Soleira_Leste"),part("COL_Soleira_Oeste")
  if not (e and l and o) then return nil end
  local mid=(l.Position+o.Position)*.5
  local fwd=flat(mid-e.Position)
  local right=flat(l.Position-o.Position)
  if fwd.Magnitude<5 or right.Magnitude<5 then return nil end
  fwd,right=fwd.Unit,right.Unit
  local origin=e.Position
  return function(r,f)
   local q=origin+right*r+fwd*f
   return floor(q) or q
  end,right
 end
 -- ponto a 'd' studs de 'from' na direcao de 'to'
 local function toward(from,to,d)
  local v=flat(to-from)
  if v.Magnitude<.1 then return from end
  local q=from+v.Unit*math.min(d,v.Magnitude)
  return floor(q) or q
 end

 local function sceneHusband(p,my)
  local playerAt,far,dir,near,homeFace,startFace
  local at,right=atrium()
  if at then
   -- Atrio: voce perto da entrada, olhando para a lareira; ele entra pela porta OESTE (esquerda)
   playerAt=at(3,5)
   far=at(-20,23.7)
   dir=flat(at(-6,26)-playerAt).Unit
   near=toward(playerAt,at(-12,23.7),10)
   startFace=right
   homeFace=flat(playerAt-far).Unit
  else
   warn("[Modo Video] Atrio nao encontrado; usando um corredor.")
   local run=straightCorridor()
   local points=run or patrolPoints()
   if #points<2 then warn("[Modo Video] Mansao sem corredores.") return end
   -- voce fica perto de uma ponta, olhando para a outra; ele nasce 5 pecas a frente
   playerAt=points[math.max(1,#points-1)]
   far=points[math.max(1,#points-6)]
   dir=flat(far-playerAt)
   if dir.Magnitude<1 then dir=V(0,0,-1) end
   dir=dir.Unit
   near=floor(playerAt+dir*9) or (playerAt+dir*9)
   startFace=-dir
   homeFace=-dir
  end
  spot={pos=playerAt,dir=dir}
  placePlayer(p,playerAt,dir)
  local ok=start(nil,nil,far,startFace)
  if not ok or not live then return end
  live.cena=true
  live.cenaGoal=nil
  live.cenaFace=startFace
  local home=floor(far) or far
  task.spawn(function()
   -- distancia ate voce (para ele reagir assim que voce chega perto, sem esperar o fim da caminhada)
]==]},
		{[==[    local c=p.Character
    local r=c and c:FindFirstChild("HumanoidRootPart")
    local f=r and live and flat(r.Position-live.pos)
    return (f and f.Magnitude>.5) and f.Unit or -dir
   end
   task.wait(2.5)
   while token==my and live do
]==], [==[    local c=p.Character
    local r=c and c:FindFirstChild("HumanoidRootPart")
    local f=r and live and flat(r.Position-live.pos)
    return (f and f.Magnitude>.5) and f.Unit or homeFace
   end
   task.wait(2.5)
   while token==my and live do
]==]},
		{[==[    live.cenaFace=nil
    live.cenaGoal=home
    if not waitArrive(40) then return end
    live.cenaFace=-dir
    task.wait(3)
   end
  end)
]==], [==[    live.cenaFace=nil
    live.cenaGoal=home
    if not waitArrive(40) then return end
    live.cenaFace=homeFace
    task.wait(3)
   end
  end)
]==]},
		{[==[ local function sceneMummy(p)
  mumiaCmd=mumiaCmd or game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
  if not mumiaCmd then warn("[Modo Video] Script Mumia nao encontrado; pulando a cena dela.") return false end
  local run=straightCorridor()
  local points=run or patrolPoints()
  if #points<3 then warn("[Modo Video] Mansao sem corredores para a Mumia.") return false end
]==], [==[ local function sceneMummy(p)
  mumiaCmd=mumiaCmd or game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
  if not mumiaCmd then warn("[Modo Video] Script Mumia nao encontrado; pulando a cena dela.") return false end
  local at=atrium()
  if at then
   -- Atrio: voce do lado oeste da entrada, olhando para a lareira; ela entra pela porta LESTE
   -- (direita, entre as colunas do arco) e vem se arrastando ate voce
   local playerAt=at(-3,5)
   local dir=flat(at(6,26)-playerAt).Unit
   local spawnAt=at(20,23.7)
   local midAt=at(8,19)
   spot={pos=playerAt,dir=dir}
   placePlayer(p,playerAt,dir)
   mumiaCmd:Fire("cena",spawnAt,midAt,toward(playerAt,midAt,3))
   return true
  end
  warn("[Modo Video] Atrio nao encontrado; usando um corredor.")
  local run=straightCorridor()
  local points=run or patrolPoints()
  if #points<3 then warn("[Modo Video] Mansao sem corredores para a Mumia.") return false end
]==]},
	},
}

local fonte = husband.Source
-- ja esta no Atrio? (todos os trechos da ultima etapa presentes)
local pronto = true
for _, troca in ipairs(ETAPAS[#ETAPAS]) do
	if not string.find(fonte, troca[2], 1, true) then pronto = false end
end
if pronto then
	print("[Video] As cenas ja estavam no Atrio. Nada mudou.")
	return
end
local feitas, faltou = 0, 0
for _, etapa in ipairs(ETAPAS) do
	for _, troca in ipairs(etapa) do
		local antigo, novo = troca[1], troca[2]
		local i = string.find(fonte, antigo, 1, true)
		if i then
			fonte = string.sub(fonte, 1, i - 1) .. novo .. string.sub(fonte, i + #antigo)
			feitas = feitas + 1
		elseif not string.find(fonte, novo, 1, true) then
			faltou = faltou + 1
		end
	end
end
if faltou > 0 then
	error("[Video] O script Husband esta numa versao diferente da esperada (" .. faltou .. " trecho(s)). Nada mudou.")
end
if feitas == 0 then
	print("[Video] As cenas ja estavam no Atrio. Nada mudou.")
	return
end
local backup = SS:FindFirstChild("Invokyr_Backup") or Instance.new("Folder")
backup.Name = "Invokyr_Backup"
backup.Parent = SS
local copia = Instance.new("Script")
copia.Name = "Husband_antes_atrio_" .. os.date("%Y%m%d_%H%M%S")
copia.Disabled = true
copia.Source = husband.Source
copia.Parent = backup
local ok = pcall(function()
	game:GetService("ScriptEditorService"):UpdateSourceAsync(husband, function() return fonte end)
end)
if not ok then husband.Source = fonte end
pcall(function() game:GetService("ChangeHistoryService"):SetWaypoint("Video no Atrio") end)
print("[Video] Cenas 1 e 2 agora no Atrio. Salve o place (Ctrl+S).")
