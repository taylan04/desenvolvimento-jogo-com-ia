--[[
INVOKYR - Script 32: MUMIA v1.4
  - Olhos firmes: cacando, o corpo quase nao pende para os lados e a cabeca trava em voce
    (o olho varria mais de 1 stud de um lado para o outro; agora menos de 0,2).
  - Modo video: o Husband e a Mumia reagem assim que voce chega perto, sem esperar o fim da caminhada.
    Husband: a ~20 studs ele para, vira para voce, ri e atira (sem dano).
    Mumia: percebe desde o comeco (de pe, ~30 studs no escuro, ~50 com lanterna), grita e ataca.
  - Inclui tudo da v1.3 (pode rodar mesmo se nao rodou a v1.3).
Com o jogo PARADO, cole tudo na Command Bar e aperte Enter. Depois salve (Ctrl+S).
Os IDs dos sons continuam os mesmos. Os codigos antigos vao para ServerStorage > Invokyr_Backup.
]]
if game:GetService("RunService"):IsRunning() then error("Pare o jogo (Stop) antes de rodar este script.") end
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local visual = sps:FindFirstChild("MumiaVisual")
local husband = SSS:FindFirstChild("Husband")
local mumia = SSS:FindFirstChild("Mumia")
if not (visual and husband and mumia) then error("Faltou MumiaVisual, Husband ou Mumia. Abra o Jogo-V2-Mumia.rbxl.") end
local versao = visual:GetAttribute("MumiaVisualVersao")
if versao ~= "v1.1" and versao ~= "v1.2" and versao ~= "v1.3" and versao ~= "v1.4" then
	error("Rode antes o Atualizar-Mumia-v1.1.lua (som novo Mumia_Corpo_v2).")
end

