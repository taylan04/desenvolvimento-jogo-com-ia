-- INVOKYR - Colar os IDs dos sons da Mumia
-- 1. Troque os numeros abaixo pelos IDs que voce copiou (so o numero).
-- 2. Com o jogo PARADO, cole tudo na Command Bar e aperte Enter. Depois salve o place.
local ID_VOZ = "COLE_AQUI_O_ID_DA_VOZ"      -- Mumia_Voz.ogg
local ID_CORPO = "COLE_AQUI_O_ID_DO_CORPO"  -- Mumia_Corpo.ogg

if game:GetService("RunService"):IsRunning() then error("Pare o jogo (Stop) antes de rodar este script.") end
local function limpar(id, nome)
	local n = string.match(tostring(id), "(%d+)")
	if not n then error("O ID de " .. nome .. " esta vazio ou errado: " .. tostring(id)) end
	return n
end
local voz, corpo = limpar(ID_VOZ, "SomVoz"), limpar(ID_CORPO, "SomCorpo")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local visual = sps:FindFirstChild("MumiaVisual")
if not visual then error("Nao achei StarterPlayerScripts > MumiaVisual. Abra o Jogo-V2-Mumia.rbxl.") end
visual:SetAttribute("SomVoz", voz)
visual:SetAttribute("SomCorpo", corpo)
pcall(function() game:GetService("ChangeHistoryService"):SetWaypoint("Sons da Mumia") end)
print("[Mumia] Sons colocados. SomVoz = " .. voz .. " | SomCorpo = " .. corpo .. ". Agora salve o place (Ctrl+S).")
