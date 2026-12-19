--[[
INVOKYR - Script 22: SALA DA ROLETA mais realista (porta de verdade, ponte, transicoes e sons novos)
================================================================================
ANTES DE RODAR:
  1. Importe o Roleta-Porta.glb (Home > Import 3D; Scale Unit = Stud, Scale = 1, malhas separadas).
     Sao so as pecas novas da porta e da escada. Deixe a importacao no Workspace.
  2. Suba o SonsDaRoleta.ogg (View > Asset Manager > Import), copie o ID e cole em SONS_ID abaixo.
  3. Jogo PARADO. Cole este script inteiro na Command Bar e aperte Enter.

O que muda (na Previa_SalaDaRoleta e na SalaDaRoleta da biblioteca, de uma vez):
  - PORTA: a placa que "subia" atravessando a parede sai. Entra uma porta de duas folhas com
    almofadas entalhadas, dobradicas de ferro e argolas de latao, que abre para dentro de verdade.
  - ATRAS DA PORTA: no lugar do nicho raso (que tinha outra porta igual no fundo) agora ha um patamar
    e uma escada de pedra que desce para o escuro, com uma luz fraca no alto. Quem pisa no primeiro
    degrau escurece a tela, ouve os proprios passos descendo e chega no vestibulo de saida.
    (antes o jogador era jogado no chao de repente, sem tela preta nem nada)
  - PONTE: fica em pe na frente da porta, presa por duas correntes. Quando o grupo vence, ela desce
    nas correntes em 3 s, bate no tablado e so depois o ferrolho corre e as folhas abrem.
  - ENTRADA NO DESAFIO: a subida para o tablado tambem passa pela tela escura com passos.
  - SONS: todos os sons antigos param de tocar (ficam la, so nao sao mais usados) e entram os novos.
Nada e apagado: o que sai vai para ServerStorage > Invokyr_Backup > Roleta_22_<data>.
Pode rodar de novo (para trocar o ID ou os volumes): a porta ja instalada nao e duplicada.
]]
local CONFIG = {
	SONS_ID = "87729815098802",            -- ID do SonsDaRoleta.ogg (so o numero serve)
	VOLUMES = {
		Catraca = 0.9, Eixo = 0.75, Arranque = 0.9, Freio = 0.9, Estrutura = 0.55, Poeira = 0.28,
		Rodada = 0.6, Contagem = 0.5, Simbolos = 0.35, Alcapao = 1.0, Lava = 0.5, Chiado = 0.9,
		Ponte = 1.0, Porta = 0.9, Escada = 0.55,
	},
}

local RunService = game:GetService("RunService")
if RunService:IsRunning() then
	error("[Invokyr] Pare o jogo (Stop) antes de rodar o Script 22.")
end
local Selection = game:GetService("Selection")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local id = tostring(CONFIG.SONS_ID or "")
if id == "" then
	error("[Invokyr] Falta o SONS_ID: suba o SonsDaRoleta.ogg (Asset Manager > Import), copie o ID e cole no comeco do script.")
end
if not string.find(id, "^rbxasset") then id = "rbxassetid://" .. (string.match(id, "%d+") or "") end

local function at(x, y, z) return CFrame.new(x, z, -y) end     -- coordenada do Blender -> sala
local function chave(s) return (string.gsub(string.lower(s), "[^a-z0-9]", "")) end

-- ------------------------------------------------------------------ 1. as salas
local salas = {}
local function aceitar(m)
	if m and m:IsA("Model") and m:FindFirstChild("Arena") and m:FindFirstChild("Desafio") and m:FindFirstChild("Origem")
		and m.Arena:FindFirstChild("PortaoN") and m.Arena:FindFirstChild("Passarela") and m:FindFirstChild("Visual") then
		for _, s in ipairs(salas) do if s == m then return end end
		table.insert(salas, m)
	end
end
local biblioteca = ServerStorage:FindFirstChild("Invokyr_Salas")
aceitar(biblioteca and biblioteca:FindFirstChild("SalaDaRoleta"))
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and (d.Name == "Previa_SalaDaRoleta" or d.Name == "SalaDaRoleta") then aceitar(d) end
end
if #salas == 0 then error("[Invokyr] Nao achei a Sala da Roleta V2 (Previa_SalaDaRoleta ou ServerStorage > Invokyr_Salas > SalaDaRoleta).") end

-- ------------------------------------------------------------------ 2. a importacao do Roleta-Porta.glb
local PECAS = { "FolhaE__Nogueira", "FolhaE__Talha", "FolhaE__Ferro", "FolhaE__Latao",
	"FolhaD__Nogueira", "FolhaD__Talha", "FolhaD__Ferro", "FolhaD__Latao",
	"Escada__Nogueira", "Escada__Calcario", "Escada__Fuligem", "Escada__Reboco", "Escada__Breu",
	"Moldura__Nogueira", "RefS__Calcario", "RefN__Calcario" }
local function pecasDe(modelo)
	local t, n = {}, 0
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("MeshPart") then
			for _, nome in ipairs(PECAS) do
				local k = chave(nome)
				if not t[nome] and (chave(d.Name) == k or string.gsub(chave(d.Parent.Name), "node$", "") == k) then t[nome] = d; n += 1 end
			end
		end
	end
	return t, n
end
local importado, novas
local function testar(m)
	if importado or not m:IsA("Model") or m:GetAttribute("PecaInvokyr") then return end
	local t, n = pecasDe(m)
	if n == #PECAS then importado, novas = m, t end
end
for _, m in ipairs(Selection:Get()) do testar(m) end
for _, m in ipairs(workspace:GetChildren()) do testar(m) end

local precisa = false
for _, sala in ipairs(salas) do
	if not sala.Arena.PortaoN:FindFirstChild("FolhaE") then precisa = true end
end
if precisa and not importado then
	error("[Invokyr] Nao achei a importacao do Roleta-Porta.glb no Workspace. Importe (Home > Import 3D, malhas separadas, Stud, escala 1) e rode de novo.")
end

