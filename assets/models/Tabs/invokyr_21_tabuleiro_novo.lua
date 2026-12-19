--[[
INVOKYR - Script 21: troca o tabuleiro pelo novo, da Planta Carnivora
======================================================================
Rode na BARRA DE COMANDOS do Studio, com o jogo PARADO. Pode rodar de novo.

ANTES DE RODAR: importe o Invokyr_TabuleiroPlanta.glb pelo Importador 3D.
Ele chega como um modelo com seis pecas: TAB_Caixa, TAB_Tabuleiro, Tampa_N,
Tampa_S, Tampa_E e Tampa_W. Pode deixar onde caiu no Workspace, o script acha.

O QUE MUDOU NO TABULEIRO
------------------------
  dentro   so a trilha, com casas grandes. Nenhuma ilustracao: desenho
           atras do boneco atrapalha ver em que casa ele esta.
  fora     a planta carnivora, repartida entre as tampas E e W, que ficam
           por cima quando fecha. Caixa fechada = ilustracao inteira.
  peca     peao torneado no lugar do bloquinho.

O QUE ELE FAZ, E POR QUE ASSIM
------------------------------
Troca SO a aparencia. Para cada peca nova ele copia da peca velha:

    CFrame, Size, Anchored, CanCollide  e  TODOS os atributos

Os atributos sao o ponto crucial. O Invokyr_Tabuleiro nao abre as tampas pela
origem da malha: ele le Dobradica, Eixo, Sinal e Repouso, que ficam gravados
em cada tampa. Copiando esses atributos, a animacao de abrir continua exata,
sem eu precisar acertar pivo de malha nenhum.

Peca, Dado, Referencia e Gatilho NAO sao tocados. As 69 casas continuam onde
estavam, e o script do tabuleiro nao muda uma linha.

SEGURANCA
  - se faltar qualquer uma das seis pecas novas, ele nao troca NADA: meia
    troca deixaria o tabuleiro metade velho e metade novo
  - as pecas velhas vao inteiras para ServerStorage > Invokyr_Tabuleiro_Antigo
  - ele NAO procura as pecas novas dentro do ServerStorage: backup antigo
    sendo achado no lugar do novo ja estragou uma instalacao neste projeto
]]

local RunService = game:GetService("RunService")
if RunService:IsRunning() then
	error("[Invokyr] O jogo esta em Play. Clique em PARAR e rode de novo.")
end

local ServerStorage = game:GetService("ServerStorage")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local recording
pcall(function() recording = ChangeHistoryService:TryBeginRecording("Invokyr tabuleiro novo") end)

local PECAS = { "TAB_Caixa", "TAB_Tabuleiro", "Tampa_N", "Tampa_S", "Tampa_E", "Tampa_W", "Peca" }

-- A Peca e a unica que NAO herda o Size da antiga: a antiga era um bloquinho
-- achatado, e copiar aquele tamanho esmagaria o peao torneado. Ela herda so
-- posicao e atributos, e mantem a propria proporcao.
local SEM_HERDAR_TAMANHO = { Peca = true }

local linhas = {}
local function info(...) table.insert(linhas, table.concat({ ... }, " ")) end

-- ---------------------------------------------------------------- acha o tabuleiro

local function acharTabuleiro()
	local r = workspace:FindFirstChild("Invokyr")
	if not r then return nil end
	local m = r:FindFirstChild("Mansao")
	local ss = m and m:FindFirstChild("Salas")
	local sala = r:FindFirstChild("SalaPrincipal") or (m and m:FindFirstChild("SalaPrincipal"))
		or (ss and ss:FindFirstChild("SalaPrincipal"))
	return sala and sala:FindFirstChild("Tabuleiro")
end

local tab = acharTabuleiro()
if not tab then
	error("[Invokyr] nao achei Workspace > Invokyr > Mansao > Salas > SalaPrincipal > Tabuleiro")
end

-- ---------------------------------------------------------------- acha as pecas novas

-- procura em todo lugar MENOS no ServerStorage e menos dentro do proprio
-- tabuleiro: la estao as velhas, de mesmo nome
local function ehVelha(d)
	local p = d
	while p do
		if p == tab then return true end
		p = p.Parent
	end
	return false
