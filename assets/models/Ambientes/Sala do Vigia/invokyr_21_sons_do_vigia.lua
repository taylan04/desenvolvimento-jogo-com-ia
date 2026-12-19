--[[
INVOKYR - Script 21: SONS DA SALA DO VIGIA (so script; o audio e um arquivo so)
================================================================================
  1. Suba o SonsDoVigia.ogg (VIEW > Asset Manager > Import), copie o ID e cole em SONS_ID abaixo.
  2. Jogo PARADO. Cole este script na Command Bar e aperte Enter.

Instala o LocalScript Invokyr_SonsDoVigia em StarterPlayer > StarterPlayerScripts. Ele nao mexe em
nada da sala (Desafio e Tremor ficam como estao): so escuta o que eles fazem e toca:
  - ambiente do salao (ar, zumbido grave da pedra, gotas longe) enquanto voce esta dentro;
  - portao de pedra caindo quando o desafio comeca, e subindo quando termina;
  - as placas do painel virando e um sino grave a cada rodada;
  - o tremor: terremoto grave, rachaduras na pedra e os lampioes dos nichos chacoalhando;
  - cal escorrendo das nervuras do teto;
  - cada lasca de pedra que cai: bate e quica no chao onde ela cai (3 pedrinhas diferentes);
  - espinhos subindo (aco raspando e travando) e descendo (raspando e encaixando), saindo dos
    quadrantes onde eles estao;
  - a estatua deslizando: pedra arrastando em pedra, cascalho esmagado, ferro rangendo e o
    encaixe final; depois dois sinos quando a passagem e liberada.
Pode rodar de novo quando quiser (trocar ID ou volumes).
]]
local CONFIG = {
	SONS_ID = "74064987815805",            -- ID do SonsDoVigia.ogg (so o numero serve)
	VOLUMES = {
		Ambiente = 0.35, Portao = 1.0, Painel = 0.55, Tremor = 0.9, Poeira = 0.28, Lascas = 0.45,
		Espinhos = 0.6, Estatua = 1.0, Liberada = 0.6,
	},
}
local RunService = game:GetService("RunService")
if RunService:IsRunning() then
	error("[Invokyr] Pare o jogo (Stop) antes de rodar o Script 21.")
end
local id = tostring(CONFIG.SONS_ID or "")
if id == "" then
	error("[Invokyr] Falta o SONS_ID: suba o SonsDoVigia.ogg (Asset Manager > Import), copie o ID e cole no comeco do script.")
end
if not string.find(id, "^rbxasset") then id = "rbxassetid://" .. (string.match(id, "%d+") or "") end
local function serializa(t)
	local partes = {}
	for k, v in pairs(t) do table.insert(partes, k .. " = " .. tostring(v)) end
	table.sort(partes)
	return "{ " .. table.concat(partes, ", ") .. " }"