local backup = ServerStorage:FindFirstChild("Invokyr_Backup") or Instance.new("Folder")
backup.Name = "Invokyr_Backup"; backup.Parent = ServerStorage
local guarda = Instance.new("Folder")
guarda.Name = "Roleta_22_" .. os.date("%Y%m%d_%H%M%S")
guarda.Parent = backup

-- mesma conta do instalador original: o meio entre as duas pedras dos vestibulos e a origem do Blender
local function origemDoBlender(sul, norte)
	local delta = norte.Position - sul.Position
	local centro = (norte.Position + sul.Position) * 0.5 + Vector3.yAxis * 0.2
	return CFrame.lookAt(centro, centro + delta)
end

local function parte(pai, nome, cf, tam, solido)
	local p = Instance.new("Part")
	p.Name = nome; p.Size = tam; p.CFrame = cf
	p.Anchored = true; p.Transparency = 1; p.CanCollide = solido; p.CanQuery = solido; p.CanTouch = false; p.CastShadow = false
	p.Parent = pai
	return p
end

-- acabamento: copia a SurfaceAppearance de uma peca da propria sala com o mesmo material
local function acabamento(sala, p, material)
	if material == "Breu" then
		p.Color = Color3.fromRGB(4, 3, 3); p.Material = Enum.Material.Fabric
		return
	end
	local modelo
	for _, d in ipairs(sala:GetDescendants()) do
		if d:IsA("MeshPart") and d ~= p and string.match(d.Name, "__" .. material .. "$") and not string.match(d.Name, "^Folha") and not string.match(d.Name, "^Escada") and d.Name ~= "Moldura__Nogueira" then
			if d:FindFirstChildWhichIsA("SurfaceAppearance") then modelo = d; break end
			modelo = modelo or d
		end
	end
	for _, s in ipairs(p:GetChildren()) do if s:IsA("SurfaceAppearance") then s:Destroy() end end
	if modelo then
		local sa = modelo:FindFirstChildWhichIsA("SurfaceAppearance")
		if sa then sa:Clone().Parent = p else p.TextureID = modelo.TextureID end
		p.Color = modelo.Color; p.Material = modelo.Material
	else
		local cores = { Nogueira = Color3.fromRGB(92, 58, 36), Talha = Color3.fromRGB(96, 62, 38), Ferro = Color3.fromRGB(62, 54, 48),
			Latao = Color3.fromRGB(168, 128, 64), Calcario = Color3.fromRGB(150, 140, 124), Fuligem = Color3.fromRGB(53, 43, 36), Reboco = Color3.fromRGB(120, 112, 92) }
		p.Color = cores[material] or Color3.fromRGB(90, 80, 70)
	end
end

