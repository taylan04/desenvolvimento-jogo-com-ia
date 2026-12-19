--[[==========================================================================
  Invokyr - Script 22: a mao segurando o tabuleiro, e a dica minimalista

  Cole na barra de comandos do Studio com o jogo PARADO (sem Play).

  O QUE ELE RESOLVE
  -----------------
  1. O "scan" ao pegar o tabuleiro. O Invokyr_TabuleiroMaoCliente antigo criava
     um FANTASMA verde translucido que ficava grudado na mira mostrando onde o
     tabuleiro ia cair. Era aquilo que parecia leitura de maquina. Foi embora.
  2. A barra grande no meio da tela. O Invokyr_PromptBonito antigo empilhava os
     prompts numa coluna em 62% da altura da tela, com caixas de 44px. Agora e
     uma caixinha pequena logo acima do painel dos totens, no mesmo estilo.
  3. A dica nao aparece toda vez. Nas tres primeiras vezes de cada acao ela
     aparece; depois so volta se passaram mais de 150 segundos daquela acao.
     Quem esta segurando o botao sempre ve, para enxergar a barra de progresso.
  4. A mao. Quem carrega o tabuleiro ve a MAO do personagem segurando a caixa
     por uma alca de couro, e a lanterna some da tela enquanto isso.

  POR QUE UMA ALCA, E NAO OS DEDOS NA BORDA
  -----------------------------------------
  A mao da lanterna foi esculpida fechada em volta de um cilindro de 0.17 stud
  e nao tem esqueleto. A borda da caixa tem 0.46. Abrir os dedos ate la, por
  deformacao, incha a mao inteira (testado, vira um balao). Entao a caixa ganhou
  uma alca de couro com a grossura exata do cano da lanterna: a mesma mao agarra
  a alca sem uma unica deformacao, e caixa de jogo antiga com alca e justamente
  o visual que voce quer.

  ANTES DE RODAR
  --------------
  Importe o Invokyr_TabuleiroMao.glb pelo Importador 3D. Ele vira um Model no
  Workspace com 7 pecas (VM_Mao, VM_Alca, VM_TAB_Caixa, VM_Tampa_N/S/E/W).
  Pode deixar onde caiu: este script acha pelo nome VM_Mao e leva para o lugar.

  O script guarda copias do que substitui em ServerStorage > Invokyr_Backup_22.
============================================================================]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if RunService:IsRunning() then
	warn("[Invokyr 22] Pare o Play antes de rodar. Nada foi alterado.")
	return
end

local recordo = ChangeHistoryService:TryBeginRecording("Invokyr 22: mao no tabuleiro")
local avisos = {}
local function nota(s) table.insert(avisos, s) end

-- ======================================================== 1. achar o modelo

local scriptsCliente = StarterPlayer:WaitForChild("StarterPlayerScripts")
local raiz = ReplicatedStorage:FindFirstChild("Invokyr")
if not raiz then
	warn("[Invokyr 22] Nao achei ReplicatedStorage > Invokyr. Rode os scripts anteriores primeiro.")
	return
end

local function acharImportado()
	-- ja instalado?
	local pronto = raiz:FindFirstChild("TabuleiroMao")
	if pronto and pronto:FindFirstChild("VM_Mao", true) then return pronto, true end
	-- recem importado: procura a peca VM_Mao em qualquer lugar do Workspace
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d.Name == "VM_Mao" and d:IsA("BasePart") then
			local m = d.Parent
			while m and not m:IsA("Model") do m = m.Parent end
			if m then return m, false end
		end
	end
	return nil, false
end

local modelo, jaInstalado = acharImportado()
if not modelo then
	warn("[Invokyr 22] Nao achei a peca VM_Mao. Importe o Invokyr_TabuleiroMao.glb " ..
		"pelo Importador 3D antes de rodar este script. Nada foi alterado.")
	return
end

local backup = ServerStorage:FindFirstChild("Invokyr_Backup_22")
if not backup then
	backup = Instance.new("Folder")
	backup.Name = "Invokyr_Backup_22"
	backup.Parent = ServerStorage
end

-- ======================================================== 2. preparar o modelo

do
	local antigo = raiz:FindFirstChild("TabuleiroMao")
	if antigo and antigo ~= modelo then
		antigo.Name = "TabuleiroMao_ANTIGO_" .. os.time()
		antigo.Parent = backup
		nota("modelo anterior guardado em ServerStorage > Invokyr_Backup_22")
	end

	modelo.Name = "TabuleiroMao"
	local mao = modelo:FindFirstChild("VM_Mao", true)
	modelo.PrimaryPart = mao

	local n = 0
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then
			-- viewmodel: nao colide, nao aparece em raycast, nao pesa, nao
			-- projeta sombra. Sem isso o tabuleiro na mao empurra o personagem.
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Massless = true
			p.Material = Enum.Material.SmoothPlastic
			n += 1
		end
	end
	modelo.Parent = raiz
	nota(("modelo %s com %d pecas em ReplicatedStorage > Invokyr > TabuleiroMao")
		:format(jaInstalado and "reconfigurado" or "instalado", n))
end

-- ======================================================== 3. a dica minimalista

local FONTE_PROMPT = [==[
--[[
Invokyr_PromptBonito - a dica de tecla, pequena, acima do painel dos totens

Substitui a coluna de caixas que ficava no meio da tela. Regras:
  . caixinha no estilo do painel dos totens (mesmo fundo, mesma fonte, mesmo
    canto arredondado), encostada logo acima dele
  . [tecla] seguido da frase da acao, e so
  . nao aparece sempre: as PRIMEIRAS_VEZES primeiras vezes de cada acao, e
    depois so se passaram INTERVALO segundos daquela mesma acao
  . quem esta segurando o botao sempre ve, senao fica sem a barra de progresso

Vale para TODO prompt do jogo. Se algum aparecer feio, e porque ficou no estilo
padrao do Roblox: ponha Style = Custom nele.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CFG = {
	PRIMEIRAS_VEZES = 3,     -- quantas vezes seguidas a dica aparece, por acao
	INTERVALO = 150,         -- depois disso, so volta a cada tantos segundos
	ALTURA_PAINEL = 64,      -- altura do painel dos totens
	MARGEM = 24,             -- a mesma margem que o painel dos totens usa
	FOLGA = 10,              -- espaco entre a dica e o painel
}

local CREME = Color3.fromRGB(236, 222, 190)
local OURO = Color3.fromRGB(198, 166, 94)
local FUNDO = Color3.fromRGB(16, 12, 10)

local jogador = Players.LocalPlayer
local tela = Instance.new("ScreenGui")
tela.Name = "Invokyr_Prompts"
tela.ResetOnSpawn = false
tela.IgnoreGuiInset = true
tela.DisplayOrder = 8
tela.Parent = jogador:WaitForChild("PlayerGui")

-- uma linha so, no canto, encostada em cima do painel dos totens
local coluna = Instance.new("Frame")
coluna.AnchorPoint = Vector2.new(0, 1)
coluna.Position = UDim2.new(0, CFG.MARGEM, 1, -(CFG.MARGEM + CFG.ALTURA_PAINEL + CFG.FOLGA))
coluna.Size = UDim2.new(0, 10, 0, 10)
coluna.AutomaticSize = Enum.AutomaticSize.XY
coluna.BackgroundTransparency = 1
coluna.Parent = tela

local lista = Instance.new("UIListLayout")
lista.FillDirection = Enum.FillDirection.Vertical
lista.HorizontalAlignment = Enum.HorizontalAlignment.Left
lista.VerticalAlignment = Enum.VerticalAlignment.Bottom
lista.Padding = UDim.new(0, 5)
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.Parent = coluna

local abertos = {}        -- prompt -> { linha, barra, segurando }
local historico = {}      -- texto da acao -> { vezes, ultima }

local function nomeDaTecla(prompt)
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "toque"
	end
	local k = prompt.KeyboardKeyCode
	if k == Enum.KeyCode.Unknown then return "E" end
	return (k.Name:gsub("^KeyCode%.", ""))
end

-- decide se vale a pena mostrar: as primeiras vezes sim, depois de vez em quando
local function valeMostrar(chave)
	local h = historico[chave]
	if not h then
		historico[chave] = { vezes = 1, ultima = os.clock() }
		return true
	end
	if h.vezes < CFG.PRIMEIRAS_VEZES then
		h.vezes += 1
		h.ultima = os.clock()
		return true
	end
	if os.clock() - h.ultima >= CFG.INTERVALO then
		h.ultima = os.clock()
		return true
	end
	return false
end

local function criar(prompt)
	local linha = Instance.new("Frame")
	linha.Size = UDim2.new(0, 10, 0, 30)
	linha.AutomaticSize = Enum.AutomaticSize.X
	linha.BackgroundColor3 = FUNDO
	linha.BackgroundTransparency = 1
	linha.BorderSizePixel = 0
	linha.ClipsDescendants = false
	linha.Parent = coluna

	local canto = Instance.new("UICorner"); canto.CornerRadius = UDim.new(0, 6); canto.Parent = linha
	local borda = Instance.new("UIStroke")
	borda.Color = OURO; borda.Thickness = 1; borda.Transparency = 1
	borda.Parent = linha

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 5); pad.PaddingRight = UDim.new(0, 11)
	pad.PaddingTop = UDim.new(0, 4); pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = linha

	local emLinha = Instance.new("UIListLayout")
	emLinha.FillDirection = Enum.FillDirection.Horizontal
	emLinha.VerticalAlignment = Enum.VerticalAlignment.Center
	emLinha.Padding = UDim.new(0, 8)
	emLinha.Parent = linha

	-- a caixinha da tecla, no feitio do painel dos totens
	local tampa = Instance.new("Frame")
	tampa.Size = UDim2.new(0, 22, 0, 22)
	tampa.BackgroundColor3 = Color3.fromRGB(34, 27, 21)
	tampa.BackgroundTransparency = 1
	tampa.BorderSizePixel = 0
	tampa.LayoutOrder = 1
	tampa.Parent = linha
	local cantoT = Instance.new("UICorner"); cantoT.CornerRadius = UDim.new(0, 4); cantoT.Parent = tampa
	local bordaT = Instance.new("UIStroke")
	bordaT.Color = OURO; bordaT.Thickness = 1; bordaT.Transparency = 1
	bordaT.Parent = tampa

	local tecla = Instance.new("TextLabel")
	tecla.Size = UDim2.new(1, 0, 1, 0)
	tecla.BackgroundTransparency = 1
	tecla.Font = Enum.Font.Garamond
	tecla.TextSize = 15
	tecla.TextColor3 = CREME
	tecla.TextTransparency = 1
	tecla.Text = nomeDaTecla(prompt)
	tecla.Parent = tampa

	local frase = Instance.new("TextLabel")
	frase.AutomaticSize = Enum.AutomaticSize.X
	frase.Size = UDim2.new(0, 0, 0, 22)
	frase.BackgroundTransparency = 1
	frase.Font = Enum.Font.Garamond
	frase.TextSize = 16
	frase.TextColor3 = CREME
	frase.TextTransparency = 1
	frase.TextXAlignment = Enum.TextXAlignment.Left
	frase.LayoutOrder = 2
	frase.Text = prompt.ActionText ~= "" and prompt.ActionText or "Usar"
	frase.Parent = linha

	-- barra de progresso de segurar: fio fino embaixo da caixinha
	local barra = Instance.new("Frame")
	barra.AnchorPoint = Vector2.new(0, 1)
	barra.Position = UDim2.new(0, 0, 1, 0)
	barra.Size = UDim2.new(0, 0, 0, 2)
	barra.BackgroundColor3 = OURO
	barra.BackgroundTransparency = 1
	barra.BorderSizePixel = 0
	barra.ZIndex = 3
	barra.Parent = linha

	return { linha = linha, borda = borda, tampa = tampa, bordaT = bordaT,
		tecla = tecla, frase = frase, barra = barra, visivel = false }
end

local function aparecer(reg, ligar)
	if reg.visivel == ligar then return end
	reg.visivel = ligar
	local t = TweenInfo.new(ligar and 0.16 or 0.22, Enum.EasingStyle.Quad)
	TweenService:Create(reg.linha, t, { BackgroundTransparency = ligar and 0.3 or 1 }):Play()
	TweenService:Create(reg.borda, t, { Transparency = ligar and 0.55 or 1 }):Play()
	TweenService:Create(reg.tampa, t, { BackgroundTransparency = ligar and 0.15 or 1 }):Play()
	TweenService:Create(reg.bordaT, t, { Transparency = ligar and 0.4 or 1 }):Play()
	TweenService:Create(reg.tecla, t, { TextTransparency = ligar and 0 or 1 }):Play()
	TweenService:Create(reg.frase, t, { TextTransparency = ligar and 0.08 or 1 }):Play()
end

ProximityPromptService.PromptShown:Connect(function(prompt, tipo)
	if tipo ~= Enum.ProximityPromptInputType.Touch
		and prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
	if abertos[prompt] then return end
	local reg = criar(prompt)
	abertos[prompt] = reg
	local chave = (prompt.ActionText ~= "" and prompt.ActionText or prompt:GetFullName())
	reg.chave = chave
	if valeMostrar(chave) then aparecer(reg, true) end
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	local reg = abertos[prompt]
	if not reg then return end
	abertos[prompt] = nil
	aparecer(reg, false)
	task.delay(0.3, function() if reg.linha then reg.linha:Destroy() end end)
end)

-- segurar: mostra a dica mesmo se ela estava escondida, senao o jogador segura
-- o botao sem nenhum retorno na tela
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	local reg = abertos[prompt]
	if not reg then return end
	aparecer(reg, true)
	local dur = math.max(prompt.HoldDuration, 0.01)
	reg.barra.BackgroundTransparency = 0.1
	reg.barra.Size = UDim2.new(0, 0, 0, 2)
	TweenService:Create(reg.barra, TweenInfo.new(dur, Enum.EasingStyle.Linear),
		{ Size = UDim2.new(1, 0, 0, 2) }):Play()
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	local reg = abertos[prompt]
	if not reg then return end
	TweenService:Create(reg.barra, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
	reg.barra.Size = UDim2.new(0, 0, 0, 2)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local reg = abertos[prompt]
	if reg then
		-- usou: nao precisa mais ser lembrado tao cedo
		local h = historico[reg.chave]
		if h then h.vezes = math.max(h.vezes, CFG.PRIMEIRAS_VEZES); h.ultima = os.clock() end
		TweenService:Create(reg.barra, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
	end
end)
]==]

-- ======================================================== 4. o tabuleiro na mao

local FONTE_MAO = [==[
--[[
Invokyr_TabuleiroMaoCliente - a mao segurando o tabuleiro

Diferencas para a versao anterior:
  . FOI EMBORA o fantasma verde que seguia a mira. Era ele que dava o ar de
    leitura de maquina. Mirar numa superficie continua valendo; so nao desenha
    mais nada no mundo.
  . no lugar de uma copia do tabuleiro flutuando, aparece o MODELO DA MAO
    segurando a caixa pela alca (ReplicatedStorage > Invokyr > TabuleiroMao).
  . enquanto carrega, a lanterna some da tela e suas luzes apagam. Ninguem
    segura lanterna e tabuleiro com a mesma mao.
  . os avisos de texto viraram uma linha curta no canto, no estilo do painel
    dos totens, no lugar da frase grande no meio da tela.

O balanco usa os MESMOS numeros do Invokyr_Cliente, de proposito: o tabuleiro
tem que ter o mesmo peso na mao que a lanterna tinha.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local CFG = {
	TECLA = Enum.KeyCode.V,
	ALCANCE = 14,
	INCLINACAO_MAXIMA = 0.7,

	-- iguais aos do Invokyr_Cliente, para a mao ter o mesmo peso
	POSICAO_MAO = Vector3.new(0.5, -0.55, -1.2),
	INCLINACAO = Vector3.new(4, 7, 0),
	SUAVIDADE = 10,
	BALANCO = 1.0,
	ESCALA = 0.85,

	-- onde a PEGADA da mao fica em relacao a camera, e de quanto o centro da
	-- caixa delimitadora do modelo esta dessa pegada. O segundo numero vem do
	-- Blender; o Roblox posiciona Model pelo centro, nao pela origem do arquivo.
	PEGADA_NA_TELA = Vector3.new(0.88, -0.82, -1.45),
	DELTA_CENTRO = Vector3.new(-0.9293, -0.5463, -0.5839),
}

local jogador = Players.LocalPlayer
local camera = workspace.CurrentCamera
local raiz = ReplicatedStorage:WaitForChild("Invokyr")
local remotes = raiz:WaitForChild("Remotes")
local evMao = remotes:WaitForChild("TabuleiroMao")
local evPedido = remotes:WaitForChild("TabuleiroPedido")
local molde = raiz:WaitForChild("TabuleiroMao")

local carregando = false
local modelo = nil
local alvoAtual = nil
local ligacao = nil
local luzesSalvas = nil

-- onde o PIVO do modelo vai parar, ja descontando o que o POSICAO_MAO ja aplica
local POS_MODELO = CFG.ESCALA * (CFG.PEGADA_NA_TELA + CFG.DELTA_CENTRO) - CFG.POSICAO_MAO

-- ---------------------------------------------------------------- aviso curto

local tela = Instance.new("ScreenGui")
tela.Name = "Invokyr_TabuleiroMao"
tela.ResetOnSpawn = false
tela.IgnoreGuiInset = true
tela.DisplayOrder = 7
tela.Parent = jogador:WaitForChild("PlayerGui")

local dica = Instance.new("TextLabel")
dica.AnchorPoint = Vector2.new(0, 1)
dica.Position = UDim2.new(0, 24, 1, -138)      -- acima do painel e da caixinha da tecla
dica.AutomaticSize = Enum.AutomaticSize.X
dica.Size = UDim2.new(0, 0, 0, 22)
dica.BackgroundTransparency = 1
dica.Font = Enum.Font.Garamond
dica.TextSize = 16
dica.TextColor3 = Color3.fromRGB(188, 176, 152)
dica.TextXAlignment = Enum.TextXAlignment.Left
dica.TextTransparency = 1
dica.Text = ""
dica.Parent = tela

local avisoId = 0
local function avisar(texto, segundos)
	avisoId += 1
	local meu = avisoId
	dica.Text = texto
	TweenService:Create(dica, TweenInfo.new(0.18), { TextTransparency = 0.05 }):Play()
	task.delay(segundos or 2.5, function()
		if meu == avisoId then
			TweenService:Create(dica, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		end
	end)
end

-- ---------------------------------------------------------------- lanterna

-- O Invokyr_Cliente reacende a luz rebatida TODO quadro, entao apagar uma vez
-- nao basta: a lista fica guardada e e apagada quadro a quadro. Varrer os
-- descendentes a cada quadro seria caro, por isso a lista e montada uma vez.
local pecasLanterna, listaLuzes = nil, nil

local function mapearLanterna()
	pecasLanterna, listaLuzes = {}, {}
	local m = camera:FindFirstChild("Invokyr_LanternaMao")
	local anc = workspace:FindFirstChild("Invokyr_LanternaLocal")
	for _, raizLuz in ipairs({ m, anc }) do
		if raizLuz then
			for _, d in ipairs(raizLuz:GetDescendants()) do
				if d:IsA("BasePart") then table.insert(pecasLanterna, d)
				elseif d:IsA("Light") then table.insert(listaLuzes, d) end
			end
		end
	end
end

local function lanternaVisivel(ligada)
	if not pecasLanterna then mapearLanterna() end
	for _, p in ipairs(pecasLanterna) do
		if p.Parent then
			-- LocalTransparencyModifier so vale neste cliente e nao briga com a
			-- propriedade Transparency que o Invokyr_Cliente mexe
			p.LocalTransparencyModifier = ligada and 0 or 1
		end
	end
	if not ligada then
		if not luzesSalvas then
			luzesSalvas = {}
			for _, l in ipairs(listaLuzes) do luzesSalvas[l] = l.Enabled end
		end
		for _, l in ipairs(listaLuzes) do
			if l.Parent then l.Enabled = false end
		end
	elseif luzesSalvas then
		-- o estado de verdade e o atributo que o servidor mantem: se o jogador
		-- apertou F enquanto carregava, o que guardamos ficou velho
		local personagem = jogador.Character
		local ligadaAgora = true
		if personagem and personagem:GetAttribute("LanternaLigada") ~= nil then
			ligadaAgora = personagem:GetAttribute("LanternaLigada") ~= false
		end
		for l, antes in pairs(luzesSalvas) do
			if l.Parent then l.Enabled = ligadaAgora and antes end
		end
		luzesSalvas = nil
		pecasLanterna = nil        -- remapeia: o modelo pode ter sido trocado
	end
end

-- ---------------------------------------------------------------- mira

local parametros = RaycastParams.new()
parametros.FilterType = Enum.RaycastFilterType.Exclude

-- varrer o workspace inteiro custa caro, e a mira roda todo quadro: acha uma
-- vez e guarda. So volta a procurar se o modelo guardado sumiu.
local tabuleiroCache = nil
local function acharTabuleiro()
	if tabuleiroCache and tabuleiroCache.Parent then return tabuleiroCache end
	tabuleiroCache = nil
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name == "Tabuleiro" and d:FindFirstChild("TAB_Caixa") then
			tabuleiroCache = d
			break
		end
	end
	return tabuleiroCache
end

local meiaAlturaCache = nil
local function mirar()
	local personagem = jogador.Character
	local tabuleiro = acharTabuleiro()
	local fora = { camera }
	if personagem then table.insert(fora, personagem) end
	if modelo then table.insert(fora, modelo) end
	if tabuleiro then table.insert(fora, tabuleiro) end
	parametros.FilterDescendantsInstances = fora

	local r = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * CFG.ALCANCE, parametros)
	if not r then return nil end
	if r.Normal.Y < CFG.INCLINACAO_MAXIMA then return nil end   -- parede ou rampa

	local olhar = camera.CFrame.LookVector
	local frente = Vector3.new(olhar.X, 0, olhar.Z)
	if frente.Magnitude < 0.01 then frente = Vector3.new(0, 0, -1) end

	if not meiaAlturaCache and tabuleiro then
		local _, tamanho = tabuleiro:GetBoundingBox()
		meiaAlturaCache = tamanho.Y / 2
	end
	local meiaAltura = meiaAlturaCache or 0.5
	local pousa = r.Position + Vector3.new(0, meiaAltura + 0.02, 0)
	return CFrame.lookAt(pousa, pousa + frente.Unit)
end

-- ---------------------------------------------------------------- carregar

local function pararDeCarregar()
	if ligacao then ligacao:Disconnect(); ligacao = nil end
	if modelo then modelo:Destroy(); modelo = nil end
	alvoAtual = nil
	lanternaVisivel(true)
end

local function comecarACarregar()
	pararDeCarregar()

	modelo = molde:Clone()
	modelo.Name = "Invokyr_TabuleiroNaMao"
	if CFG.ESCALA ~= 1 then modelo:ScaleTo(CFG.ESCALA) end
	modelo.Parent = camera          -- filho da camera: so quem carrega enxerga

	local rotAtual = camera.CFrame.Rotation
	local passo = 0
	local inclinacao = CFrame.Angles(
		math.rad(CFG.INCLINACAO.X), math.rad(CFG.INCLINACAO.Y), math.rad(CFG.INCLINACAO.Z))

	-- depois da camera e depois do Invokyr_Cliente, para a lanterna ja ter sido
	-- posicionada e acesa antes de a gente apagar
	RunService:BindToRenderStep("InvokyrTabuleiroMao", Enum.RenderPriority.Camera.Value + 5, function(dt)
		if not modelo or not modelo.Parent then return end
		camera = workspace.CurrentCamera

		local a = 1 - math.exp(-CFG.SUAVIDADE * dt)
		rotAtual = rotAtual:Lerp(camera.CFrame.Rotation, a)

		local personagem = jogador.Character
		local hum = personagem and personagem:FindFirstChildOfClass("Humanoid")
		local andando = (hum and hum.MoveDirection.Magnitude > 0.1
			and hum.FloorMaterial ~= Enum.Material.Air) and 1 or 0
		passo += dt * (andando == 1 and 9 or 1.2)
		local amp = CFG.BALANCO * (andando == 1 and 1 or 0.25)
		local balanco = Vector3.new(math.cos(passo * 0.5) * 0.035,
			math.abs(math.sin(passo * 0.5)) * -0.045, 0) * amp

		local atraso = camera.CFrame.Rotation:ToObjectSpace(rotAtual)
		local ax, ay = atraso:ToEulerAnglesYXZ()
		local base = CFrame.new(camera.CFrame.Position) * camera.CFrame.Rotation
			* CFrame.new(CFG.POSICAO_MAO + balanco + Vector3.new(ay * 0.6, -ax * 0.6, 0))
			* atraso * inclinacao
		modelo:PivotTo(base * CFrame.new(POS_MODELO))
		modelo.Parent = camera

		lanternaVisivel(false)
		alvoAtual = mirar()
	end)
	ligacao = {
		Disconnect = function()
			pcall(function() RunService:UnbindFromRenderStep("InvokyrTabuleiroMao") end)
		end,
	}
end

evMao.OnClientEvent:Connect(function(ligado, _pivo, recado)
	if recado then avisar(recado, 2.6) end
	carregando = ligado and true or false
	if carregando then
		comecarACarregar()
		avisar("V para apoiar  ·  so abre apoiado", 3.0)
	else
		pararDeCarregar()
	end
end)

UserInputService.InputBegan:Connect(function(input, processado)
	if processado or not carregando then return end
	if input.KeyCode ~= CFG.TECLA then return end
	if not alvoAtual then
		avisar("Mire numa superficie plana", 1.8)
		return
	end
	evPedido:FireServer("apoiar", alvoAtual)
end)

-- morrer carregando: o servidor nem sempre avisa, e sem isto a lanterna
-- ficaria invisivel e apagada para sempre
jogador.CharacterAdded:Connect(function()
	if carregando then
		carregando = false
		pararDeCarregar()
	end
end)

if UserInputService.TouchEnabled then
	local botao = Instance.new("TextButton")
	botao.AnchorPoint = Vector2.new(1, 1)
	botao.Position = UDim2.new(1, -24, 1, -220)
	botao.Size = UDim2.new(0, 84, 0, 40)
	botao.BackgroundColor3 = Color3.fromRGB(16, 12, 10)
	botao.BackgroundTransparency = 0.3
	botao.Font = Enum.Font.Garamond
	botao.TextSize = 17
	botao.TextColor3 = Color3.fromRGB(236, 222, 190)
	botao.Text = "Apoiar"
	botao.Visible = false
	botao.Parent = tela
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = botao
	local b = Instance.new("UIStroke")
	b.Color = Color3.fromRGB(198, 166, 94); b.Thickness = 1; b.Transparency = 0.55; b.Parent = botao
	botao.Activated:Connect(function()
		if alvoAtual then evPedido:FireServer("apoiar", alvoAtual) end
	end)
	RunService.Heartbeat:Connect(function() botao.Visible = carregando end)
end
]==]

-- ======================================================== 5. trocar os scripts

local function instalar(nome, fonte)
	local velho = scriptsCliente:FindFirstChild(nome)
	if velho then
		local copia = velho:Clone()
		copia.Name = nome .. "_ANTES_22"
		copia.Parent = backup
		velho:Destroy()
		nota(nome .. " substituido (o antigo esta no backup)")
	else
		nota(nome .. " criado")
	end
	local s = Instance.new("LocalScript")
	s.Name = nome
	s.Source = fonte
	s.Parent = scriptsCliente
end

instalar("Invokyr_PromptBonito", FONTE_PROMPT)
instalar("Invokyr_TabuleiroMaoCliente", FONTE_MAO)

-- garante que nenhum prompt ficou no estilo padrao do Roblox
do
	local n = 0
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Style ~= Enum.ProximityPromptStyle.Custom then
			d.Style = Enum.ProximityPromptStyle.Custom
			n += 1
		end
	end
	if n > 0 then nota(n .. " prompt(s) passaram para o estilo Custom") end
end

if recordo then ChangeHistoryService:FinishRecording(recordo, Enum.FinishRecordingOperation.Commit) end

print("================ Invokyr 22 ================")
for _, a in ipairs(avisos) do print("  . " .. a) end
print("  Aperte Play, chegue no tabuleiro e olhe: a dica aparece pequena,")
print("  no canto, em cima do painel dos totens. Pegue e veja a mao.")
print("===========================================")
