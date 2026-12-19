-- Pure planning module: coordinates in 11-stud cells, no Instances created here.
local P={}
local D={{0,-1,"N"},{1,0,"L"},{0,1,"S"},{-1,0,"O"}}
local function key(x,z) return x..","..z end
local function rot(x,z,r) for _=1,r do x,z=-z,x end return x,z end
local function round(x) return math.floor(x+.5) end
local function rng(seed)
 local state=math.floor(seed)%2147483647
 if state<=0 then state=1 end
 return function(a,b)
  state=(state*16807)%2147483647
  if a then return a+math.floor(state/2147483647*(b-a+1)) end
  return state/2147483647
 end
end
local function shuffle(t,R)
 local a={} for _,v in ipairs(t) do a[#a+1]=v end
 for i=#a,2,-1 do local j=R(1,i);a[i],a[j]=a[j],a[i] end
 return a
end
local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
function P.generate(catalog,seed,cfg)
 cfg=cfg or {};local radius=cfg.Radius or 24
 local R=rng(seed);local occupied,private,rooms,graph={},{},{},{}
 local function reserve(x,z,id) occupied[key(x,z)]=id end
 for x=-1,1 do for z=-6,1 do reserve(x,z,"Hub") end end
 for _,x in ipairs({-2,2}) do for z=-4,-3 do reserve(x,z,"Hub") end end
 local hub={{x=2,z=0,dx=-1,dz=0},{x=-2,z=0,dx=1,dz=0},{x=0,z=2,dx=0,dz=-1},
  {x=3,z=-4,dx=-1,dz=0},{x=-3,z=-4,dx=1,dz=0}}
 local protected={} for _,p in ipairs(hub) do protected[key(p.x,p.z)]=true end
 local function free(x,z) return math.abs(x)<=radius and math.abs(z)<=radius and not occupied[key(x,z)] and not private[key(x,z)] end
 local function candidate(spec,x0,z0,r)
  local w,h=spec.w,spec.h;if r%2==1 then w,h=h,w end
  local cx,cz=x0+(w-1)/2,z0+(h-1)/2
  local room={name=spec.name,spec=spec,w=w,h=h,x0=x0,z0=z0,cx=cx,cz=cz,r=r,ports={}}
  for _,s in ipairs(spec.ports) do
   local sx,sz=rot(s.x/11,s.z/11,r);local dx,dz=rot(s.dx,s.dz,r)
   local x,z=cx+sx+dx*.5,cz+sz+dz*.5
   if math.abs(x-round(x))<.03 and math.abs(z-round(z))<.03 then
    room.ports[#room.ports+1]={x=round(x),z=round(z),dx=dx,dz=dz,side=s.side}
   end
  end
  return room
 end
 local function fits(s,extra)
  for x=s.x0-1,s.x0+s.w do for z=s.z0-1,s.z0+s.h do
   if math.abs(x)>radius or math.abs(z)>radius or occupied[key(x,z)] or private[key(x,z)] or protected[key(x,z)] then return false end
   if extra and x>=extra.x0 and x<extra.x0+extra.w and z>=extra.z0 and z<extra.z0+extra.h then return false end
  end end
  return #s.ports>0
 end
 local function commit(s)
  s.id=#rooms+1;rooms[#rooms+1]=s
  for x=s.x0,s.x0+s.w-1 do for z=s.z0,s.z0+s.h-1 do reserve(x,z,s.id) end end
 end
 local commons,challenges={},{}
 for _,s in ipairs(catalog) do
  if s.kind=="Desafio" then challenges[#challenges+1]=s else commons[#commons+1]=s end
 end
 commons=shuffle(commons,R);challenges=shuffle(challenges,R)
 local nc=math.min(cfg.CommonCount or 8,#commons)
 local nd=math.min(cfg.ChallengeCount or 3,#challenges)
 if nc<3 then return nil,"Instale pelo menos tres salas comuns na biblioteca." end
 local used={};local rewardCount=0
 for di=1,nd do
  local spec=challenges[di];local placed=false
  for _=1,1200 do
   local r=R(0,3);local w,h=spec.w,spec.h;if r%2==1 then w,h=h,w end
   local a=candidate(spec,R(-radius+2,radius-w-1),R(-radius+2,radius-h-1),r)
   if math.abs(a.cx)+math.abs(a.cz)>=18 and fits(a) then
    local entry,exit
    for _,p in ipairs(a.ports) do if p.side==(spec.reward and "S" or (spec.entry or "S")) then entry=p end;if p.side==spec.reward then exit=p end end
    if entry then
     local reward
     if not spec.reward then placed=true
     elseif exit then
      for ci,c in ipairs(commons) do
       if not used[ci] and c.configurable then
        for rr=0,3 do
         local rw,rh=c.w,c.h;if rr%2==1 then rw,rh=rh,rw end
         for _,cp in ipairs(c.ports) do
          local dx,dz=rot(cp.dx,cp.dz,rr)
          if dx==-exit.dx and dz==-exit.dz then
           local px,pz=rot(cp.x/11,cp.z/11,rr)
           local x0=exit.x-dx*.5-px-(rw-1)/2
           local z0=exit.z-dz*.5-pz-(rh-1)/2
           if math.abs(x0-round(x0))<.03 and math.abs(z0-round(z0))<.03 then
            local b=candidate(c,round(x0),round(z0),rr)
            if fits(b,a) then
             for _,bp in ipairs(b.ports) do
              if bp.side==cp.side then b.active={bp} end
             end
             b.rewardFor=spec.name;reward=b;used[ci]=true;placed=true;break
            end
           end
          end
         end
         if placed then break end
        end
       end
       if placed then break end
      end
     end
     if placed then
      a.active={entry};commit(a)
      if reward then
       a.active[#a.active+1]=exit;commit(reward);rewardCount=rewardCount+1
       private[key(exit.x,exit.z)]=true
      end
      break
     end
    end
   end
  end
  if not placed then return nil,"Nao coube o desafio "..spec.name end
 end
 local placedCommon=rewardCount
 for ci,spec in ipairs(commons) do
  if placedCommon>=nc then break end
  if not used[ci] then
   local placed=false
   for _=1,600 do
    local r=R(0,3);local w,h=spec.w,spec.h;if r%2==1 then w,h=h,w end
    local s=candidate(spec,R(-radius+2,radius-w-1),R(-radius+2,radius-h-1),r)
    if fits(s) then
     local ports=shuffle(s.ports,R);s.active={}
     local n=spec.configurable and R(1,math.min(3,#ports)) or #ports
     for i=1,n do s.active[i]=ports[i] end
     commit(s);placedCommon=placedCommon+1;placed=true;break
    end
   end
   if not placed then return nil,"Nao coube "..spec.name end
  end
 end
 if placedCommon~=nc then return nil,"Acervo insuficiente para esta combinacao." end
 local function node(x,z)
  local k=key(x,z)
  if not graph[k] then graph[k]={x=x,z=z,edges={},open={}} end
  return graph[k]
 end
 local function edge(a,b)
  node(a.x,a.z).edges[key(b.x,b.z)]=true;node(b.x,b.z).edges[key(a.x,a.z)]=true
 end
 -- Deterministic Dijkstra with a binary heap and fixed random cell costs.
 local weights={}
 for x=-radius,radius do for z=-radius,radius do weights[key(x,z)]=1+R()*2.4 end end
 local function route(start,targets,onlyNew)
  local sk=key(start.x,start.z)
  if targets[sk] then node(start.x,start.z);return true end
  local heap={{0,start.x,start.z}};local cost={[sk]=0};local prev={}
  local function push(v)
   local i=#heap+1;heap[i]=v
   while i>1 do local p=math.floor(i/2);if heap[p][1]<=v[1] then break end;heap[i]=heap[p];i=p;heap[i]=v end
  end
  local function pop()
   local first,last=heap[1],table.remove(heap)
   if #heap>0 then
    heap[1]=last;local i=1
    while i*2<=#heap do local j=i*2;if j<#heap and heap[j+1][1]<heap[j][1] then j=j+1 end
     if heap[i][1]<=heap[j][1] then break end;heap[i],heap[j]=heap[j],heap[i];i=j
    end
   end
   return first
  end
  while #heap>0 do
   local q=pop();local g,x,z=q[1],q[2],q[3];local k=key(x,z)
   if g==cost[k] then
    if targets[k] then
     while k~=sk do local p=prev[k];edge({x=x,z=z},p);x,z=p.x,p.z;k=key(x,z) end
     return true
    end
    for _,d in ipairs(D) do
     local nx,nz=x+d[1],z+d[2];local nk=key(nx,nz)
     if free(nx,nz) and (not onlyNew or not graph[nk] or targets[nk]) then
      local ng=g+weights[nk]
      if ng<(cost[nk] or math.huge) then cost[nk]=ng;prev[nk]={x=x,z=z};push({ng,nx,nz}) end
     end
    end
   end
  end
  return false
 end
 node(hub[1].x,hub[1].z)
 for i=2,#hub do if not route(hub[i],graph) then return nil,"Saida do centro bloqueada" end end
 for _,s in ipairs(rooms) do
  if not s.rewardFor then
   for _,p in ipairs(s.active) do
    if not private[key(p.x,p.z)] and not route(p,graph) then return nil,"Sala isolada: "..s.name end
   end
  end
 end
 -- Extra links turn branches into escape loops.
 local loops=0;local cells={}
 for x=-radius,radius do for z=-radius,radius do local n=graph[key(x,z)];if n then cells[#cells+1]=n end end end
 local function distances(start)
  local dist={[key(start.x,start.z)]=0};local q={start};local i=1
  while i<=#q do local a=q[i];i=i+1;local k=key(a.x,a.z)
   for _,d in ipairs(D) do local nk=key(a.x+d[1],a.z+d[2])
    if graph[k].edges[nk] and not dist[nk] then dist[nk]=dist[k]+1;q[#q+1]=graph[nk] end
   end
  end
  return dist
 end
 for _=1,100 do
  if loops>=3 then break end
  local a=cells[R(1,#cells)];local dist=distances(a)
  for _,b in ipairs(shuffle(cells,R)) do
   local man=math.abs(a.x-b.x)+math.abs(a.z-b.z)
   if man>=3 and man<=6 and (dist[key(b.x,b.z)] or 0)>=14 then
    if route(a,{[key(b.x,b.z)]=true},true) then loops=loops+1;break end
   end
  end
 end
 local deadends=0
 for _,a in ipairs(shuffle(cells,R)) do
  if deadends==4 then break end
  local d=D[R(1,4)];local path={a};local good=true
  for i=1,R(2,4) do
   local x,z=a.x+d[1]*i,a.z+d[2]*i
   if not free(x,z) or graph[key(x,z)] then good=false;break end
   for _,v in ipairs(D) do
    if graph[key(x+v[1],z+v[2])] and key(x+v[1],z+v[2])~=key(path[#path].x,path[#path].z) then good=false end
   end
   path[#path+1]={x=x,z=z}
  end
  if good then for i=2,#path do edge(path[i-1],path[i]) end;deadends=deadends+1 end
 end
 local dist=distances(hub[1])
 for _,s in ipairs(rooms) do
  if s.spec.kind=="Desafio" then
   s.distance=(dist[key(s.active[1].x,s.active[1].z)] or 999)*11
   if s.distance<(cfg.MinChallengeDistance or 176) or s.distance>(cfg.MaxChallengeDistance or 880) then return nil,"Distancia de desafio fora da faixa" end
  end
 end
 for _,s in ipairs(rooms) do for _,p in ipairs(s.active) do
  local n=node(p.x,p.z)
  for _,d in ipairs(D) do if d[1]==-p.dx and d[2]==-p.dz then n.open[d[3]]=true end end
 end end
 for _,p in ipairs(hub) do
  local n=node(p.x,p.z)
  for _,d in ipairs(D) do if d[1]==p.dx and d[2]==p.dz then n.open[d[3]]=true end end
 end
 for _,n in pairs(graph) do
  for _,d in ipairs(D) do if n.edges[key(n.x+d[1],n.z+d[2])] then n.open[d[3]]=true end end
 end
 return {rooms=rooms,graph=graph,occupied=occupied,private=private,hub=hub,seed=seed,loops=loops,deadends=deadends,commonCount=nc,challengeCount=nd,corridorCount=count(graph)}
end
return P