local relatorio = {}
for _, sala in ipairs(salas) do
	local P = sala:GetPivot()
	local arena = sala.Arena
	local porta = arena.PortaoN
	local pasta = Instance.new("Folder"); pasta.Name = sala.Name; pasta.Parent = guarda
	local feito = {}

	-- 3. porta e escada novas
	if not porta:FindFirstChild("FolhaE") then
		local vis = sala.Visual
		local sulSala, norteSala = vis:FindFirstChild("Entrada__Calcario"), vis:FindFirstChild("Destino__Calcario")
		assert(sulSala and norteSala, "[Invokyr] " .. sala.Name .. ": faltam Entrada__Calcario/Destino__Calcario no Visual.")
		local ref = novas.RefS__Calcario
		if (ref.Size - sulSala.Size).Magnitude > 0.1 then
			error(("[Invokyr] O Roleta-Porta.glb veio com escala errada (%.2f x %.2f x %.2f). Importe com Scale Unit = Stud e Scale = 1.")
				:format(ref.Size.X, ref.Size.Y, ref.Size.Z))
		end
		local Fimp = origemDoBlender(novas.RefS__Calcario, novas.RefN__Calcario)
		local Fsala = origemDoBlender(sulSala, norteSala)
		local function colocar(nome, pai)
			local p = novas[nome]:Clone()
			p.Name = nome
			p.CFrame = Fsala * Fimp:ToObjectSpace(novas[nome].CFrame)
			p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
			p.Parent = pai
			acabamento(sala, p, string.match(nome, "__(%a+)$"))
			return p
		end
		-- o que sai: a placa da porta antiga, o forro do nicho com o piso e o fundo entalhado
		for _, d in ipairs(porta:GetChildren()) do
			if d:IsA("MeshPart") and string.match(d.Name, "^PortaoN__") then d.Parent = pasta end
		end
		for _, nome in ipairs({ "Portal_do_retorno__Nogueira", "Portal_do_retorno__Talha" }) do
			local v = vis:FindFirstChild(nome)
			if v then v.Parent = pasta end
		end
		-- colisoes antigas do piso e do fundo do nicho (achadas pela posicao)
		local col = sala:FindFirstChild("Colisao")
		if col then
			for _, c in ipairs(col:GetChildren()) do
				if c:IsA("BasePart") then
					local l = P:PointToObjectSpace(c.Position)
					local piso = math.abs(l.X) < 0.2 and math.abs(l.Y - 51.75) < 0.2 and math.abs(l.Z - 29.1) < 0.2
					local fundo = math.abs(l.X) < 0.2 and math.abs(l.Y - 56.5) < 0.2 and math.abs(l.Z - 31.25) < 0.2
					if piso or fundo then c.Parent = pasta end
				end
			end
		else
			col = Instance.new("Folder"); col.Name = "Colisao"; col.Parent = sala
		end
		-- pecas visuais
		for _, nome in ipairs({ "Moldura__Nogueira", "Escada__Nogueira", "Escada__Calcario", "Escada__Fuligem", "Escada__Reboco", "Escada__Breu" }) do
			colocar(nome, vis)
		end
		for _, lado in ipairs({ "E", "D" }) do
			local m = Instance.new("Model"); m.Name = "Folha" .. lado
			local dob = at(lado == "E" and -3.3 or 3.3, -27.3, 52)
			m.PrimaryPart = parte(m, "Eixo", P * dob, Vector3.one * 0.1, false)
			m:SetAttribute("Dobradica", dob)
			for _, mat in ipairs({ "Nogueira", "Talha", "Ferro", "Latao" }) do colocar("Folha" .. lado .. "__" .. mat, m) end
			m.Parent = porta
		end
		-- colisoes da escada
		local function c(nome, cx, cy, cz, sx, sy, sz) parte(col, nome, P * at(cx, cy, cz), Vector3.new(sx, sz, sy), true) end
		c("COL_Patamar", 0, -27.45, 51.5, 6.6, 0.9, 1.0)
		for i = 0, 6 do
			local ya = -27.9 - 0.73 * i
			local yb = i < 6 and (-27.9 - 0.73 * (i + 1)) or -33.0
			local topo = 52.0 - 0.4 * (i + 1)
			c("COL_Degrau" .. (i + 1), 0, (ya + yb) / 2, (46.3 + topo) / 2, 6.6, ya - yb, topo - 46.3)
		end
		c("COL_EscadaParedeE", -3.42, -30.45, 50.35, 0.25, 5.1, 8.1)
		c("COL_EscadaParedeD", 3.42, -30.45, 50.35, 0.25, 5.1, 8.1)
		c("COL_EscadaFundo", 0, -33.1, 50.35, 7.0, 0.2, 8.1)
		c("COL_EscadaTeto", 0, -32.1, 54.4, 7.0, 2.1, 0.2)
		c("COL_NichoFundo", 0, -31.25, 57.65, 6.8, 0.3, 6.7)
		-- correntes da ponte: argola na parede acima da porta ate a ponta da passarela
		local ponte = arena.Passarela
		local eixo = ponte.PrimaryPart or ponte:FindFirstChild("Eixo")
		for _, s in ipairs({ -1, 1 }) do
			local lado = s < 0 and "E" or "D"
			local argola = parte(arena, "ArgolaDaCorrente" .. lado, P * CFrame.new(4.5 * s, 61.8, 26.86) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.12, 0.42, 0.42), false)
			argola.Shape = Enum.PartType.Cylinder; argola.Transparency = 0
			argola.Color = Color3.fromRGB(48, 42, 38); argola.Material = Enum.Material.Metal
			local a0 = Instance.new("Attachment"); a0.Name = "CorrenteParede" .. lado
			a0.CFrame = CFrame.new(4.5 * s, 61.8, 26.85); a0.Parent = sala.Origem
			local a1 = Instance.new("Attachment"); a1.Name = "PontaDaPonte" .. lado
			a1.CFrame = CFrame.new(2.6 * s, 0.05, -5.75); a1.Parent = eixo
			local r = Instance.new("RopeConstraint"); r.Name = "CorrenteDaPonte"
			r.Attachment0 = a0; r.Attachment1 = a1
			r.Visible = true; r.Thickness = 0.14; r.Color = BrickColor.new("Black")
			r.Parent = ponte
		end
		-- luz fraca no alto da escada (o Desafio acende quando a porta abre)
		local a = Instance.new("Attachment"); a.Name = "LuzDaEscada"; a.CFrame = CFrame.new(0, 52.6, 30.4); a.Parent = sala.Origem
		local luz = Instance.new("PointLight")
		luz.Color = Color3.fromRGB(255, 168, 98); luz.Brightness = 1.1; luz.Range = 10; luz.Shadows = true; luz.Enabled = false
		luz.Parent = a
		table.insert(feito, "porta de duas folhas, escada para o escuro, correntes da ponte")
	end

	-- 4. estado de edicao igual ao do jogo: ponte em pe na frente da porta, folhas fechadas
	arena.Passarela:PivotTo(P * at(0, -27, 52) * CFrame.Angles(math.pi / 2, 0, 0))
	for _, r in ipairs(arena.Passarela:GetChildren()) do
		if r:IsA("RopeConstraint") and r.Attachment0 and r.Attachment1 then
			r.Length = (r.Attachment0.WorldPosition - r.Attachment1.WorldPosition).Magnitude + 0.05
		end
	end
	for _, f in ipairs({ porta:FindFirstChild("FolhaE"), porta:FindFirstChild("FolhaD") }) do
		f:PivotTo(P * f:GetAttribute("Dobradica"))
	end

	-- 5. Desafio novo (o antigo vai para o backup)
	local velho = sala.Desafio:Clone(); velho.Disabled = true; velho.Parent = pasta
	sala.Desafio.Source = [====[
-- Sala da Roleta: desafio (versao Invokyr 22, com porta de verdade, ponte animada e transicoes)
local room=script.Parent
local players=game:GetService("Players")
local heartbeat=game:GetService("RunService").Heartbeat
local tweenService=game:GetService("TweenService")
local rng=Random.new()
local arena=room.Arena
local labels={"Quadrado","Triângulo","Estrela","Círculo","Olho","Espiral"}
local colors={Color3.fromRGB(249,119,92),Color3.fromRGB(99,158,255),Color3.fromRGB(255,214,95),Color3.fromRGB(115,226,159),Color3.fromRGB(230,132,222),Color3.fromRGB(245,155,91)}
local function localFrame(x,y,z) return room:GetPivot()*CFrame.new(x,y,z) end
local function position(char)
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if root and hum and hum.Health>0 then return room:GetPivot():PointToObjectSpace(root.Position),hum end
end
local function move(char,x,y,z,north)
 local target=localFrame(x,y,z)
 char:PivotTo(north and target or target*CFrame.Angles(0,math.pi,0))
 local root=char:FindFirstChild("HumanoidRootPart")
 if root then root.AssemblyLinearVelocity=Vector3.zero end
end
local function animate(duration,fn)
 local start=os.clock()
 repeat
  local t=math.min((os.clock()-start)/duration,1)
  fn(t)
  if t==1 then break end
  heartbeat:Wait()
 until not room.Parent
end

-- eventos de som: os clientes (Invokyr_SonsDaRoleta) escutam este atributo
local eventCount=0
local function event(name)
 eventCount+=1
 room:SetAttribute("SomRoleta",name.."#"..eventCount)
end

-- tela preta + passos no cliente, depois o personagem e levado (nada de "teleporte seco")
local passCount=0
local function fade(p,kind)
 passCount+=1
 p:SetAttribute("InvokyrTransicao",kind.."#"..passCount)
end

-- ponte levadica (em pe na frente da porta quando fechada) e porta de duas folhas
local bridgeModel=arena.Passarela
local doorModel=arena.PortaoN
local leaves={doorModel:FindFirstChild("FolhaE"),doorModel:FindFirstChild("FolhaD")}
local chains={}
for _,d in ipairs(room:GetDescendants()) do
 if d:IsA("RopeConstraint") and d.Name=="CorrenteDaPonte" then table.insert(chains,d) end
end
local function chainsFit()
 for _,c in ipairs(chains) do
  if c.Attachment0 and c.Attachment1 then
   c.Length=(c.Attachment0.WorldPosition-c.Attachment1.WorldPosition).Magnitude+.05
  end
 end
end
local function bridgeAt(a)
 bridgeModel:PivotTo(localFrame(0,52,27)*CFrame.Angles(a,0,0))
 chainsFit()
end
local function leavesAt(k)
 for i,leaf in ipairs(leaves) do
  if leaf then
   local hinge=room:GetPivot()*leaf:GetAttribute("Dobradica")
   leaf:PivotTo(hinge*CFrame.Angles(0,math.rad(86)*k*(i==1 and -1 or 1),0))
  end
 end
end
local function exitClosed()
 bridgeAt(math.pi/2)
 bridgeModel.Colisor.CanCollide=false
 leavesAt(0)
 doorModel.Colisor.CanCollide=true
end
local stairLight=room.Origem:FindFirstChild("LuzDaEscada")
stairLight=stairLight and stairLight:FindFirstChildOfClass("PointLight")

local plates=arena.Placas:GetChildren()
local function tilt(tile,k)
 local hinge=room:GetPivot()*tile:GetAttribute("Dobradica")
 tile:PivotTo(hinge*CFrame.Angles(-1.51*k,0,0))
end
local dial=arena.Roleta
local angle=0
local function spinAt(a)
 dial:PivotTo(localFrame(0,52,-25)*CFrame.Angles(0,0,a))
end
local indicator=room.Luzes.Ponteiro.PointLight
local wash=room.Luzes.Leitura.PointLight
local display=arena.Painel.Mostrador.Texto
local lens=room.Visual:WaitForChild("Ponteiro__Marfim")
local coating=lens:FindFirstChildWhichIsA("SurfaceAppearance")
local function tint(color)
 indicator.Color=color
 if coating then coating.Color=color else lens.Color=color end
end
local function setPhase(s)
 room:SetAttribute("Estado",s)
end
local active=false
local solved=false
local spinDuration=3.90
local stepAngle=math.pi/6
local symbols={}
for _,tile in ipairs(plates) do
 local seal=assert(tile:FindFirstChild(tile.Name.."__Selo"..tile:GetAttribute("Simbolo")), "Desenho ausente em "..tile.Name)
 table.insert(symbols,seal)
end
local function fadeSymbols(transparency,duration)
 local ease=TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
 for _,seal in ipairs(symbols) do
  tweenService:Create(seal,ease,{Transparency=transparency}):Play()
 end
end
local function fixture(name,cf)
 local a=room.Origem:FindFirstChild(name)
 if not a then
  a=Instance.new("Attachment")
  a.Name=name
  a.CFrame=cf
  a.Parent=room.Origem
 end
 return a
end
local dust={}
for i,point in ipairs({{-12,-13},{10,-7},{-6,6},{13,14},{0,0}}) do
 local nozzle=fixture("JuntaDoTeto"..i,CFrame.new(point[1],80.6,point[2]))
 local e=nozzle:FindFirstChild("CalSolta") or Instance.new("ParticleEmitter")
 e.Name="CalSolta"
 e.Texture="rbxasset://textures/particles/smoke_main.dds"
 e.Enabled=false
 e.Rate=4
 e.Lifetime=NumberRange.new(2.0,2.85)
 e.EmissionDirection=Enum.NormalId.Bottom
 e.Speed=NumberRange.new(1.3,3.2)
 e.Acceleration=Vector3.new(.25,-7.5,.10)
 e.SpreadAngle=Vector2.new(33,33)
 e.Rotation=NumberRange.new(0,360)
 e.RotSpeed=NumberRange.new(-17,17)
 e.Color=ColorSequence.new(Color3.fromRGB(164,143,119),Color3.fromRGB(125,116,105))
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.10),NumberSequenceKeypoint.new(.58,.48),NumberSequenceKeypoint.new(1,.85)})
 e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.97),NumberSequenceKeypoint.new(.19,.52),NumberSequenceKeypoint.new(.69,.69),NumberSequenceKeypoint.new(1,1)})
 e.LightInfluence=.54
 e.Parent=nozzle
 table.insert(dust,e)