end
local fonte = [==[
-- INVOKYR - Sons da Sala do Vigia (LocalScript). Instalado pelo Script 21.
-- Nao edite aqui: mude o CONFIG do Script 21 e rode de novo.
-- Nao mexe em nada da sala: so escuta o que o Desafio e o Tremor ja fazem e toca o som certo na hora certa.
-- Todos os sons estao num arquivo so (SonsDoVigia.ogg); cada som e um pedaco dele (PlaybackRegion).
--   ambiente do salao (so dentro da sala) | portao de pedra fechando e abrindo | placas do painel virando
--   e o sino da rodada | tremor (terremoto, rachaduras, lampioes chacoalhando) | cal escorrendo do teto
--   | cada lasca que cai bate e quica no chao | espinhos subindo e travando, descendo e encaixando
--   | estatua deslizando pedra contra pedra e travando | sinos quando a passagem e liberada
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local ID = "--@@ID@@"
local REG = {
	Ambiente = { 0.5, 24.5, true },
	Tremor = { 25.25, 31.25, true },
	Poeira = { 32.0, 36.0, true },
	Lasca1 = { 36.75, 37.65 },
	Lasca2 = { 38.4, 39.3 },
	Lasca3 = { 40.05, 40.95 },
	EspinhosSobem = { 41.7, 44.9 },
	EspinhosDescem = { 45.65, 48.25 },
	PortaoFecha = { 49.0, 54.0 },
	PortaoAbre = { 54.75, 58.55 },
	Painel = { 59.3, 64.3 },
	EstatuaDesliza = { 65.05, 74.55 },
	Liberada = { 75.3, 82.8 },
}
local VOL = --@@VOLUMES@@

local jogador = Players.LocalPlayer
local pasta2D = Instance.new("Folder")
pasta2D.Name = "Invokyr_SonsDoVigia"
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
	s.RollOffMaxDistance = longe or 110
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

local function tocar(s, velocidade)
	s.PlaybackSpeed = velocidade or 1
	s.TimePosition = REG[s.Name][1]
	s:Play()
end

-- ------------------------------------------------------------------ uma sala
local salas = {}

local function preparar(sala)
	local mec = sala:FindFirstChild("Mecanismo")
	if not mec or salas[sala] then return end
	local O = sala:GetPivot()
	local pasta = Instance.new("Folder"); pasta.Name = "Vigia_SonsLocal"; pasta.Parent = sala
	local e = { pasta = pasta, mec = mec, resto = {}, alturaAntes = 0, pico = 0, subindo = false }
	-- portao, painel, saida, estatua
	e.portao = emissor(pasta, "Portao", O * CFrame.new(0, 5, 27))
	e.sPortaoFecha = som("PortaoFecha", e.portao, VOL.Portao, 14, 140)
	e.sPortaoAbre = som("PortaoAbre", e.portao, VOL.Portao * 0.85, 14, 140)
	local painel = mec:FindFirstChild("Painel")
	e.painel = emissor(pasta, "Painel", painel and painel.CFrame or O * CFrame.new(-14, 10, -25.5))
	e.sPainel = som("Painel", e.painel, VOL.Painel, 16, 140)
	local saida = mec:FindFirstChild("Saida")
	e.saida = emissor(pasta, "Saida", saida and saida.CFrame or O * CFrame.new(0, 8.6, -25.2))
	e.sLiberada = som("Liberada", e.saida, VOL.Liberada, 20, 160)
	e.estatua = emissor(pasta, "Estatua", O * CFrame.new(0, 3, -22.6))
	e.sDesliza = som("EstatuaDesliza", e.estatua, VOL.Estatua, 16, 160)
	-- espinhos: um emissor por quadrante (som vem de onde os espinhos estao)
	e.quad = {}
	for qr = 0, 1 do
		for qc = 0, 1 do
			local p = emissor(pasta, "Espinhos" .. qr .. qc, O * CFrame.new(-13 + 26 * qc, 1.5, -13 + 26 * qr))
			e.quad[qr * 2 + qc] = { sobe = som("EspinhosSobem", p, VOL.Espinhos, 10, 120), desce = som("EspinhosDescem", p, VOL.Espinhos * 0.8, 10, 110) }
		end
	end
	-- cal escorrendo: tres pontos das nervuras do teto
	e.poeira = {}
	for i, pos in ipairs({ Vector3.new(-16.2, 33.8, 0), Vector3.new(5.5, 34.7, 11), Vector3.new(6.5, 34.7, -11) }) do
		local p = emissor(pasta, "Poeira" .. i, O * CFrame.new(pos))
		local s = som("Poeira", p, 0, 10, 70)
		table.insert(e.poeira, s)
	end
	-- lascas: varios emissores reaproveitados, cada um com as 3 pedrinhas
	e.lascas, e.proxLasca, e.ultimaLasca = {}, 1, 0
	for i = 1, 8 do
		local p = emissor(pasta, "Lasca" .. i, O)
		e.lascas[i] = { p = p, som("Lasca1", p, VOL.Lascas, 6, 70), som("Lasca2", p, VOL.Lascas, 6, 70), som("Lasca3", p, VOL.Lascas, 6, 70) }
	end
	-- 2D (dentro da sala ouve igual em todo canto)
	e.sAmbiente = som("Ambiente", pasta2D, 0)
	e.sTremor = som("Tremor", pasta2D, 0)
	-- estados que o Desafio muda
	sala:GetAttributeChangedSignal("Estado"):Connect(function()
		local est = sala:GetAttribute("Estado")
		if est == "Abrindo passagem" then
			e.estatua.CFrame = (mec:FindFirstChild("Vigia") and mec.Vigia:GetPivot() or e.estatua.CFrame) * CFrame.new(0, 3, 0)
			tocar(e.sDesliza)
		elseif est == "Concluido" then
			task.delay(0.6, function() tocar(e.sLiberada) end)
		end
	end)
	local leitura = painel and painel:FindFirstChild("Mapa") and painel.Mapa:FindFirstChild("Leitura")
	if leitura then
		leitura:GetPropertyChangedSignal("Text"):Connect(function()
			if string.sub(leitura.Text, 1, 6) == "RODADA" then tocar(e.sPainel, 0.97 + math.random() * 0.06) end
		end)
	end
	salas[sala] = e
end

local function lasca(e, pos)
	local agora = os.clock()
	if agora - e.ultimaLasca < 0.045 then return end
	e.ultimaLasca = agora
	local l = e.lascas[e.proxLasca]
	e.proxLasca = e.proxLasca % #e.lascas + 1
	l.p.CFrame = CFrame.new(pos)
	tocar(l[math.random(1, 3)], 0.85 + math.random() * 0.4)
end

-- acompanha a poeira local do Tremor (o ponto "Impactos" pula para onde cada lasca bate)
local function vigiarImpactos(sala, e)
	local fx = sala:FindFirstChild("Vigia_PoeiraLocal")
	local imp = fx and fx:FindFirstChild("Impactos")
	if imp and imp ~= e.impactos then
		e.impactos = imp
		imp:GetPropertyChangedSignal("CFrame"):Connect(function()
			if imp.Parent then lasca(e, imp.Position) end
		end)
	end
end

local function dentro(sala, pos)
	local l = sala:GetPivot():PointToObjectSpace(pos)
	return math.abs(l.X) < 27.2 and math.abs(l.Z) < 27.2 and l.Y > -1 and l.Y < 37
end

local function atualizar(sala, e, dt, raiz)
	local O = sala:GetPivot()
	local estou = raiz and dentro(sala, raiz.Position)
	-- ambiente: entra e sai devagar
	local alvo = estou and VOL.Ambiente or 0
	local a = e.sAmbiente
	a.Volume += (alvo - a.Volume) * math.min(1, dt * 1.5)
	if a.Volume > 0.005 and not a.IsPlaying then a:Play() elseif a.Volume <= 0.005 and a.IsPlaying then a:Stop() end
	-- o som da estatua anda junto com ela
	if e.sDesliza.IsPlaying and e.mec:FindFirstChild("Vigia") then e.estatua.CFrame = e.mec.Vigia:GetPivot() * CFrame.new(0, 3, 0) end
	-- portao: o Desafio teleporta entre 10,1 (aberto) e 0 (fechado)
	local g = e.mec:FindFirstChild("Entrada")
	if g then
		local h = O:ToObjectSpace(g:GetPivot()).Y
		if e.portaoAntes then
			if e.portaoAntes > 5 and h < 1 then tocar(e.sPortaoFecha)
			elseif e.portaoAntes < 1 and h > 5 then tocar(e.sPortaoAbre) end
		end
		e.portaoAntes = h
	end
	-- espinhos: altura do setor mais alto em relacao ao repouso
	local ag = e.mec:FindFirstChild("Agulhas")
	if ag then
		local altura, quads = 0, {}
		for _, p in ipairs(ag:GetChildren()) do
			if p:IsA("BasePart") then
				local y = O:PointToObjectSpace(p.Position).Y
				if not e.resto[p] or y < e.resto[p] then e.resto[p] = y end
				local hh = y - e.resto[p]
				if hh > altura then altura = hh end
				if hh > 0.05 then
					local r, c = string.match(p.Name, "(%d)(%d)$")
					if r then quads[math.floor(tonumber(r) / 2) * 2 + math.floor(tonumber(c) / 2)] = true end
				end
			end
		end
		if not e.subindo and e.alturaAntes < 0.08 and altura >= 0.08 then
			e.subindo, e.pico = true, altura
			for q in pairs(quads) do tocar(e.quad[q].sobe, 0.96 + math.random() * 0.08) end
			e.quadsAtivos = quads
		elseif e.subindo then
			if altura > e.pico then e.pico = altura end
			if altura < e.pico - 0.12 then
				e.subindo = false
				for q in pairs(e.quadsAtivos or {}) do tocar(e.quad[q].desce, 0.96 + math.random() * 0.08) end
			end
		end
		e.alturaAntes = altura
	end
	-- tremor e poeira: mesma envoltoria da camera do Tremor
	local ini, dur = sala:GetAttribute("TremorInicio"), sala:GetAttribute("TremorDuracao") or 5.8
	local t = ini and (workspace:GetServerTimeNow() - ini) or -1
	local tr = e.sTremor
	if t > 0 and t < dur then
		local deslizando = sala:GetAttribute("Estado") == "Abrindo passagem"
		local env = math.min(1, t / 0.22, (dur - t) / 0.28)
		local forca = env * (deslizando and 0.65 or (0.78 + 0.22 * t / dur))
		tr.Volume = VOL.Tremor * forca * (estou and 1 or 0.25)
		if not tr.IsPlaying then tr:Play() end
		for _, s in ipairs(e.poeira) do
			s.Volume = VOL.Poeira * env
			if not s.IsPlaying then s.TimePosition = REG.Poeira[1] + math.random() * 3; s:Play() end
		end
		vigiarImpactos(sala, e)
	else
		if tr.IsPlaying then tr:Stop() end
		for _, s in ipairs(e.poeira) do if s.IsPlaying then s:Stop() end end
	end
end

local function limpar(sala)
	local e = salas[sala]
	if not e then return end
	e.pasta:Destroy()
	e.sAmbiente:Destroy(); e.sTremor:Destroy()
	salas[sala] = nil
end

local relogio = 0
RunService.Heartbeat:Connect(function(dt)
	relogio += dt
	if relogio > 0.5 then
		relogio = 0
		for _, sala in ipairs(CollectionService:GetTagged("Invokyr_SalaDosEspinhos")) do
			if sala:IsDescendantOf(workspace) then preparar(sala) end
		end
		for sala in pairs(salas) do
			if not sala:IsDescendantOf(workspace) then limpar(sala) end
		end
	end
	local char = jogador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	for sala, e in pairs(salas) do
		if sala.Parent then atualizar(sala, e, dt, raiz) end
	end
end)
]==]
fonte = string.gsub(fonte, "\"%-%-@@ID@@\"", function() return "\"" .. id .. "\"" end)
fonte = string.gsub(fonte, "%-%-@@VOLUMES@@", function() return serializa(CONFIG.VOLUMES) end)
local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local ls = sps:FindFirstChild("Invokyr_SonsDoVigia")
if ls and not ls:IsA("LocalScript") then error("[Invokyr] Ja existe um Invokyr_SonsDoVigia que nao e LocalScript.") end
if not ls then ls = Instance.new("LocalScript"); ls.Name = "Invokyr_SonsDoVigia"; ls.Parent = sps end
ls.Source = fonte
ls.Disabled = false
local n = #game:GetService("CollectionService"):GetTagged("Invokyr_SalaDosEspinhos")
print("========== INVOKYR 21: SONS DA SALA DO VIGIA ==========")
print("  LocalScript Invokyr_SonsDoVigia instalado com o audio " .. id)
print("  Salas do Vigia encontradas no place: " .. n)
if n == 0 then warn("  Nenhuma Sala do Vigia instalada ainda: os sons comecam quando ela estiver no Workspace.") end
print("Teste: Play Here dentro da Previa_SalaDoVigia, com som ligado.")
