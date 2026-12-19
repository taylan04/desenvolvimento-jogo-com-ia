-- Run in Studio's SERVER Command Bar while Play is running, after installation.
assert(game:GetService('RunService'):IsStudio() and game:GetService('RunService'):IsRunning(),'Inicie Play no Studio.')
local room=workspace:FindFirstChild('TribunalJustica');assert(room,'Instale o tribunal primeiro.')
for _,player in ipairs(game:GetService('Players'):GetPlayers()) do
 if player.Character then player.Character:PivotTo(room.Entrada.CFrame+Vector3.new(0,3,0)) end
end