end
local beacon=fixture("LuzDeSaida",CFrame.new(0,58,25.1)):FindFirstChildOfClass("PointLight") or Instance.new("PointLight")
beacon.Color=Color3.fromRGB(244,190,116)
beacon.Brightness=1.5
beacon.Range=16
beacon.Enabled=false
beacon.Parent=room.Origem.LuzDeSaida

-- velocidade integrada: carga gradual, giro quase constante, frenagem longa
local function travel(t)
 local up,down=.26,.37
 local full=1-(up+down)/2
 if t<up then return (t/2-up*math.sin(math.pi*t/up)/(2*math.pi))/full end
 if t<=1-down then return (t-up/2)/full end
 local left=1-t
 return 1-(left/2-down*math.sin(math.pi*left/down)/(2*math.pi))/full
end
local function spin()
 local sector=math.round(angle/stepAngle)%12
 local options={2,3,4,5,7}
 local steps=options[rng:NextInteger(1,#options)]
 local start=sector*stepAngle
 local finish=(sector+steps)%12
 local lastSector=-1
 room:SetAttribute("InicioDoGiro",workspace:GetServerTimeNow())
 for _,e in ipairs(dust) do e.Enabled=true end
 animate(spinDuration,function(t)
  local a=start+steps*stepAngle*travel(t)
  spinAt(a)
  local crossing=math.round(a/stepAngle)%6
  if crossing~=lastSector then
   tint(colors[crossing+1])
   lastSector=crossing
  end
 end)
 for _,e in ipairs(dust) do e.Enabled=false end
 room:SetAttribute("InicioDoGiro",nil)
 angle=finish*stepAngle
 spinAt(angle)
 return finish%6
end

-- saida: a ponte desce nas correntes, bate no tablado, e as duas folhas abrem para a escada
local function openExit()
 event("Ponte")
 animate(3.0,function(t)
  local k=t<.12 and (t/.12)^2*.12 or t
  bridgeAt(math.pi/2*(1-k^1.35))
 end)
 bridgeModel.Colisor.CanCollide=true
 animate(.28,function(t) bridgeAt(math.rad(2.2)*math.sin(math.pi*t)) end)
 bridgeAt(0)
 task.wait(.4)
 event("Porta")
 task.wait(.6)
 doorModel.Colisor.CanCollide=false
 animate(2.3,function(t)
  local e=t*t*(3-2*t)
  for i,leaf in ipairs(leaves) do
   if leaf then
    local k=math.clamp((t-(i-1)*.06)/(1-.06),0,1)
    k=k*k*(3-2*k)
    local hinge=room:GetPivot()*leaf:GetAttribute("Dobradica")
    leaf:PivotTo(hinge*CFrame.Angles(0,math.rad(86)*k*(i==1 and -1 or 1),0))
   end
  end
  if stairLight then stairLight.Enabled=e>.3 end
 end)
 leavesAt(1)
end

local function round()
 setPhase("Em jogo")
 local deadline=os.clock()+40
 for r=1,4 do
  display.Text="◆   "..r.." / 4   ◆"
  event("Rodada")
  local pick=spin()
  room:SetAttribute("Simbolo",labels[pick+1])
  display.Text=labels[pick+1]
  tint(colors[pick+1])
  wash.Color=Color3.fromRGB(238,217,189):Lerp(colors[pick+1],.62)
  fadeSymbols(1,.95)
  event("Contagem")
  task.wait(3.65)
  local wrong={}
  for _,tile in ipairs(plates) do
   if tile:GetAttribute("Simbolo")~=pick then
    table.insert(wrong,tile)
    tile.Colisor.CanCollide=false
   end
  end
  event("AlcapaoAbre")
  animate(.43,function(t) for _,tile in ipairs(wrong) do tilt(tile,t*t) end end)
  task.wait(.94)
  event("AlcapaoFecha")
  animate(.60,function(t) for _,tile in ipairs(wrong) do tilt(tile,1-t) end end)
  for _,tile in ipairs(wrong) do tile.Colisor.CanCollide=true end
  fadeSymbols(0,.42)
  task.wait(math.max(.02,deadline-(4-r)*10-os.clock()))
 end
 local survivor=false
 for _,p in ipairs(players:GetPlayers()) do
  local v=position(p.Character)
  if v and math.abs(v.X)<18.5 and math.abs(v.Z)<22.5 and v.Y>=51 and v.Y<82 then survivor=true end
 end
 wash.Color=survivor and Color3.fromRGB(152,225,173) or Color3.fromRGB(239,187,128)
 if survivor then
  display.Text="A PONTE ESTÁ DESCENDO"
  setPhase("Abrindo saida")
  openExit()
  solved=true
  beacon.Enabled=true
  display.Text="SAÍDA ABERTA • DESÇA A ESCADA"
  setPhase("Concluido")
 else
  display.Text="◆"
  setPhase("Aguardando")
 end
 active=false
end
exitClosed()
if stairLight then stairLight.Enabled=false end

setPhase("Aguardando")
local cooldown={}
local preview=room.Name=="Previa_SalaDaRoleta"
local function entrance(v)
 return v.Y>=-1 and v.Y<=10 and math.abs(v.X)<=6 and v.Z>=27 and v.Z<=35
end
local function onDeck(v)
 return v.Y>52.2 and v.Y<62 and math.abs(v.X)<=17.6 and math.abs(v.Z)<=21.2
end
local function nearPortal(v,sign)
 return math.abs(v.X)<=9 and v.Y>=-1 and v.Y<=12 and math.abs(v.Z-sign*33)<=11
end
local function stairs(v)
 return math.abs(v.X)<3.35 and v.Y>44 and v.Y<60 and v.Z>28.1 and v.Z<33.3
end
-- leva o jogador com a tela escura; o servidor so move depois que o cliente escureceu
local function pass(p,kind,x,y,z,north)
 cooldown[p]=os.clock()+2.6
 fade(p,kind)
 task.delay(.45,function()
  local c=p.Character
  if c and c.Parent and position(c) then move(c,x,y,z,north) end
 end)
end
local function anchor(sign)
 local a=Instance.new("Attachment")
 a.Name="InicioDaRoleta"
 a.Position=Vector3.new(0,3.6,sign*32.8)
 a.Parent=room.Origem
 local prompt=Instance.new("ProximityPrompt")
 prompt.ActionText="Iniciar desafio"
 prompt.ObjectText="Sala da Roleta"
 prompt.RequiresLineOfSight=false
 prompt.MaxActivationDistance=10
 prompt.Parent=a
 return prompt
end
local prompts={}
local function refreshPrompts()
 for _,prompt in ipairs(prompts) do prompt.Enabled=not active and not solved end
end
local function gather(requester,sign)
 if active or solved then return end
 active=true
 setPhase("Reunindo")
 refreshPrompts()
 display.Text="PREPARE-SE"
 task.delay(2,function()
  if not room:IsDescendantOf(workspace) then return end
  local count=0
  local going={}
  for _,p in ipairs(players:GetPlayers()) do
   local v=position(p.Character)
   if v then
    if onDeck(v) then
     count+=1
    elseif entrance(v) or (p==requester and nearPortal(v,sign)) then
     table.insert(going,{p,count})
     fade(p,"Sobe")
     cooldown[p]=os.clock()+2.6
     count+=1
    end
   end
  end
  if #going>0 then
   task.wait(.45)
   for _,g in ipairs(going) do
    local c=g[1].Character
    if c and position(c) then move(c,-16+(g[2]%8)*4.3,55.6,16.6-(math.floor(g[2]/8)%9)*3.8,true) end
   end
   task.wait(1.1)
  end
  if count>0 then
   round()
  else
   active=false
   display.Text="◆"
   setPhase("Aguardando")
  end
  refreshPrompts()
 end)
end
local function connectPortal(sign)
 local prompt=anchor(sign)
 table.insert(prompts,prompt)
 prompt.Triggered:Connect(function(p)
  local v=position(p.Character)
  if v and nearPortal(v,sign) then gather(p,sign) end
 end)
end
connectPortal(1)
if preview then connectPortal(-1) end
players.PlayerRemoving:Connect(function(p) cooldown[p]=nil end)
while room:IsDescendantOf(workspace) do
 for _,p in ipairs(players:GetPlayers()) do
  local c=p.Character
  local v,h=position(c)
  if v and math.abs(v.X)<26.6 and math.abs(v.Z)<27 and v.Y<7.6 and v.Y> -8 then
   h.Health=0
  elseif v and (cooldown[p] or 0)<os.clock() then
   if solved then
    if stairs(v) then
     pass(p,"Desce",0,3.8,-32,true)
    elseif math.abs(v.X)<5.9 and v.Y>0 and v.Y<9 and v.Z>27.4 and v.Z<30.4 then
     pass(p,"Passa",0,3.8,-32,true)
    elseif math.abs(v.X)<5.9 and v.Y>0 and v.Y<9 and v.Z< -27.4 and v.Z> -30.4 then
     pass(p,"Passa",0,3.8,32,false)
    end
   elseif not active and (entrance(v) or onDeck(v)) then
    gather(p,1)
   end
  end
 end
 task.wait(.08)
end
]====]
	sala.Desafio.Disabled = false
	CollectionService:AddTag(sala, "Invokyr_RoletaPesada")
	table.insert(feito, "Desafio novo")
	table.insert(relatorio, sala:GetFullName() .. ": " .. table.concat(feito, ", "))
