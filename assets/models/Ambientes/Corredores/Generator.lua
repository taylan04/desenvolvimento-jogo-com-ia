local G={}
local storage=game:GetService("ServerStorage")
local tags=game:GetService("CollectionService")
local planner=require(script.Parent.Planner)
local D={N={0,-1},L={1,0},S={0,1},O={-1,0}}
local ORDER={"N","L","S","O"}
local busy=false
local function k(x,z) return x..","..z end
local function folder(parent,name,class)
 local f=Instance.new(class or "Folder");f.Name=name;f.Parent=parent;return f
end
function G.catalog()
 local library=assert(storage:FindFirstChild("Invokyr_Salas"),"Biblioteca Invokyr_Salas ausente.")
 local entries,skipped={},{}
 for _,room in ipairs(library:GetChildren()) do
  local w,h=room:GetAttribute("CelulasX"),room:GetAttribute("CelulasZ")
  local kind=room:GetAttribute("Tipo")
  if room:IsA("Model") and type(w)=="number" and type(h)=="number" and (kind=="Comum" or kind=="Desafio") then
   local spec={name=room.Name,w=w,h=h,kind=kind,ports={},template=room,configurable=room:FindFirstChild("ConfigurarPortas")~=nil}
   if room:GetAttribute("ProximaSalaRequerTotem") then spec.reward=room:GetAttribute("SaidaRecompensa") or "N" end
   for _,a in ipairs(room:GetDescendants()) do
    local side=a.Name:match("^Encaixe_([NSLO])$")
    if a:IsA("Attachment") and side then
     local p=room:GetPivot():PointToObjectSpace(a.WorldPosition)
     if math.abs(p.Y)>.2 then error(room.Name..": encaixe fora do piso: "..side) end
     spec.ports[#spec.ports+1]={side=side,x=p.X,z=p.Z,dx=D[side][1],dz=D[side][2]}
    end
   end
   table.sort(spec.ports,function(a,b)return a.side<b.side end)
   if #spec.ports>0 and w>0 and h>0 and w==math.floor(w) and h==math.floor(h) then entries[#entries+1]=spec
   else skipped[#skipped+1]=room.Name.." (encaixes ou tamanho ausentes)" end
  else skipped[#skipped+1]=room.Name.." (fora do padrao da biblioteca)" end
 end
 table.sort(entries,function(a,b)return a.name<b.name end)
 return entries,skipped
end
local function mask(open)
 local s="" for _,side in ipairs(ORDER) do if open[side] then s=s..side end end return s
end
local function rotatedMask(letters,r)
 local o={}
 for c in letters:gmatch('.') do
  for i,s in ipairs(ORDER) do if c==s then o[ORDER[(i-1+r)%4+1]]=true end end
 end
 return mask(o)
end
local function archivePreviews(destination)
 local box=storage:FindFirstChild("Invokyr_PreviasGuardadas_Gerador") or folder(storage,"Invokyr_PreviasGuardadas_Gerador")
 if box:GetAttribute("Preparado") then return box end
 local list={}
 for _,p in ipairs(destination:GetChildren()) do if p:IsA("Model") and p.Name~="Atrio" and p.Name~="SalaPrincipal" then list[#list+1]=p end end
 for _,p in ipairs(workspace:GetChildren()) do if p:IsA("Model") and p.Name:match("^Previa_") and p:GetAttribute("PecaInvokyr") then list[#list+1]=p end end
 local baseplate=workspace:FindFirstChild("Baseplate")
 if baseplate and baseplate:IsA("BasePart") then list[#list+1]=baseplate end
 -- Loose demonstrations present in the supplied place are preserved out of the generated area.
 for _,name in ipairs({"Scene","Armario","Armario2","Armario3","TribunalJustica","Invokyr_Conferencia","Invokyr_TesteMateriais2"}) do
  local p=workspace:FindFirstChild(name);if p then list[#list+1]=p end
 end
 local tribunal=game:GetService("ServerScriptService"):FindFirstChild("Tribunal")
 if tribunal then list[#list+1]=tribunal end
 local starter=game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
 local justiceFX=starter and starter:FindFirstChild("JusticeEffects")
 if justiceFX then list[#list+1]=justiceFX end
 local atrium=destination:FindFirstChild("Atrio")
 if atrium then
  for _,containerName in ipairs({"Visual","Colisao"}) do
   local container=atrium:FindFirstChild(containerName)
   if container then for _,p in ipairs(container:GetChildren()) do
    if p.Name:match("^Fecho_Leste") or p.Name:match("^Fecho_Oeste") or p.Name:match("^COL_Fecho_") then list[#list+1]=p end
   end end
  end
 end
 for _,p in ipairs(list) do
  local ref=folder(p,"Gerador_ParentAnterior","ObjectValue");ref.Value=p.Parent
  p.Parent=box
 end
 box:SetAttribute("Preparado",true)
 return box
end
function G.build(seed,options)
 assert(not busy,"Ja existe um sorteio em andamento.");busy=true
 local staged
 local ok,result=pcall(function()
  options=options or {};seed=math.floor(seed or os.time())
  local catalog,skipped=G.catalog()
  local kit=assert(storage:FindFirstChild("Invokyr_Corredores"),"Importe o Kit-Corredores e execute o instalador primeiro.")
  local config=script.Parent.Config
  local cfg={Radius=config:GetAttribute("RaioCelulas") or 24,CommonCount=config:GetAttribute("SalasComuns") or 8,
   ChallengeCount=config:GetAttribute("Desafios") or 3,MinChallengeDistance=176,MaxChallengeDistance=880}
  local plan,reason
  for attempt=0,39 do
   plan,reason=planner.generate(catalog,seed+attempt*7919,cfg)
   if plan then break end
   task.wait()
  end
  assert(plan,"Nao foi possivel sortear: "..tostring(reason))
  local inv=assert(workspace:FindFirstChild("Invokyr"),"Invokyr ausente")
  local mansion=assert(inv:FindFirstChild("Mansao"),"Mansao ausente")
  local destination=assert(mansion:FindFirstChild("Salas"),"Pasta Salas ausente")
  local atrium=assert(destination:FindFirstChild("Atrio"),"Atrio ausente")
  local anchor=assert(atrium:FindFirstChild("AncoraEncaixes",true),"Ancora do Atrio ausente")
  -- The supplied place has its tower at the origin and the atrium entrance at Z=-14.4853.
  local base=anchor.CFrame*CFrame.new(0,0,14.4853)
  local random=Random.new(plan.seed)
  local variants={}
  for _,p in ipairs(kit:GetChildren()) do
   if p:IsA("Model") and p:GetAttribute("Aberturas") and p:GetAttribute("Aberturas")~="" and p.Name~="SaidaTorre" then
    for r=0,3 do
     local m=rotatedMask(p:GetAttribute("Aberturas"),r)
     variants[m]=variants[m] or {};table.insert(variants[m],{p,r})
    end
   end
  end
  for _,set in pairs(variants) do table.sort(set,function(a,b)return a[1].Name..a[2]<b[1].Name..b[2] end) end
  staged=Instance.new("Model");staged.Name="Gerada";staged:SetAttribute("InvokyrGerador",1)
  staged:SetAttribute("Semente",plan.seed);staged:SetAttribute("SalasComuns",plan.commonCount);staged:SetAttribute("Desafios",plan.challengeCount)
  local rooms=folder(staged,"Salas");local corridors=folder(staged,"Corredores")
  for _,s in ipairs(plan.rooms) do
   local room=s.spec.template:Clone();room.Name=s.name
   for name in pairs(room:GetAttributes()) do if name:match("^Previa") then room:SetAttribute(name,false) end end
   room:PivotTo(base*CFrame.new(s.cx*11,0,s.cz*11)*CFrame.Angles(0,-s.r*math.pi/2,0))
   room:SetAttribute("MansaoGerada",true)
   local angles={} for _,p in ipairs(s.active) do angles[p.side]=100 end
   if s.spec.configurable then require(room.ConfigurarPortas)(room,angles) end
   if s.rewardFor then
    room:SetAttribute("RecompensaDe",s.rewardFor)
    local points={}
    for _,p in ipairs(room:GetDescendants()) do if p:IsA("BasePart") and tags:HasTag(p,"Invokyr_Esconderijo") then points[#points+1]=p end end
    table.sort(points,function(a,b)return a:GetFullName()<b:GetFullName() end)
    assert(#points>0,"Sala de recompensa sem esconderijo: "..s.name)
    points[1]:SetAttribute("TotemObrigatorio",true)
   end
   room.Parent=rooms
  end
  local n=0
  for x=-cfg.Radius,cfg.Radius do for z=-cfg.Radius,cfg.Radius do
   local cell=plan.graph[k(x,z)]
   if cell then
    local choices=assert(variants[mask(cell.open)],"Peca de corredor ausente: "..mask(cell.open))
    local choice=choices[random:NextInteger(1,#choices)]
    local piece=choice[1]:Clone();piece.Name=string.format("C_%d_%d_%s",x,z,piece.Name)
    piece:PivotTo(base*CFrame.new(x*11,0,z*11)*CFrame.Angles(0,-choice[2]*math.pi/2,0));piece.Parent=corridors
    n=n+1;if n%40==0 then task.wait() end
   end
  end end
  for _,spec in ipairs({{"AdaptadorAtrioL",22},{"AdaptadorAtrioO",-22}}) do
   local piece=assert(kit:FindFirstChild(spec[1]),"Faltou adaptador do Atrio"):Clone()
   piece:PivotTo(base*CFrame.new(spec[2],0,-38.5));piece.Parent=corridors
  end
  local old=mansion:FindFirstChild("Gerada")
  assert(not old or old:GetAttribute("InvokyrGerador")==1,"Outro objeto usa o nome Gerada.")
  if options.ArchivePreviews then archivePreviews(destination) end
  if old then old.Parent=nil end
  staged.Parent=mansion
  if old then old:Destroy() end
  local message=string.format("Semente %d | %d salas comuns | %d desafios | %d corredores | %d atalhos",plan.seed,plan.commonCount,plan.challengeCount,n,plan.loops)
  print("[INVOKYR] "..message)
  for _,s in ipairs(skipped) do warn("[INVOKYR] Nao sorteada: "..s) end
  return {model=staged,plan=plan,message=message,skipped=skipped}
 end)
 busy=false
 if not ok then if staged and not staged.Parent then staged:Destroy() end;error(result) end
 return result
end
function G.prepare()
 local inv=workspace:FindFirstChild("Invokyr")
 local salas=inv and inv:FindFirstChild("Mansao") and inv.Mansao:FindFirstChild("Salas")
 local atrium=salas and salas:FindFirstChild("Atrio")
 local anchor=atrium and atrium:FindFirstChild("AncoraEncaixes",true)
 if not anchor then return false,"Nao achei o centro fixo da mansao." end
 local base=anchor.CFrame*CFrame.new(0,0,14.4853)
 local roots={}
 for _,player in ipairs(game:GetService("Players"):GetPlayers()) do
  local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart")
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  if root and hum and hum.Health>0 then
   local p=base:PointToObjectSpace(root.Position)
   if Vector2.new(p.X,p.Z).Magnitude>12 or p.Y<0 or p.Y>17 then return false,"Todos precisam voltar para dentro da torre antes de jogar o dado." end
   roots[#roots+1]={root,root.Anchored}
  end
 end
 if busy then return false,"A mansao ainda esta sendo preparada." end
 for _,r in ipairs(roots) do r[1].Anchored=true end
 local ok,result=pcall(function()
  local remotes=game:GetService("ReplicatedStorage"):FindFirstChild("Invokyr")
  if remotes and remotes:FindFirstChild("AbrirPortas") then remotes.AbrirPortas:Fire("todas",false) end
  task.wait(3)
  return G.build(os.time()+math.random(1,100000),{ArchivePreviews=true})
 end)
 for _,r in ipairs(roots) do if r[1].Parent then r[1].Anchored=r[2] end end
 if not ok then warn(result);return false,"Nao consegui preparar a mansao. Veja a mensagem no Output." end
 return true,result.message
end
return G
