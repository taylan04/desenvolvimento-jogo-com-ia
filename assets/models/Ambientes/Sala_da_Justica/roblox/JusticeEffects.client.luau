local Players=game:GetService('Players')
local TweenService=game:GetService('TweenService')
local UIS=game:GetService('UserInputService')
local RunService=game:GetService('RunService')
local player=Players.LocalPlayer
local room=workspace:WaitForChild('TribunalJustica')
local net=game:GetService('ReplicatedStorage'):WaitForChild('TribunalNetwork')
local function label(part,name,size)
 local gui=Instance.new('BillboardGui');gui.Name=name;gui.Adornee=part;gui.Size=size;gui.AlwaysOnTop=false;gui.MaxDistance=120;gui.ResetOnSpawn=false;gui.Parent=player:WaitForChild('PlayerGui')
 local t=Instance.new('TextButton');t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.TextColor3=Color3.fromRGB(224,210,168);t.TextStrokeColor3=Color3.fromRGB(18,27,30);t.TextStrokeTransparency=.6;t.Font=Enum.Font.Garamond;t.TextScaled=true;t.TextWrapped=true;t.AutoButtonColor=false;t.Parent=gui;return gui,t
end
local gui,text=label(room.Palavras,'VozDaJustica',UDim2.fromScale(25,5));text.Text='';text.TextTransparency=1
local generation=0
local function sound(name)
 local s=room:FindFirstChild(name,true);if s and s:IsA('Sound') and s.SoundId~='' then s:Play() end
end
local function show()
 generation+=1;local token=generation
 local line=room:GetAttribute('Line') or ''
 task.spawn(function()
  TweenService:Create(text,TweenInfo.new(.45),{TextTransparency=1}):Play();task.wait(.46);if token~=generation then return end;text.Text=''
  if line=='' then return end
  room.Palavras.Neblina:Emit(18);sound('CorrentesAudio')
  local boundaries={};for pos in utf8.codes(line) do table.insert(boundaries,pos) end;table.insert(boundaries,#line+1)
  TweenService:Create(text,TweenInfo.new(.8),{TextTransparency=0}):Play()
  for i=1,#boundaries-1 do if token~=generation then return end;text.Text=line:sub(1,boundaries[i+1]-1);task.wait(.028) end
 end)
end
room:GetAttributeChangedSignal('Revision'):Connect(show);show()
local actions={}
for _,name in ipairs({'Receber','Oferecer','Compartilhar'}) do
 local g,t=label(room[name],'Escolha_'..name,UDim2.fromScale(7,2.8));actions[name]={gui=g,text=t}
 t.Activated:Connect(function() net.Choice:FireServer(name) end)
end
local function titles()
 local phase=room:GetAttribute('Phase');local case=room:GetAttribute('Case');local subject=room:GetAttribute('Subject')==player.UserId
 local labels=case==2 and {Receber='ACEITAR O FARDO\n10 de vida • nunca fatal',Oferecer='DIVIDIR O FARDO\n5 de vida por pessoa',Compartilhar='RECUSAR\nSem penalidade'} or {Receber='RECEBER MISERICÓRDIA\nRecuperar sua vida',Oferecer='OFERECER MISERICÓRDIA\nCurar os companheiros',Compartilhar='RECUSAR A DÁDIVA\nSem penalidade'}
 for name,v in pairs(actions) do
  v.gui.Enabled=(phase=='Choice' and subject and (case~=2 or name~='Oferecer')) or (phase=='Volunteer' and not subject and name=='Oferecer' and player:GetAttribute('InJusticeTrial')==true)
  v.text.Text=labels[name]..'\n[E / X / tocar]'
 end
end
for _,a in ipairs({'Phase','Case','Subject'}) do room:GetAttributeChangedSignal(a):Connect(titles) end;titles()
UIS.InputBegan:Connect(function(input,processed)
 if processed or (input.KeyCode~=Enum.KeyCode.E and input.KeyCode~=Enum.KeyCode.ButtonX) then return end
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart');if not root then return end
 local selected,dist=nil,13
 for name,v in pairs(actions) do local d=(root.Position-room[name].Position).Magnitude;if v.gui.Enabled and d<dist then selected=name;dist=d end end
 if selected then net.Choice:FireServer(selected) end
end)
local original={};for _,o in ipairs(room:GetDescendants()) do if o:IsA('BasePart') and (o.Name:find('Estatua_Cabeca',1,true) or o.Name:find('Estatua_Cabelo',1,true) or o.Name:find('Estatua_Venda',1,true)) then original[o]=o.CFrame end end
local angle=Instance.new('NumberValue');local pivot=room.Pescoco.CFrame
angle.Changed:Connect(function(value) for part,cf in pairs(original) do if part.Parent then part.CFrame=pivot*CFrame.Angles(math.rad(value),0,0)*pivot:ToObjectSpace(cf) end end end)
room:GetAttributeChangedSignal('HeadTilt'):Connect(function() TweenService:Create(angle,TweenInfo.new(2.5,Enum.EasingStyle.Sine),{Value=(room:GetAttribute('HeadTilt') or 0)*7}):Play() end)
local balance={};for _,o in ipairs(room:GetDescendants()) do if o:IsA('BasePart') and (o.Name:find('Estatua_Balanca',1,true) or o.Name:find('Estatua_Pratos',1,true) or o.Name:find('Estatua_Correntes',1,true)) then balance[o]=o.CFrame end end
local tilt=Instance.new('NumberValue');local bp=room.BalancaPivo.CFrame
tilt.Changed:Connect(function(v) for o,cf in pairs(balance) do if o.Parent then o.CFrame=bp*CFrame.Angles(0,0,math.rad(v))*bp:ToObjectSpace(cf) end end end)
room:GetAttributeChangedSignal('Balance'):Connect(function() TweenService:Create(tilt,TweenInfo.new(2,Enum.EasingStyle.Sine),{Value=(room:GetAttribute('Balance') or 0)*3}):Play() end)
local lights={};for _,o in ipairs(room:GetDescendants()) do if o:IsA('PointLight') then lights[o]=o.Brightness end end
room:GetAttributeChangedSignal('Phase'):Connect(function()
 local phase=room:GetAttribute('Phase')
 for o,b in pairs(lights) do TweenService:Create(o,TweenInfo.new(1.5),{Brightness=b*(phase=='Arrival' and .25 or 1)}):Play() end
end)
room:GetAttributeChangedSignal('Pulse'):Connect(function()
 room.Palavras.Neblina:Emit(30)
 sound('SentencaAudio')
 for _,o in ipairs(room:GetDescendants()) do if o:IsA('PointLight') then local b=o.Brightness;o.Brightness=b*2;TweenService:Create(o,TweenInfo.new(1.2),{Brightness=b}):Play() end end
end)
local tick=0
RunService.Heartbeat:Connect(function(dt)
 tick+=dt;if tick<.2 then return end;tick=0
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart');local near=root and (root.Position-room.Julgado.Position).Magnitude<100
 gui.Enabled=near and room:GetAttribute('Phase')~='Idle'
 local ambient=room:FindFirstChild('AmbienteAudio',true)
 if ambient and ambient.SoundId~='' then
  if near and not ambient.IsPlaying then ambient:Play() elseif not near and ambient.IsPlaying then ambient:Stop() end
 end
end)