end
if importado then
	importado.Name = "Roleta-Porta_importacao"
	importado.Parent = guarda
end

-- ------------------------------------------------------------------ 6. sons no cliente
local REGIOES = [[
{
	Eixo = { 0.5000, 4.5000, true },
	Estrutura = { 5.2500, 11.2500, true },
	Poeira = { 12.0000, 16.0000, true },
	Lava = { 16.7500, 24.7500, true },
	Catraca1 = { 25.5000, 28.4000 },
	Catraca2 = { 29.1500, 32.0500 },
	Catraca3 = { 32.8000, 35.7000 },
	Arranque = { 36.4500, 40.1500 },
	Freio = { 40.9000, 45.2000 },
	Rodada = { 45.9500, 52.4500 },
	Simbolos = { 53.2000, 55.9000 },
	SimbolosVoltam = { 56.6500, 58.8500 },
	Contagem = { 59.6000, 64.2500 },
	AlcapaoAbre = { 65.0000, 69.2000 },
	AlcapaoFecha = { 69.9500, 73.4500 },
	Chiado = { 74.2000, 78.2000 },
	Ponte = { 78.9500, 84.9500 },
	Porta = { 85.7000, 90.4000 },
	Escada = { 91.1500, 94.4500 },
}
]]
local function serializa(t)
	local partes = {}
	for k, v in pairs(t) do table.insert(partes, k .. " = " .. tostring(v)) end
	table.sort(partes)
	return "{ " .. table.concat(partes, ", ") .. " }"