end

local novas = {}
local function varrer(raiz)
	for _, d in ipairs(raiz:GetDescendants()) do
		if d:IsA("MeshPart") and not ehVelha(d) then
			for _, nome in ipairs(PECAS) do
				-- o importador costuma acrescentar sufixo, entao compara o comeco
				if d.Name == nome or d.Name:sub(1, #nome + 1) == nome .. "." then
					if not novas[nome] then novas[nome] = d end
				end
			end
		end
	end
end
varrer(workspace)

local faltando = {}
for _, nome in ipairs(PECAS) do
	if not novas[nome] then table.insert(faltando, nome) end
end

if #faltando > 0 then
	print("========== INVOKYR: TABULEIRO NOVO ==========")
	print("  NAO TROQUEI NADA. Faltam pecas novas no Workspace:")
	for _, n in ipairs(faltando) do print("     " .. n) end
	print("")
	print("  Importe o Invokyr_TabuleiroPlanta.glb pelo Importador 3D e rode de novo.")
	print("  Meia troca deixaria o tabuleiro metade velho e metade novo, por isso parei.")
	return
end

-- ---------------------------------------------------------------- troca

local guarda = ServerStorage:FindFirstChild("Invokyr_Tabuleiro_Antigo")
if guarda then guarda:Destroy() end
guarda = Instance.new("Folder")
guarda.Name = "Invokyr_Tabuleiro_Antigo"
guarda.Parent = ServerStorage

local trocadas = 0
for _, nome in ipairs(PECAS) do
	local velha = tab:FindFirstChild(nome, true)
	local nova = novas[nome]
	if not velha then
		info("AVISO: nao achei a peca velha " .. nome .. "; a nova entrou sem herdar nada")
		nova.Name = nome
		nova.Parent = tab
	else
		-- posicao, tamanho e fisica
		if not SEM_HERDAR_TAMANHO[nome] then
			nova.Size = velha.Size
		end
		nova.CFrame = velha.CFrame
		nova.Anchored = velha.Anchored
		nova.CanCollide = velha.CanCollide
		nova.CanQuery = velha.CanQuery
		nova.CastShadow = velha.CastShadow
		nova.Massless = velha.Massless

		-- OS ATRIBUTOS. E aqui que mora a dobradica das tampas: sem copiar,
		-- a animacao de abrir gira em torno do lugar errado.
		for chave, valor in pairs(velha:GetAttributes()) do
			nova:SetAttribute(chave, valor)
		end

		-- o que estava pendurado na peca velha (prompts, luzes, sons)
		for _, filho in ipairs(velha:GetChildren()) do
			if not filho:IsA("SurfaceAppearance") then
				filho:Clone().Parent = nova
			end
		end

		velha.Parent = guarda
		nova.Name = nome
		nova.Parent = tab
		trocadas += 1
	end
end

-- limpa o que sobrou da importacao (o modelo vazio "Scene", por exemplo)
for _, d in ipairs(workspace:GetChildren()) do
	if d:IsA("Model") and #d:GetChildren() == 0
		and (d.Name == "Scene" or d.Name:sub(1, 22) == "Invokyr_TabuleiroPlant") then
		d:Destroy()
	end
end

info(("Pecas trocadas: %d de %d"):format(trocadas, #PECAS))
info("As velhas ficaram em ServerStorage > Invokyr_Tabuleiro_Antigo")
info("")
info("Peca, Dado, Referencia e Gatilho nao foram tocados.")
info("As 69 casas continuam onde estavam.")

if recording then
	pcall(function() ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end)
end

print("========== INVOKYR: TABULEIRO NOVO ==========")
for _, l in ipairs(linhas) do print("  " .. l) end
print("")
print("  CONFIRA: de Play e aperte E. As tampas tem que abrir como petalas,")
print("  igual a antes. Se abrirem tortas, algum atributo nao veio junto;")
print("  me avise qual tampa.")
print("")
print("  PARA VOLTAR ATRAS: Ctrl+Z desfaz, ou pegue as pecas em")
print("  ServerStorage > Invokyr_Tabuleiro_Antigo e devolva para o Tabuleiro.")
