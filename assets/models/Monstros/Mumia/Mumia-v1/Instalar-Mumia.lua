--[[
INVOKYR - Script 28: INSTALAR MUMIA (so se voce NAO for usar o place pronto Jogo-V2-Mumia.rbxl)

ANTES: arraste o arquivo Mumia.rbxmx para dentro do Studio (ele aparece no Workspace como a pasta
Invokyr_Mumia). Depois, com o jogo PARADO, cole este script inteiro na Command Bar e aperte Enter.

O que ele faz:
  1. Guarda Mumia/MumiaVisual antigos (se existirem) em ServerStorage > Invokyr_Backup.
  2. Move o script Mumia para ServerScriptService e o MumiaVisual para StarterPlayerScripts.
  3. Troca no Invokyr_Tabuleiro a ordem dos monstros: rodada 1 Husband, rodada 2 em diante Mumia.
Para a cena da Mumia no MODO VIDEO, rode tambem o Instalar-Husband-v2.4.lua (pasta do Husband).
]]
local RunService = game:GetService("RunService")
if RunService:IsRunning() then error("Pare o jogo (Stop) antes de rodar este script.") end
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local pasta = nil
for _, lugar in ipairs({workspace, SS, game:GetService("ReplicatedStorage"), SSS}) do
	pasta = lugar:FindFirstChild("Invokyr_Mumia")
	if pasta then break end
end
if not pasta then error("Nao achei a pasta Invokyr_Mumia. Arraste o Mumia.rbxmx para o Studio primeiro.") end
local servidor = pasta:FindFirstChild("Mumia")
local visual = pasta:FindFirstChild("MumiaVisual")
if not (servidor and visual) then error("A pasta Invokyr_Mumia esta incompleta.") end

-- 1. backup do que ja existia
local backup = SS:FindFirstChild("Invokyr_Backup") or Instance.new("Folder")
backup.Name = "Invokyr_Backup"
backup.Parent = SS
local guardados = 0
for _, antigo in ipairs({SSS:FindFirstChild("Mumia"), SPS:FindFirstChild("MumiaVisual")}) do
	if antigo then
		local caixa = backup:FindFirstChild("Mumia_antes_" .. os.date("%Y%m%d_%H%M%S")) or Instance.new("Folder")
		caixa.Name = "Mumia_antes_" .. os.date("%Y%m%d_%H%M%S")
		caixa.Parent = backup
		if antigo:IsA("Script") or antigo:IsA("LocalScript") then antigo.Disabled = true end
		antigo.Parent = caixa
		guardados = guardados + 1
	end
end

-- 2. coloca no lugar
servidor.Parent = SSS
visual.Parent = SPS
pasta:Destroy()

-- 3. ordem dos monstros no tabuleiro
local tab = SSS:FindFirstChild("Invokyr_Tabuleiro")
if tab then
	local fonte = tab.Source
	local novo, n = string.gsub(fonte, 'local ORDEM_MONSTROS = {"Husband"}',
		'local ORDEM_MONSTROS = {"Husband", "Mumia"}  -- rodada 1: Husband; 2 em diante: Mumia', 1)
	if n == 1 then
		local ok = pcall(function()
			game:GetService("ScriptEditorService"):UpdateSourceAsync(tab, function() return novo end)
		end)
		if not ok then tab.Source = novo end
		print("[Mumia] Tabuleiro: rodada 1 Husband, rodada 2 em diante Mumia.")
	elseif string.find(fonte, '"Mumia"', 1, true) then
		print("[Mumia] Tabuleiro ja tinha a Mumia na ordem.")
	else
		warn("[Mumia] Nao achei ORDEM_MONSTROS no Invokyr_Tabuleiro. Coloque \"Mumia\" na lista na mao.")
	end
end
pcall(function() game:GetService("ChangeHistoryService"):SetWaypoint("Mumia v1") end)
print("[Mumia] Instalada." .. (guardados > 0 and (" Versao antiga guardada em ServerStorage > Invokyr_Backup.") or ""))
print("[Mumia] Teste: Play, va para um corredor e aperte M. Ela aparece de costas.")