end
local fonte = [==[
-- INVOKYR - Sons da Sala da Roleta (LocalScript). Instalado pelo Script 22.
-- Nao edite aqui: mude o CONFIG do Script 22 e rode de novo.
-- Todos os sons estao num arquivo so (SonsDaRoleta.ogg); cada som e um pedaco dele (PlaybackRegion).
--   roda gigante: lingueta de madeira batendo em cada pino (mais forte e mais rapido quanto mais rapido gira),
--   eixo gemendo enquanto gira, trava de ferro soltando na partida e a sapata freando ate o baque final
--   | tablado e vigas tremendo, correntes do teto e cal escorrendo durante o giro | sino grave a cada rodada
--   | mecanismo engatilhando os alcapoes enquanto os simbolos somem | alcapoes despencando e voltando
--   | lava borbulhando no poco | quem cai na lava | correntes soltando a ponte e o baque no tablado
--   | ferrolho e as duas folhas da porta abrindo | passos descendo a escada com a tela escura
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local ID = "--@@ID@@"
local REG = --@@REGIOES@@
local VOL = --@@VOLUMES@@

local jogador = Players.LocalPlayer
local pasta2D = Instance.new("Folder")
pasta2D.Name = "Invokyr_SonsDaRoleta"
pasta2D.Parent = SoundService

local function som(nome, pai, volume, perto, longe)
	local r = REG[nome]
	local s = Instance.new("Sound")
	s.Name = nome
	s.SoundId = ID
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(r[1], r[2])
	if r[3] then
		s.Looped = true
		s.LoopRegion = NumberRange.new(r[1], r[2])
	end
	s.Volume = volume
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = perto or 12
	s.RollOffMaxDistance = longe or 120
	s.Parent = pai
	return s
end

local function emissor(pasta, nome, cf)
	local p = Instance.new("Part")
	p.Name = nome; p.Size = Vector3.new(0.2, 0.2, 0.2); p.Transparency = 1
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.CFrame = cf; p.Parent = pasta
	return p
end

local function tocar(s, velocidade, volume)
	s.PlaybackSpeed = velocidade or 1
	if volume then s.Volume = volume end
	s.TimePosition = REG[s.Name][1]
	s:Play()
end

-- ------------------------------------------------------------------ tela escura nas passagens
local gui, veu
local function prepararVeu()
	if veu and veu.Parent then return end
	local pg = jogador:FindFirstChildOfClass("PlayerGui") or jogador:WaitForChild("PlayerGui")
	gui = Instance.new("ScreenGui")
	gui.Name = "Invokyr_Passagem"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.Parent = pg
	veu = Instance.new("Frame")
	veu.Name = "Escuro"
	veu.Size = UDim2.fromScale(1, 1)
	veu.BackgroundColor3 = Color3.new(0, 0, 0)
	veu.BackgroundTransparency = 1
	veu.BorderSizePixel = 0
	veu.Parent = gui
end
local sEscada = som("Escada", pasta2D, VOL.Escada)
local passagemAtual = 0
jogador:GetAttributeChangedSignal("InvokyrTransicao"):Connect(function()
	local v = jogador:GetAttribute("InvokyrTransicao")
	if type(v) ~= "string" then return end
	prepararVeu()
	passagemAtual += 1
	local minha = passagemAtual
	tocar(sEscada, string.match(v, "^Sobe") and 1.06 or 1)
	TweenService:Create(veu, TweenInfo.new(0.35, Enum.EasingStyle.Sine), { BackgroundTransparency = 0 }):Play()
	task.delay(1.05, function()
		if minha ~= passagemAtual then return end
		TweenService:Create(veu, TweenInfo.new(0.7, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 }):Play()
	end)
end)

-- ------------------------------------------------------------------ uma sala
local salas = {}
local PINO = math.pi / 12          -- 24 pinos na roda (dois por setor), entre as paradas

local function preparar(sala)
	local arena = sala:FindFirstChild("Arena")
	if not arena or not arena:FindFirstChild("Roleta") or salas[sala] then return end
	local O = sala:GetPivot()
	local pasta = Instance.new("Folder"); pasta.Name = "Roleta_SonsLocal"; pasta.Parent = sala
	local e = { pasta = pasta, arena = arena, w = 0, caidos = {}, proxCatraca = 1, proxChiado = 1 }
	-- roda
	e.roda = emissor(pasta, "Roda", O * CFrame.new(0, 52, -23))
	e.sEixo = som("Eixo", e.roda, 0, 22, 170)
	e.sArranque = som("Arranque", e.roda, VOL.Arranque, 22, 170)
	e.sFreio = som("Freio", e.roda, VOL.Freio, 22, 170)
	e.catracas = {}
	for i = 1, 6 do
		table.insert(e.catracas, som("Catraca" .. ((i - 1) % 3 + 1), e.roda, VOL.Catraca, 22, 170))
	end
	-- estrutura, correntes e cal do teto
	e.sEstrutura = som("Estrutura", emissor(pasta, "Estrutura", O * CFrame.new(0, 60, -4)), 0, 26, 150)
	e.poeira = {}
	for i, pos in ipairs({ Vector3.new(-12, 74, -13), Vector3.new(10, 74, -7), Vector3.new(4, 74, 12) }) do
		table.insert(e.poeira, som("Poeira", emissor(pasta, "Poeira" .. i, O * CFrame.new(pos)), 0, 12, 80))
	end
	-- sino (no painel), mecanismo e alcapoes (embaixo do tablado)
	local painel = arena:FindFirstChild("Painel")
	e.sRodada = som("Rodada", emissor(pasta, "Sino", painel and painel.CFrame or O * CFrame.new(0, 75, -25)), VOL.Rodada, 24, 200)
	e.tablado = emissor(pasta, "Tablado", O * CFrame.new(0, 49.5, 0))
	e.sContagem = som("Contagem", e.tablado, VOL.Contagem, 20, 140)
	e.sSimbolos = som("Simbolos", e.tablado, VOL.Simbolos, 20, 120)
	e.sVoltam = som("SimbolosVoltam", e.tablado, VOL.Simbolos * 0.8, 20, 120)
	e.sAbre = som("AlcapaoAbre", e.tablado, VOL.Alcapao, 26, 200)
	e.sFecha = som("AlcapaoFecha", e.tablado, VOL.Alcapao * 0.9, 26, 200)
	-- saida: ponte e porta
	e.saida = emissor(pasta, "Saida", O * CFrame.new(0, 56, 26.6))
	e.sPonte = som("Ponte", e.saida, VOL.Ponte, 20, 170)
	e.sPorta = som("Porta", e.saida, VOL.Porta, 16, 140)
	-- lava no poco: tres bocas, cada uma num ponto diferente do loop
	e.lava = {}
	for i, pos in ipairs({ Vector3.new(-13, 6.5, -11), Vector3.new(13, 6.5, 10), Vector3.new(0, 6.5, 0) }) do
		local s = som("Lava", emissor(pasta, "Lava" .. i, O * CFrame.new(pos)), VOL.Lava, 16, 130)
		s.TimePosition = REG.Lava[1] + (i - 1) * 2.6
		s:Play()
		table.insert(e.lava, s)
	end
	e.chiados = {}
	for i = 1, 3 do
		local p = emissor(pasta, "Chiado" .. i, O * CFrame.new(0, 6, 0))
		table.insert(e.chiados, { p = p, s = som("Chiado", p, VOL.Chiado, 14, 160) })
	end
	-- eventos que o Desafio manda
	sala:GetAttributeChangedSignal("SomRoleta"):Connect(function()
		local nome = string.match(tostring(sala:GetAttribute("SomRoleta") or ""), "^(%a+)#")
		if nome == "Rodada" then tocar(e.sRodada, 0.98 + math.random() * 0.04)
		elseif nome == "Contagem" then tocar(e.sContagem); tocar(e.sSimbolos)
		elseif nome == "AlcapaoAbre" then tocar(e.sAbre, 0.97 + math.random() * 0.06)
		elseif nome == "AlcapaoFecha" then
			tocar(e.sFecha, 0.97 + math.random() * 0.06)
			task.delay(0.6, function() if e.sVoltam.Parent then tocar(e.sVoltam) end end)
		elseif nome == "Ponte" then tocar(e.sPonte)
		elseif nome == "Porta" then tocar(e.sPorta)
		end
	end)
	sala:GetAttributeChangedSignal("InicioDoGiro"):Connect(function()
		local ini = sala:GetAttribute("InicioDoGiro")
		if type(ini) == "number" and workspace:GetServerTimeNow() - ini < 0.6 then
			e.giro, e.freou = ini, false
			tocar(e.sArranque, 0.97 + math.random() * 0.05)
		end
	end)
	salas[sala] = e
end

local function anguloDaRoda(sala, e)
	local dial = e.arena:FindFirstChild("Roleta")
	if not dial then return nil end
	local r = sala:GetPivot():ToObjectSpace(dial:GetPivot())
	return math.atan2(r.RightVector.Y, r.RightVector.X)
end

local function catraca(e, forca)
	local s = e.catracas[e.proxCatraca]
	e.proxCatraca = e.proxCatraca % #e.catracas + 1
	tocar(s, 0.93 + 0.08 * forca + (math.random() - 0.5) * 0.04, VOL.Catraca * (0.45 + 0.55 * forca))
end

local function noPoco(sala, pos)
	local l = sala:GetPivot():PointToObjectSpace(pos)
	return math.abs(l.X) < 26.6 and math.abs(l.Z) < 27 and l.Y < 10.5 and l.Y > -8, l
end

local function atualizar(sala, e, dt)
	-- roda: angulo, velocidade e cada pino que passa pela lingueta
	local a = anguloDaRoda(sala, e)
	if a then
		if e.ang then
			local d = (a - e.ang + math.pi) % (2 * math.pi) - math.pi
			e.acum += d
			e.w += (math.abs(d) / math.max(dt, 1 / 240) - e.w) * math.min(1, dt * 5)
			local pino = math.floor(e.acum / PINO + 0.5)
			if pino ~= e.pino and math.abs(d) > 1e-4 then
				catraca(e, math.clamp(e.w / 1.4, 0, 1))
			end
			e.pino = pino
		else
			e.acum = a
			e.pino = math.floor(a / PINO + 0.5)
		end
		e.ang = a
	end
	local giro = math.clamp(e.w / 1.0, 0, 1)
	local ex = e.sEixo
	local alvo = VOL.Eixo * giro ^ 0.7
	ex.Volume += (alvo - ex.Volume) * math.min(1, dt * 6)
	ex.PlaybackSpeed = 0.8 + 0.25 * math.clamp(e.w / 1.4, 0, 1)
	if ex.Volume > 0.01 and not ex.IsPlaying then ex:Play() elseif ex.Volume <= 0.01 and ex.IsPlaying then ex:Stop() end
	-- tremor, correntes e cal: mesma envoltoria da camera (Invokyr_TremorDaRoleta)
	local t = e.giro and (workspace:GetServerTimeNow() - e.giro) or -1
	if t >= 0 and t < 3.9 then
		local forca = math.sin(math.pi * t / 3.9) ^ 0.8
		e.sEstrutura.Volume = VOL.Estrutura * forca
		if not e.sEstrutura.IsPlaying then e.sEstrutura.TimePosition = REG.Estrutura[1] + math.random() * 4; e.sEstrutura:Play() end
		for _, s in ipairs(e.poeira) do
			s.Volume = VOL.Poeira * math.min(1, t / 0.4, (3.9 - t) / 0.6)
			if not s.IsPlaying then s.TimePosition = REG.Poeira[1] + math.random() * 3; s:Play() end
		end
		if t >= 2.35 and not e.freou then
			e.freou = true
			if t < 2.6 then tocar(e.sFreio, 0.98 + math.random() * 0.04) end
		end
	else
		if e.sEstrutura.IsPlaying then e.sEstrutura:Stop() end
		for _, s in ipairs(e.poeira) do if s.IsPlaying then s:Stop() end end
		if t >= 3.9 then e.giro = nil end
	end
	-- alguem caiu na lava (qualquer jogador, para todo mundo ouvir)
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local raiz = c and c:FindFirstChild("HumanoidRootPart")
		if raiz then
			local dentro, l = noPoco(sala, raiz.Position)
			if dentro and not e.caidos[c] then
				e.caidos[c] = true
				local ch = e.chiados[e.proxChiado]
				e.proxChiado = e.proxChiado % #e.chiados + 1
				ch.p.CFrame = sala:GetPivot() * CFrame.new(l.X, 6, l.Z)
				tocar(ch.s, 0.95 + math.random() * 0.1)
			elseif not dentro and e.caidos[c] and l.Y > 20 then
				e.caidos[c] = nil
			end
		end
	end
	for c in pairs(e.caidos) do
		if not c.Parent then e.caidos[c] = nil end
	end
end

local function limpar(sala)
	local e = salas[sala]
	if not e then return end
	e.pasta:Destroy()
	salas[sala] = nil
end

local relogio = 0
RunService.Heartbeat:Connect(function(dt)
	relogio += dt
	if relogio > 0.5 then
		relogio = 0
		for _, sala in ipairs(CollectionService:GetTagged("Invokyr_RoletaPesada")) do
			if sala:IsDescendantOf(workspace) then preparar(sala) end
		end
		for sala in pairs(salas) do
			if not sala:IsDescendantOf(workspace) then limpar(sala) end
		end
	end
	for sala, e in pairs(salas) do
		if sala.Parent then atualizar(sala, e, dt) end
	end
end)
]==]
fonte = string.gsub(fonte, "\"%-%-@@ID@@\"", function() return "\"" .. id .. "\"" end)
fonte = string.gsub(fonte, "%-%-@@VOLUMES@@", function() return serializa(CONFIG.VOLUMES) end)
fonte = string.gsub(fonte, "%-%-@@REGIOES@@", function() return REGIOES end)
local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local ls = sps:FindFirstChild("Invokyr_SonsDaRoleta")
if ls and not ls:IsA("LocalScript") then error("[Invokyr] Ja existe um Invokyr_SonsDaRoleta que nao e LocalScript.") end
if not ls then ls = Instance.new("LocalScript"); ls.Name = "Invokyr_SonsDaRoleta"; ls.Parent = sps end
ls.Source = fonte
ls.Disabled = false

print("========== INVOKYR 22: SALA DA ROLETA ==========")
for _, l in ipairs(relatorio) do print("  " .. l) end
print("  LocalScript Invokyr_SonsDaRoleta instalado com o audio " .. id)
print("  O que saiu esta em ServerStorage > Invokyr_Backup > " .. guarda.Name)
print("Teste: Play Here na entrada da Previa_SalaDaRoleta, com som ligado.")
