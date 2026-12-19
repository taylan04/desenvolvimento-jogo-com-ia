local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local Service=require(script.Parent.JusticeService)
local room=workspace:WaitForChild('TribunalJustica')
-- Production calls Service.StartMatch / RecordAction / Begin from server services.
-- No synthetic history is ever inserted into a production match.
if RunService:IsStudio() and room:GetAttribute('DemoEnabled') then
 local count,last=0,-math.huge
 task.spawn(function()
  while room.Parent do
   task.wait(.5)
   if room:GetAttribute('Phase')=='Idle' and os.clock()-last>45 then
    local group,subject={},nil
    for _,p in ipairs(Players:GetPlayers()) do
     local root=p.Character and p.Character:FindFirstChild('HumanoidRootPart')
     if root and (root.Position-room.Entrada.Position).Magnitude<22 then subject=subject or p;table.insert(group,p) end
    end
    if subject then
     count+=1;last=os.clock();local id='demo:'..count;Service.StartMatch(id,group)
     local ok,done=Service.Begin(id,group,subject,(count-1)%3+1,true)
     if ok then done:Once(function() Service.EndMatch(id) end) else Service.EndMatch(id) end
    end
   end
  end
 end)
end
