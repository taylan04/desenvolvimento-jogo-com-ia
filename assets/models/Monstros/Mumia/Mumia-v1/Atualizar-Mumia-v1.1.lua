--[[
INVOKYR - Script 29: MUMIA v1.1 (passos de piso de verdade, arrasto e corte novos, olhos brilhando)

ANTES: envie Mumia_Corpo_v2.ogg ao Roblox (Asset Manager) e copie o ID.
1. Troque COLE_AQUI_O_ID_DO_CORPO_V2 logo abaixo pelo ID novo.
2. Com o jogo PARADO, cole tudo na Command Bar e aperte Enter. Depois salve (Ctrl+S).
O script antigo fica guardado em ServerStorage > Invokyr_Backup. O som de voz (SomVoz) nao muda.
]]
local ID_CORPO_V2 = "COLE_AQUI_O_ID_DO_CORPO_V2"  -- Mumia_Corpo_v2.ogg

if game:GetService("RunService"):IsRunning() then error("Pare o jogo (Stop) antes de rodar este script.") end
local corpo = string.match(tostring(ID_CORPO_V2), "(%d+)")
if not corpo then error("Cole o ID do Mumia_Corpo_v2.ogg em ID_CORPO_V2 (o som antigo nao combina com esta versao).") end
local SS = game:GetService("ServerStorage")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local visual = sps:FindFirstChild("MumiaVisual")
if not visual then error("Nao achei StarterPlayerScripts > MumiaVisual. Abra o Jogo-V2-Mumia.rbxl.") end