local NOVO_VISUAL = [==[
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
local OLHO_APAGADO=Color3.fromRGB(110,48,14)
local OLHO_ACESO=Color3.fromRGB(255,176,64)
local OLHO_FLASH=Color3.fromRGB(255,226,160)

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
-- brilho dos olhos: cada olho tem um nucleo (brasa amendoada) e um halo que some aos poucos,
-- presos no rosto (nada se mexe; so a intensidade respira). As texturas sao geradas aqui mesmo
-- (degrade suave pixel a pixel), sem imagem para enviar.
local OLHOS_POS={V(-.076,6.5,-.70),V(.156,6.5,-.70)}
local function smoothstep(a,b,x) x=math.clamp((x-a)/(b-a),0,1) return x*x*(3-2*x) end
local function mix(a,b,k) return a+(b-a)*k end
-- gera uma textura: fn(x,y) devolve r,g,b (0..1) e alfa (0..1); x,y de -1 a 1
local function texture(w,h,fn)
 local ok,img=pcall(function() return AS:CreateEditableImage({Size=Vector2.new(w,h)}) end)
 if not ok or not img then return nil end
 local buf=buffer.create(w*h*4)
 local o=0
 for py=0,h-1 do
  for px=0,w-1 do
   local r,g,b,a=fn((px+.5)/w*2-1,(py+.5)/h*2-1)
   buffer.writeu8(buf,o,math.floor(math.clamp(r,0,1)*255+.5))
   buffer.writeu8(buf,o+1,math.floor(math.clamp(g,0,1)*255+.5))
   buffer.writeu8(buf,o+2,math.floor(math.clamp(b,0,1)*255+.5))
   buffer.writeu8(buf,o+3,math.floor(math.clamp(a,0,1)*255+.5))
   o=o+4
  end
 end
 img:WritePixelsBuffer(Vector2.zero,Vector2.new(w,h),buf)
 return img
end
-- cor do fogo: branco-amarelado no centro, ambar, laranja, brasa nas bordas
local function fire(k)
 k=math.clamp(k,0,1)
 if k<.35 then local q=k/.35 return 1,mix(.95,.78,q),mix(.78,.36,q) end
 if k<.7 then local q=(k-.35)/.35 return mix(1,.96,q),mix(.78,.5,q),mix(.36,.14,q) end
 local q=(k-.7)/.3
 return mix(.96,.78,q),mix(.5,.25,q),mix(.14,.05,q)
end
local TEX={}
task.spawn(function()
 -- nucleo: amendoa (mais larga que alta), centro quente e borda que se desfaz
 TEX.nucleo=texture(64,64,function(x,y)
  local r=math.sqrt((x/.62)^2+(y/.40)^2)
  local a=math.exp(-r*r*2.6)*(1-smoothstep(.85,1.6,r))
  local cr,cg,cb=fire(r*.75)
  return cr,cg,cb,a
 end)
 task.wait()
 -- halo: luz espalhada no ar, cai devagar (cauda longa) e um pouco esticada na horizontal
 TEX.halo=texture(128,128,function(x,y)
  local r2=(x/1.0)^2+(y/.78)^2
  local r=math.sqrt(r2)
  local a=(.55*math.exp(-r2*9)+.45/(1+r2*30)^1.15)*(1-smoothstep(.6,1,r))
  local cr,cg,cb=fire(.45+r*.6)
  return cr,cg,cb,a
 end)
end)
local glows={}
local function board(p,name,size)
 local gui=Instance.new("BillboardGui")
 gui.Name=name
 gui.Size=UDim2.fromScale(size,size)
 gui.LightInfluence=0
 gui.Brightness=2
 gui.MaxDistance=160
 gui.AlwaysOnTop=false
 gui.Enabled=false
 gui.ResetOnSpawn=false
 local img=Instance.new("ImageLabel")
 img.Size=UDim2.fromScale(1,1)
 img.BackgroundTransparency=1
 img.ImageTransparency=1
 img.Parent=gui
 gui.Parent=p
 return gui,img
end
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
 local g={part=p}
 g.halo,g.haloImg=board(p,"Halo",.9)
 g.core,g.coreImg=board(p,"Nucleo",.3)
 glows[i]=g
 return p
end
local texReady=false
local function applyTextures()
 if texReady or not (TEX.nucleo and TEX.halo) then return end
 texReady=true
 for _,g in ipairs(glows) do
  g.coreImg.ImageContent=Content.fromObject(TEX.nucleo)
  g.haloImg.ImageContent=Content.fromObject(TEX.halo)
 end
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
  for _,g in ipairs(glows) do
   g.core.Enabled=false
   g.halo.Enabled=false
  end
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
 -- cacando, o corpo quase nao pende (senao a cabeca e os olhos varrem para os lados)
 local calm=1-.82*chase
 local bob=walkAmt*(1-.35*chase)*(.16*math.sin(stepPhase*math.pi)-.22*math.sin(dragPhase*math.pi))
 local roll=walkAmt*calm*(.07*math.sin(stepPhase*math.pi)-.1*math.sin(dragPhase*math.pi))
 local yawSway=walkAmt*calm*.08*math.sin(u*2*math.pi)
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
 -- cacando, a cabeca trava em voce (rapido) e para de tremer
 headYaw=approach(headYaw,yawGoal,(state=="Notar" or hunting==1) and 16 or 4,dt)
 headRoll=approach(headRoll,(.16+tw)*(1-chase)+.03*chase,10,dt)
 -- grito: arqueia para tras, abre os bracos e treme
 local sc=t-screamAt
 local scream=sc<1.6 and smooth(sc/.18)*(1-smooth((sc-1.1)/.5)) or 0
 local shake=scream*.012*math.sin(t*61)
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
 eyeLight.Brightness=.15+eyeLevel*.7
 eyeLight.Range=1.6+eyeLevel*2
 -- brilho: tamanho e posicao fixos no rosto; so a intensidade respira de leve, como brasa
 applyTextures()
 local lit=math.min(eyeLevel,1)
 local flare=math.max(0,eyeLevel-1)/.6
 for i,g in ipairs(glows) do
  local flick=1+.03*math.sin(t*2.3+i)+.015*math.sin(t*7.1+i*2)
  local tint=Color3.new(1,1,1):Lerp(OLHO_APAGADO,.65*(1-lit))
  g.coreImg.ImageColor3=tint
  g.coreImg.ImageTransparency=1-math.clamp((.45+.5*lit)*flick,0,1)
  g.core.Size=UDim2.fromScale(.22+.04*lit+.05*flare,.22+.04*lit+.05*flare)
  g.core.Brightness=(.9+1.2*lit+1.1*flare)*flick
  local haloSize=.38+.42*lit+.45*flare
  g.halo.Size=UDim2.fromScale(haloSize,haloSize)
  g.haloImg.ImageColor3=tint
  g.haloImg.ImageTransparency=1-math.clamp((.12+.36*lit+.14*flare)*flick,0,1)
  g.halo.Brightness=(.7+.8*lit+.9*flare)*flick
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
 -- a cabeca desfaz o balanco do corpo (como um predador olhando a presa): os olhos ficam firmes
 local steady=.35+.65*chase
 local cabeca=tronco*pivot(J.pescoco,A(.15*scream-.25*sniff-.1*chase+lean*.55*chase,headYaw-yawSway*steady,headRoll-roll*steady))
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
  if not g.core.Enabled then
   g.core.Enabled=true
   g.halo.Enabled=true
  end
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

-- cada etapa: trocas {antigo, novo} aplicadas em ordem
local HUSBAND = {
	{ -- v1.3: cena 2 com a Mumia vindo na sua direcao
		{[==[-- Cena 1: voce aparece num corredor comprido. O Husband surge la no fundo, vem agachado na sua
--         direcao, para a alguns passos, ri, levanta o rifle e atira (passa raspando, sem dano)
--         e volta. Repete ate a cena acabar.
-- Cena 2: a Mumia se arrasta no corredor, da meia-volta, te nota (de pe), grita e ataca com o facao
--         (sem tirar vida). Agachado ela nao te ve.
-- Cena 3: tela escurece e voce aparece na entrada do Salao da Bailarina, olhando para ela.
-- Tecla N passa para a proxima cena (1 -> 2 -> 3 -> 1). Atributos deste script:
]==], [==[-- Cena 1: voce aparece num corredor comprido. O Husband surge la no fundo, vem agachado na sua
--         direcao, para a alguns passos, ri, levanta o rifle e atira (passa raspando, sem dano)
--         e volta. Repete ate a cena acabar.
-- Cena 2: a Mumia vem se arrastando do fundo do corredor, te nota (de pe), grita e ataca com o facao
--         (sem tirar vida). Agachado ela nao te ve.
-- Cena 3: tela escurece e voce aparece na entrada do Salao da Bailarina, olhando para ela.
-- Tecla N passa para a proxima cena (1 -> 2 -> 3 -> 1). Atributos deste script:
]==]},
		{[==[  placePlayer(p,pos,dir)
 end

 -- Cena 2: a Mumia. Voce fica numa ponta do corredor; ela aparece mais a frente, de costas,
 -- se arrasta para longe e da meia-volta na sua direcao. De pe, ela te nota: olhos, grito, facao.
 local mumiaCmd=game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
 local function sceneMummy(p)
  mumiaCmd=mumiaCmd or game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
]==], [==[  placePlayer(p,pos,dir)
 end

 -- Cena 2: a Mumia. Voce fica numa ponta do corredor; ela aparece la no fundo e vem se arrastando
 -- na sua direcao (como o Husband na cena 1). De pe, ela te nota: olhos, grito, facao.
 local mumiaCmd=game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
 local function sceneMummy(p)
  mumiaCmd=mumiaCmd or game:GetService("ServerStorage"):FindFirstChild("Invokyr_MumiaComando")
]==]},
		{[==[  if #points<3 then warn("[Modo Video] Mansao sem corredores para a Mumia.") return false end
  local n=#points
  local playerAt=points[1]
  local spawnAt=points[math.min(n,5)]
  local farAt=points[math.min(n,9)]
  local dir=flat(farAt-playerAt)
  if dir.Magnitude<1 then dir=V(0,0,-1) end
  dir=dir.Unit
  spot={pos=playerAt,dir=dir}
  placePlayer(p,playerAt,dir)
  mumiaCmd:Fire("cena",floor(spawnAt) or spawnAt,floor(farAt) or farAt,floor(playerAt+dir*3) or playerAt)
  return true
 end

]==], [==[  if #points<3 then warn("[Modo Video] Mansao sem corredores para a Mumia.") return false end
  local n=#points
  local playerAt=points[1]
  local spawnAt=points[math.min(n,9)]
  local midAt=points[math.min(n,5)]
  local dir=flat(spawnAt-playerAt)
  if dir.Magnitude<1 then dir=V(0,0,-1) end
  dir=dir.Unit
  spot={pos=playerAt,dir=dir}
  placePlayer(p,playerAt,dir)
  mumiaCmd:Fire("cena",floor(spawnAt) or spawnAt,floor(midAt) or midAt,floor(playerAt+dir*3) or playerAt)
  return true
 end

]==]},
	},
	{ -- v1.4: reage quando voce chega perto
		{[==[  local near=floor(playerAt+dir*9) or (playerAt+dir*9)
  local home=floor(far) or far
  task.spawn(function()
   local function waitArrive(limit)
    local untilTime=os.clock()+limit
    repeat task.wait(.2) until token~=my or not live or (live.cenaGoal==nil and live.state=="Vigiar") or os.clock()>untilTime
    return token==my and live~=nil
   end
   task.wait(2.5)
   while token==my and live do
    live.cenaFace=nil
    live.cenaGoal=near
    if not waitArrive(30) then return end
    live.cenaFace=-dir
    task.wait(2.4)
    if token~=my or not live then return end
    net:FireAllClients("riso","RisoLongo",live.root)
    task.wait(4.5)
    if token~=my or not live then return end
    if TIRO_NA_CENA then
     -- mira um pouco ao lado do seu peito: o rastro do tiro passa raspando, visivel na camera
]==], [==[  local near=floor(playerAt+dir*9) or (playerAt+dir*9)
  local home=floor(far) or far
  task.spawn(function()
   -- distancia ate voce (para ele reagir assim que voce chega perto, sem esperar o fim da caminhada)
   local function playerNear(d)
    local c=p.Character
    local r=c and c:FindFirstChild("HumanoidRootPart")
    return r~=nil and live~=nil and flat(r.Position-live.pos).Magnitude<d
   end
   local early=false
   local function waitArrive(limit,closeDist)
    early=false
    local untilTime=os.clock()+limit
    repeat
     task.wait(.2)
     if closeDist and token==my and live and playerNear(closeDist) then
      early=true
      live.cenaGoal=nil
      live.goal=nil
      break
     end
    until token~=my or not live or (live.cenaGoal==nil and live.state=="Vigiar") or os.clock()>untilTime
    return token==my and live~=nil
   end
   local function facePlayer()
    local c=p.Character
    local r=c and c:FindFirstChild("HumanoidRootPart")
    local f=r and live and flat(r.Position-live.pos)
    return (f and f.Magnitude>.5) and f.Unit or -dir
   end
   task.wait(2.5)
   while token==my and live do
    live.cenaFace=nil
    live.cenaGoal=near
    if not waitArrive(30,20) then return end
    live.cenaFace=facePlayer()
    task.wait(early and .6 or 2.4)
    if token~=my or not live then return end
    live.cenaFace=facePlayer()
    net:FireAllClients("riso","RisoLongo",live.root)
    task.wait(early and 3 or 4.5)
    if token~=my or not live then return end
    if TIRO_NA_CENA then
     -- mira um pouco ao lado do seu peito: o rastro do tiro passa raspando, visivel na camera
]==]},
	},
}
local MUMIA = {
	{
		{[==[ INICIO_ATRASO=4,
}
if VIDEO then
 -- na gravacao ela chega mais perto antes de notar (para os olhos e o grito aparecerem bem)
 CFG.VISAO_LANTERNA=32
 CFG.VISAO_ESCURO=24
 CFG.OUVIR_ANDANDO=12
 CFG.OUVIR_CORRENDO=30
 print("[Mumia] Modo video: sem dano, alcance curto.")
end

]==], [==[ INICIO_ATRASO=4,
}
if VIDEO then
 -- na gravacao ela percebe desde o comeco da caminhada: chegou perto de pe, ela ja te nota
 CFG.VISAO_LANTERNA=50
 CFG.VISAO_ESCURO=30
 CFG.OUVIR_ANDANDO=18
 CFG.OUVIR_CORRENDO=40
 print("[Mumia] Modo video: sem dano, alcance curto.")
end

]==]},
		{[==[  if ok and live then
   live.cenaGoal=b
   live.cenaNext=c
   live.blind=os.clock()+999
   live.arrive=os.clock()+.8
  end
 end
]==], [==[  if ok and live then
   live.cenaGoal=b
   live.cenaNext=c
   live.blind=nil
   live.arrive=os.clock()+.8
  end
 end
]==]},
	},
}

local backup = SS:FindFirstChild("Invokyr_Backup") or Instance.new("Folder")
backup.Name = "Invokyr_Backup"
backup.Parent = SS
local carimbo = os.date("%Y%m%d_%H%M%S")
local function guardar(script, nome)
	local copia = Instance.new(script.ClassName)
	copia.Name = nome .. "_antes_" .. carimbo
	copia.Disabled = true
	copia.Source = script.Source
	copia.Parent = backup
end
local function gravar(script, fonte)
	local ok = pcall(function()
		game:GetService("ScriptEditorService"):UpdateSourceAsync(script, function() return fonte end)
	end)
	if not ok then script.Source = fonte end
end
local function aplicar(script, nome, etapas)
	local fonte = script.Source
	local feitas, faltou = 0, 0
	for _, etapa in ipairs(etapas) do
		for _, troca in ipairs(etapa) do
			local antigo, novo = troca[1], troca[2]
			local i = string.find(fonte, antigo, 1, true)
			if i then
				fonte = string.sub(fonte, 1, i - 1) .. novo .. string.sub(fonte, i + #antigo)
				feitas = feitas + 1
			elseif not string.find(fonte, novo, 1, true) then
				faltou = faltou + 1
			end
		end
	end
	if faltou > 0 then
		warn("[Mumia] " .. nome .. ": versao diferente da esperada (" .. faltou .. " trecho(s) nao reconhecidos). Nada mudou nele.")
		return
	end
	if feitas > 0 then
		guardar(script, nome)
		gravar(script, fonte)
		print("[Mumia] " .. nome .. " atualizado.")
	else
		print("[Mumia] " .. nome .. " ja estava atualizado.")
	end
end

if visual.Source ~= NOVO_VISUAL then
	guardar(visual, "MumiaVisual")
	gravar(visual, NOVO_VISUAL)
	print("[Mumia] MumiaVisual atualizado (olhos firmes).")
else
	print("[Mumia] MumiaVisual ja estava na v1.4.")
end
visual:SetAttribute("MumiaVisualVersao", "v1.4")
aplicar(husband, "Husband", HUSBAND)
aplicar(mumia, "Mumia", MUMIA)
pcall(function() game:GetService("ChangeHistoryService"):SetWaypoint("Mumia v1.4") end)
print("[Mumia] v1.4 pronta. Salve o place (Ctrl+S).")