local NOVO = [==[
-- Mumia - visual local (v1). O movimento e decidido pelo servidor (script Mumia).
-- Monta a malha (exportada do mumia.blend, com cor e sombra assadas), anima o andar arrastado,
-- o golpe do facao, o grito, os olhos que acendem e toca os sons.
-- SONS: envie Mumia_Voz.ogg e Mumia_Corpo.ogg ao Roblox e cole os IDs nos atributos SomVoz e SomCorpo.
local P=game:GetService("Players")
local Run=game:GetService("RunService")
local AS=game:GetService("AssetService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local RS=game:GetService("ReplicatedStorage"):WaitForChild("Invokyr")
local net=RS:WaitForChild("MumiaEvento")
local function postura()
 net:FireServer("postura",P.LocalPlayer:GetAttribute("Agachado")==true)
end
P.LocalPlayer:GetAttributeChangedSignal("Agachado"):Connect(postura)
postura()
local mansion=workspace:WaitForChild("Invokyr"):WaitForChild("Mansao")
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local function flat(x) return V(x.X,0,x.Z) end

-- juntas no espaco do modelo (studs; pes em y=0, frente para -Z)
local J={
 ombroD=V(.798,5.548,0),cotoveloD=V(1.14,4.484,.076),
 ombroE=V(-.798,5.548,-.076),cotoveloE=V(-1.216,5.054,-.912),
 pescoco=V(0,5.776,-.114),cintura=V(0,3.8,0),olhos=V(.069,6.473,-.714),
 lamina=V(3.6,.3,-2),pes=V(0,.3,0),
}
local PARTES={"Saia","Tronco","Cabeca","BracoD","AntebracoD","BracoE","AntebracoE"}
-- material de cada tipo (troque o nome para testar outro)
local MATERIAIS={
 Pano={"Fabric",.9},Pele={"Plaster",.5},Unha={"SmoothPlastic",1},Bronze={"CorrodedMetal",.6},
 Ouro={"Metal",.8},Esmalte={"SmoothPlastic",1},Lamina={"Metal",.7},Couro={"Leather",.8},Olho={"Neon",1},
}
local OLHO_APAGADO=Color3.fromRGB(120,46,12)
local OLHO_ACESO=Color3.fromRGB(255,130,35)
local OLHO_FLASH=Color3.fromRGB(255,214,150)

-- ------------------------------------------------------------ malha
local function readData()
 local parts={}
 for i=1,12 do
  local v=script:FindFirstChild("Dados"..i)
  if not v then break end
  table.insert(parts,v.Value)
 end
 local text=table.concat(parts)
 local out={}
 for _,entry in ipairs(string.split(text,";")) do
  local pass,part,kind,b64=string.match(entry,"^(%d)/([%a]+)/([%a]+)/(.+)$")
  if pass then table.insert(out,{pass=tonumber(pass),part=part,kind=kind,b64=b64}) end
 end
 return out
end
local entries=readData()
local Enc=game:GetService("EncodingService")
local function make()
 local model=Instance.new("Model")
 model.Name="Mumia_Visual"
 local d={model=model,pieces={},extra={},eyes={}}
 for _,n in ipairs(PARTES) do d[n]={} end
 return d
end
local function buildGroup(d,e)
 local buf=Enc:Base64Decode(buffer.fromstring(e.b64))
 local nv=buffer.readu16(buf,0)
 local nf=buffer.readu16(buf,2)
 local editable=assert(AS:CreateEditableMesh(),"Memoria de malha insuficiente")
 table.insert(d.extra,editable)
 d.pending=editable
 local pos,ids,cols={}, {}, {}
 local min,max=V(1e3,1e3,1e3),V(-1e3,-1e3,-1e3)
 local offset=4
 for i=1,nv do
  local v=V(buffer.readi16(buf,offset),buffer.readi16(buf,offset+2),buffer.readi16(buf,offset+4))/2000
  pos[i]=v
  min=min:Min(v)
  max=max:Max(v)
  cols[i]=e.kind=="Olho" and Color3.new(1,1,1) or Color3.fromRGB(buffer.readu8(buf,offset+6),buffer.readu8(buf,offset+7),buffer.readu8(buf,offset+8))
  offset=offset+9
 end
 local center=(min+max)*.5
 local cache={}
 local colorIds={}
 for i=1,nv do
  ids[i]=editable:AddVertex(pos[i]-center)
  local c=cols[i]
  local key=math.floor(c.R*63)*4096+math.floor(c.G*63)*64+math.floor(c.B*63)
  cache[key]=cache[key] or editable:AddColor(c,1)
  colorIds[i]=cache[key]
 end
 local uvs={}
 local function uv(i,axis)
  local key=i*3+axis
  if uvs[key] then return uvs[key] end
  local p=pos[i]*.6
  local u=axis==0 and Vector2.new(p.Z,p.Y) or (axis==1 and Vector2.new(p.X,p.Z) or Vector2.new(p.X,p.Y))
  uvs[key]=editable:AddUV(u)
  return uvs[key]
 end
 for f=1,nf do
  local a,b,c=buffer.readu16(buf,offset)+1,buffer.readu16(buf,offset+2)+1,buffer.readu16(buf,offset+4)+1
  offset=offset+6
  local face=editable:AddTriangle(ids[a],ids[b],ids[c])
  editable:SetFaceColors(face,{colorIds[a],colorIds[b],colorIds[c]})
  local n=(pos[b]-pos[a]):Cross(pos[c]-pos[a])
  local ax,ay,az=math.abs(n.X),math.abs(n.Y),math.abs(n.Z)
  local axis=(ax>=ay and ax>=az) and 0 or (ay>=az and 1 or 2)
  pcall(function() editable:SetFaceUVs(face,{uv(a,axis),uv(b,axis),uv(c,axis)}) end)
  if f%1500==0 then task.wait() end
 end
 local ok,clone=pcall(function() return AS:CreateEditableMeshAsync(Content.fromObject(editable),{FixedSize=true}) end)
 if ok and clone then
  editable:Destroy()
  for i,x in ipairs(d.extra) do if x==editable then d.extra[i]=clone end end
  editable=clone
 end
 local p=AS:CreateMeshPartAsync(Content.fromObject(editable),{CollisionFidelity=Enum.CollisionFidelity.Box})
 p.Anchored=true
 p.CanTouch=false
 p.CanQuery=false
 p.CanCollide=false
 p.Color=Color3.new(1,1,1)
 local m=MATERIAIS[e.kind]
 local okm=m and pcall(function() p.Material=Enum.Material[m[1]] end)
 if not okm then p.Material=Enum.Material.SmoothPlastic end
 if e.kind=="Olho" then
  p.Color=OLHO_APAGADO
  p.CastShadow=false
  table.insert(d.eyes,p)
 end
 p.Name=e.part.."_"..e.kind
 p.Parent=d.model
 table.insert(d[e.part],{p,C(center)})
 table.insert(d.pieces,p)
 d.pending=nil
end
local function release(d)
 d.model:Destroy()
 for _,e in ipairs(d.extra) do pcall(function() e:Destroy() end) end
 if d.pending then pcall(function() d.pending:Destroy() end) end
end
local visual=make()
local ready=false
local root,prev,cf=nil,nil,nil
local eyeLight=Instance.new("PointLight")
eyeLight.Color=OLHO_ACESO
eyeLight.Brightness=.2
eyeLight.Range=2
eyeLight.Shadows=false
-- brilho dos olhos: duas bolas de luz (camadas redondas) na frente de cada olho
local OLHOS_POS={V(-.076,6.5,-.64),V(.156,6.5,-.61)}
local glows={}
local function glowPart(i)
 local p=Instance.new("Part")
 p.Name="Mumia_Olho"..i
 p.Anchored=true
 p.CanCollide=false
 p.CanQuery=false
 p.CanTouch=false
 p.CastShadow=false
 p.Transparency=1
 p.Size=V(.05,.05,.05)
 local gui=Instance.new("BillboardGui")
 gui.Size=UDim2.fromScale(.6,.6)
 gui.LightInfluence=0
 gui.Brightness=3
 gui.MaxDistance=150
 gui.AlwaysOnTop=false
 gui.Enabled=false
 gui.Parent=p
 local layers={}
 for k,spec in ipairs({{1,.86},{.55,.55},{.22,0}}) do
  local f=Instance.new("Frame")
  f.AnchorPoint=Vector2.new(.5,.5)
  f.Position=UDim2.fromScale(.5,.5)
  f.Size=UDim2.fromScale(spec[1],spec[1])
  f.BorderSizePixel=0
  f.BackgroundTransparency=spec[2]
  f.ZIndex=k
  local c=Instance.new("UICorner")
  c.CornerRadius=UDim.new(.5,0)
  c.Parent=f
  f.Parent=gui
  layers[k]={f,spec[2]}
 end
 glows[i]={part=p,gui=gui,layers=layers}
 return p
end

-- ------------------------------------------------------------ sons
-- Cada arquivo guarda varios sons em sequencia: {inicio, duracao} em segundos.
local VOZ={Grito={0,3.286},Grito2={3.886,2.731},Gemido1={7.216,3.53},Gemido2={11.346,3.994},Rosnado={15.94,1.65}}
-- Mumia_Corpo_v2.ogg (passos no piso de madeira, arrasto macio, corte novo)
local CORPO={Passo1={0,0.563},Passo2={0.913,0.573},Passo3={1.836,0.553},Arrasto1={2.738,1.098},Arrasto2={4.187,1.155},Arrasto3={5.691,0.995},Vento1={7.036,0.688},Vento2={8.074,0.676},Vento3={9.1,0.732},Corte1={10.182,0.537},Corte2={11.07,0.57},Raspar={11.989,2.083}}
local function idOf(attr)
 local v=script:GetAttribute(attr)
 if typeof(v)=="number" then v=tostring(math.floor(v)) end
 if typeof(v)~="string" or v=="" then return nil end
 if string.match(v,"^%d+$") then v="rbxassetid://"..v end
 return v
end
local VOZ_ID,CORPO_ID=idOf("SomVoz"),idOf("SomCorpo")
local holder=Instance.new("Part")
holder.Name="Mumia_Audio"
holder.Anchored=true
holder.CanCollide=false
holder.CanQuery=false
holder.CanTouch=false
holder.Size=V(.1,.1,.1)
holder.Transparency=1
local preload={}
local function emitter(name,id,minD,maxD,volume,copies)
 local a=Instance.new("Attachment")
 a.Name=name
 a.Parent=holder
 local list={}
 for i=1,copies or 1 do
  local snd=Instance.new("Sound")
  snd.SoundId=id
  snd.RollOffMode=Enum.RollOffMode.InverseTapered
  snd.RollOffMinDistance=minD
  snd.RollOffMaxDistance=maxD
  snd.Volume=volume
  snd.Parent=a
  table.insert(preload,snd)
  list[i]=snd
 end
 return a,list
end
local mouth,voices=emitter("Voz",VOZ_ID or "rbxasset://sounds/uuhhh.mp3",7,85,1,2)
for _,v in ipairs(voices) do
 local reverb=Instance.new("ReverbSoundEffect")
 reverb.DecayTime=1.8
 reverb.Density=.9
 reverb.WetLevel=-9
 reverb.Parent=v
end
local feet,stepSounds=emitter("Pes",CORPO_ID or "rbxasset://sounds/action_footsteps_plastic.mp3",2.5,45,.4,3)
local blade,bladeSounds=emitter("Facao",CORPO_ID or "rbxasset://sounds/swordslash.wav",4,55,.9,2)
local hitPoint,hitSounds=emitter("Corte",CORPO_ID or "rbxasset://sounds/swordlunge.wav",4,45,1,2)
hitPoint.Parent=nil
local hitAnchor=Instance.new("Part")
hitAnchor.Name="Mumia_Corte"
hitAnchor.Anchored=true
hitAnchor.CanCollide=false
hitAnchor.CanQuery=false
hitAnchor.CanTouch=false
hitAnchor.Transparency=1
hitAnchor.Size=V(.1,.1,.1)
hitPoint.Parent=hitAnchor
local token,fades={}, {}
local function playSeg(snd,seg,volume,speed,fade)
 if not snd.IsLoaded then return end
 if fades[snd] then fades[snd]:Cancel() fades[snd]=nil end
 snd:Stop()
 snd.PlaybackSpeed=speed or 1
 snd.Volume=volume
 snd.TimePosition=seg and seg[1] or 0
 snd:Play()
 local id={}
 token[snd]=id
 if seg then
  local length=seg[2]/(speed or 1)
  fade=math.min(fade or .06,length*.4)
  task.delay(length-fade,function()
   if token[snd]~=id or not snd.IsPlaying then return end
   if fade>.08 then
    fades[snd]=Tween:Create(snd,TweenInfo.new(fade,Enum.EasingStyle.Sine,Enum.EasingDirection.In),{Volume=0})
    fades[snd]:Play()
   end
   task.wait(fade+.05)
   if token[snd]==id and snd.IsPlaying then snd:Stop() end
  end)
 end
end
local function free(list)
 for _,s in ipairs(list) do if not s.IsPlaying then return s end end
 return list[1]
end
local voiceBusy=0
local function voz(kind,volume,force)
 local now=os.clock()
 if not force and now<voiceBusy then return end
 local snd=free(voices)
 if VOZ_ID then
  local seg=VOZ[kind]
  if not seg then return end
  voiceBusy=now+seg[2]*.8
  playSeg(snd,seg,volume or 1,.97+math.random()*.06,.5)
 else
  -- reserva: um gemido grave do Roblox, bem mais lento
  voiceBusy=now+2.5
  playSeg(snd,{0,1.1},(volume or 1)*.6,kind=="Rosnado" and .55 or .38,.6)
 end
end
local function corpo(list,kind,volume,speed)
 local snd=free(list)
 if CORPO_ID then
  playSeg(snd,CORPO[kind],volume,speed or (.95+math.random()*.1),.12)
 else
  if kind=="Raspar" or string.sub(kind,1,7)=="Arrasto" then return end
  playSeg(snd,nil,volume*.7,speed or 1)
 end
end

-- ------------------------------------------------------------ eventos
local strikeAt,strikeHit,prepAt,prepTime,screamAt,sniffAt=-9,false,-9,.6,-9,-9
net.OnClientEvent:Connect(function(event,a,b,c)
 if event=="teste" then
  if typeof(b)=="Vector3" then print("[Mumia]",a,b) else print("[Mumia]",a) end
  return
 end
 if a~=root then return end
 local now=os.clock()
 if event=="grito" then
  screamAt=now
  voz(typeof(b)=="string" and b or "Grito",1,true)
 elseif event=="preparar" then
  prepAt=now
  prepTime=typeof(b)=="number" and b or .6
  voz("Rosnado",.7,true)
 elseif event=="golpe" then
  strikeAt=now
  strikeHit=b==true
  corpo(bladeSounds,"Vento"..math.random(1,3),1)
  if strikeHit then
   if typeof(c)=="Vector3" then hitAnchor.Position=c+V(0,1,0) end
   task.delay(.07,function() corpo(hitSounds,"Corte"..math.random(1,2),1) end)
  end
 elseif event=="gemido" then
  voz(math.random()<.5 and "Gemido1" or "Gemido2",.85)
 elseif event=="farejar" then
  sniffAt=now
  voz("Gemido2",.45)
 end
end)
local function show()
 local obj=mansion:FindFirstChild("Mumia")
 if root~=obj then
  root=obj
  prev=nil
  cf=nil
  visual.model.Parent=nil
  for _,g in ipairs(glows) do g.gui.Enabled=false end
 end
end
mansion.ChildAdded:Connect(show)
mansion.ChildRemoved:Connect(show)
show()
holder.Parent=workspace
hitAnchor.Parent=workspace
for i=1,#OLHOS_POS do glowPart(i).Parent=holder end
task.spawn(function()
 pcall(function() game:GetService("ContentProvider"):PreloadAsync(preload) end)
end)

-- carrega a malha: 1 detalhada, 2 leve
task.spawn(function()
 for pass=1,2 do
  local d=make()
  local ok,err=pcall(function()
   for _,e in ipairs(entries) do
    if e.pass==pass then
     buildGroup(d,e)
     task.wait()
    end
   end
   assert(#d.pieces>0,"sem dados da malha (Dados1..)")
  end)
  if ok then
   visual.model:Destroy()
   visual=d
   if d.eyes[1] then eyeLight.Parent=d.eyes[1] end
   ready=true
   net:FireServer("modelo",true)
   if Run:IsStudio() then print("[Mumia] Malha pronta",pass,#d.pieces,"pecas") end
   return
  end
  warn("[Mumia] Carregamento",pass,err)
  release(d)
  task.wait(.45)
 end
 warn("[Mumia] Sem memoria para a malha.")
end)

-- ------------------------------------------------------------ pose
local function smooth(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
local function approach(a,b,rate,dt) return a+(b-a)*(1-math.exp(-rate*dt)) end
local function pivot(p,rot) return C(p)*rot*C(-p) end
local PASSADA=3.2
local cycle,speed,walkAmt,eyeLevel,headYaw,headRoll=0,0,0,0,0,.16
local twitch,twitchUntil,nextTwitch,nextScrape=0,0,3,6
local chase,reach=0,0
local lastState=nil
local parts,frames={}, {}
Run.RenderStepped:Connect(function(dt)
 if not ready or not root or not root.Parent then return end
 local target=root.CFrame
 cf=cf and cf:Lerp(target,1-math.exp(-dt*12)) or target
 local t=os.clock()
 local state=root:GetAttribute("Estado")
 if state~=lastState then lastState=state end
 local delta=prev and flat(cf.Position-prev).Magnitude or 0
 prev=cf.Position
 speed=approach(speed,math.min(delta/math.max(.001,dt),9),8,dt)
 walkAmt=approach(walkAmt,math.clamp(speed/1.2,0,1),5,dt)
 local hunting=(state=="Perseguir" or state=="Atacar" or state=="Notar") and 1 or 0
 chase=approach(chase,hunting,3,dt)
 -- ciclo: 0..0.42 a perna boa da o passo; 0.42..1 a outra vem se arrastando
 local oldCycle=cycle
 cycle=(cycle+math.min(delta,.4)/PASSADA)%1
 if walkAmt>.25 then
  if oldCycle<.42 and cycle>=.42 then corpo(stepSounds,"Passo"..math.random(1,3),.32+.28*chase) end
  if oldCycle>cycle then corpo(stepSounds,"Arrasto"..math.random(1,3),.16+.1*chase,.9+speed*.02) end
 end
 local u=cycle
 local stepPhase=u<.42 and u/.42 or 0
 local dragPhase=u>=.42 and (u-.42)/.58 or 0
 -- sobe no passo, afunda e pende para o lado da perna morta no arrasto
 local bob=walkAmt*(.16*math.sin(stepPhase*math.pi)-.22*math.sin(dragPhase*math.pi))
 local roll=walkAmt*(.07*math.sin(stepPhase*math.pi)-.1*math.sin(dragPhase*math.pi))
 local yawSway=walkAmt*.08*math.sin(u*2*math.pi)
 -- espasmos: a cabeca da trancos de vez em quando
 if t>=nextTwitch then
  nextTwitch=t+2.5+math.random()*5
  twitch=(math.random()*2-1)*.35
  twitchUntil=t+.12+math.random()*.12
 end
 local tw=t<twitchUntil and twitch or 0
 -- cabeca: olha para o que chamou atencao
 local where=root:GetAttribute("Olhar")
 local yawGoal=0
 if typeof(where)=="Vector3" then
  local rel=cf:PointToObjectSpace(where)
  yawGoal=math.clamp(math.atan2(-rel.X,-rel.Z),-1,1)
 else
  yawGoal=.25*math.sin(t*.37)+.15*math.sin(t*.91)
 end
 headYaw=approach(headYaw,yawGoal,state=="Notar" and 12 or 4,dt)
 headRoll=approach(headRoll,.16+tw-.12*chase,10,dt)
 -- grito: arqueia para tras, abre os bracos e treme
 local sc=t-screamAt
 local scream=sc<1.6 and smooth(sc/.18)*(1-smooth((sc-1.1)/.5)) or 0
 local shake=scream*.035*math.sin(t*61)
 -- farejar
 local sn=t-sniffAt
 local sniff=sn<1.6 and math.sin(math.clamp(sn/1.6,0,1)*math.pi) or 0
 -- golpe: ergue o facao (preparo), desce na diagonal (golpe) e volta (recupera)
 local st=t-strikeAt
 local raise=0
 if prepAt>strikeAt then
  local prep=t-prepAt
  raise=smooth(prep/prepTime)
  -- se o golpe nao vier (voce sumiu), abaixa devagar
  if prep>prepTime+1.2 then raise=raise*(1-smooth((prep-prepTime-1.2)/.6)) end
 elseif st>=0 and st<.2 and strikeAt-prepAt<prepTime+1.5 then
  raise=1-smooth(st/.16)
 end
 local swing=(st>=0 and st<1.2) and smooth(st/.18) or 0
 local recover=(st>=0 and st<1.2) and 1-smooth((st-.35)/.75) or 0
 -- olhos
 local lv=root:GetAttribute("Olhos") or 0
 local goalEye=lv>=1 and 1 or 0
 if lv>=2 and sc<.6 then goalEye=1.6 end
 eyeLevel=approach(eyeLevel,goalEye,lv>=2 and 14 or 3,dt)
 local col=eyeLevel>1 and OLHO_ACESO:Lerp(OLHO_FLASH,eyeLevel-1) or OLHO_APAGADO:Lerp(OLHO_ACESO,eyeLevel)
 for _,e in ipairs(visual.eyes) do e.Color=col end
 eyeLight.Color=col
 eyeLight.Brightness=.2+eyeLevel*.9
 eyeLight.Range=2+eyeLevel*2.5
 local glowSize=.22+.5*math.min(eyeLevel,1)+.75*math.max(0,eyeLevel-1)
 local glowFade=1-math.clamp(.25+.75*eyeLevel,0,1)
 for _,g in ipairs(glows) do
  g.gui.Size=UDim2.fromScale(glowSize,glowSize)
  g.gui.Brightness=1.5+2.5*eyeLevel
  for k,l in ipairs(g.layers) do
   l[1].BackgroundColor3=k==3 and col:Lerp(Color3.new(1,1,.9),.55) or col
   l[1].BackgroundTransparency=l[2]+(1-l[2])*glowFade
  end
 end
 -- raspar o facao no chao enquanto vaga
 if state=="Vagar" and walkAmt>.5 and t>=nextScrape then
  nextScrape=t+7+math.random()*9
  corpo(bladeSounds,"Raspar",.5)
 end

 -- pose em espaco do modelo
 local body=C(shake,bob,0)*A(0,yawSway,roll)
 local lean=.13+.1*walkAmt+.12*chase+.1*sniff-.25*scream+.25*swing*recover
 local saia=body*pivot(J.cintura,A(-.04*walkAmt,-yawSway*.6,-roll*.7))
 local tronco=body*pivot(J.cintura,A(-lean,-.35*swing*recover+.15*raise,0))
 local cabeca=tronco*pivot(J.pescoco,A(.15*scream-.25*sniff-.1*chase,headYaw,headRoll))
 reach=approach(reach,chase,4,dt)
 local armSwing=walkAmt*.08*math.sin(u*2*math.pi)
 local bracoE=tronco*pivot(J.ombroE,A(armSwing+.18*reach+.25*scream+.06*math.sin(t*1.3),0,-.25*scream))
 local antebracoE=bracoE*pivot(J.cotoveloE,A(.1*math.sin(t*2.1)*(1-chase)-.15*reach,0,0))
 -- braco do facao: pendurado; no preparo sobe por cima da cabeca, no golpe desce cruzando o corpo
 local shoulderX=-armSwing*.7+2.6*raise+(1.0-.6*swing)*swing*recover
 local shoulderZ=.35*raise-.55*swing*recover+.2*scream
 local bracoD=tronco*pivot(J.ombroD,A(shoulderX,-.2*swing*recover,shoulderZ))
 local antebracoD=bracoD*pivot(J.cotoveloD,A(.9*raise+.15*swing*recover,0,0))
 frames.Saia,frames.Tronco,frames.Cabeca=saia,tronco,cabeca
 frames.BracoE,frames.AntebracoE,frames.BracoD,frames.AntebracoD=bracoE,antebracoE,bracoD,antebracoD
 local base=cf
 table.clear(parts)
 local cfs={}
 for _,name in ipairs(PARTES) do
  local frame=base*frames[name]
  for _,entry in ipairs(visual[name]) do
   table.insert(parts,entry[1])
   table.insert(cfs,frame*entry[2])
  end
 end
 for i,g in ipairs(glows) do
  table.insert(parts,g.part)
  table.insert(cfs,base*frames.Cabeca*C(OLHOS_POS[i]))
  g.gui.Enabled=true
 end
 workspace:BulkMoveTo(parts,cfs,Enum.BulkMoveMode.FireCFrameChanged)
 holder.CFrame=base
 mouth.Position=(frames.Cabeca*C(J.olhos)).Position
 feet.Position=J.pes
 blade.Position=(frames.AntebracoD*C(J.lamina)).Position
 if visual.model.Parent~=workspace then visual.model.Parent=workspace end
end)

-- ------------------------------------------------------------ teste no Studio (tecla M)
if Run:IsStudio() then
 task.spawn(function()
  task.wait(2)
  if RS:GetAttribute("ModoVideo")==true then return end
  local gui=Instance.new("ScreenGui")
  gui.Name="MumiaTeste"
  gui.ResetOnSpawn=false
  local button=Instance.new("TextButton")
  button.Size=UDim2.fromOffset(150,34)
  button.Position=UDim2.new(0,16,1,-140)
  button.BackgroundColor3=Color3.fromRGB(25,18,15)
  button.BackgroundTransparency=.24
  button.TextColor3=Color3.fromRGB(242,219,175)
  button.Font=Enum.Font.GothamBold
  button.TextSize=14
  button.Text="[M] Mumia"
  button.Parent=gui
  gui.Parent=P.LocalPlayer:WaitForChild("PlayerGui")
  local function test()
   local cam=workspace.CurrentCamera
   net:FireServer("teste",cam and cam.CFrame.LookVector or nil)
  end
  button.Activated:Connect(test)
  UIS.InputBegan:Connect(function(input,used)
   if used or UIS:GetFocusedTextBox() then return end
   if input.KeyCode==Enum.KeyCode.M then test() end
  end)
  print("[Mumia] M habilitado no Studio")
 end)
end
]==]

if visual:GetAttribute("MumiaVisualVersao") == "v1.1" and visual.Source == NOVO then
	visual:SetAttribute("SomCorpo", corpo)
	print("[Mumia] Ja estava na v1.1. SomCorpo = " .. corpo .. ". Salve o place (Ctrl+S).")
	return
end
-- backup do codigo antigo (sem a malha, que nao muda)
local backup = SS:FindFirstChild("Invokyr_Backup") or Instance.new("Folder")
backup.Name = "Invokyr_Backup"
backup.Parent = SS
local copia = Instance.new("LocalScript")
copia.Name = "MumiaVisual_antes_" .. os.date("%Y%m%d_%H%M%S")
copia.Disabled = true
copia.Source = visual.Source
copia:SetAttribute("SomCorpoAntigo", tostring(visual:GetAttribute("SomCorpo")))
copia.Parent = backup

local ok = pcall(function()
	game:GetService("ScriptEditorService"):UpdateSourceAsync(visual, function() return NOVO end)
end)
if not ok then visual.Source = NOVO end
visual:SetAttribute("SomCorpo", corpo)
visual:SetAttribute("MumiaVisualVersao", "v1.1")
pcall(function() game:GetService("ChangeHistoryService"):SetWaypoint("Mumia v1.1") end)
print("[Mumia] v1.1 instalada. SomCorpo = " .. corpo .. ". Codigo antigo em ServerStorage > Invokyr_Backup. Salve o place (Ctrl+S).")
