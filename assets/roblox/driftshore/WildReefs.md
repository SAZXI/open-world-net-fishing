# Wild Reefs

The open Studio session already contains this build. To recover it in a pre-expansion copy with Driftshore Rift installed, sync the game scripts and run the code block once in the Studio Command Bar in Edit mode. Use a separate copy of the place. The tool expects the original WholeOceanMesh triangulation and scenery clusters. It stops if the expansion is already installed. Use the pre-expansion copy for a complete rollback, as some preserved decorations were also lowered onto the new floor.

The six source models are in ServerStorage.ReefMasters. Clone a model, scale it and place its pivot at the seabed. The copies are independent. The originals of displaced floor triangles and replaced props are in ServerStorage.ShelfArchive. The physical floor is under OuterWaters.SeaFloorLowPoly.Escarpments. WildReefs holds the visual models and the twelve site positions used by the camera controller.

| X | Z | Approximate depth in studs |
| ---: | ---: | ---: |
| -937 | -225 | 84 |
| -451 | -390 | 76 |
| -131 | -230 | 59 |
| 566 | -1555 | 99 |
| -634 | -1066 | 94 |
| -462 | -1382 | 87 |
| 515 | -235 | 71 |
| -782 | -549 | 90 |
| -308 | -865 | 78 |
| -778 | -2385 | 98 |
| 1542 | -3369 | 100 |
| 1216 | -2047 | 96 |

```luau
--!strict
do
assert(game:GetService("RunService"):IsEdit())
local history=game:GetService("ChangeHistoryService")
history:SetWaypoint("Before reef shelves")
local o=workspace.OuterWaters local mesh=o.SeaFloorLowPoly.WholeOceanMesh local old=o:FindFirstChild("Driftshore_DeepRift_Design") local V=Vector3.new local orig={} local function verts(p) local h=p.Size/2 local r=p.CFrame.RightVector.Y>0 and 1 or -1 local function a(y,z) return p.CFrame*V(h.X*r,h.Y*y,h.Z*z) end return {a(-1,-1),a(-1,1),a(1,1)} end

local ss=game:GetService("ServerStorage")
assert(not ss:FindFirstChild("ShelfArchive") and not o:FindFirstChild("WildReefs"))
local function node(n,p,c) local a=Instance.new(c or "Folder") a.Name=n a.Parent=p return a end
local archive=node("ShelfArchive",nil)
local floor=node("Escarpments",nil)
local sites={{-937,-225,84},{-451,-390,76},{-131,-230,59},{566,-1555,99},{-634,-1066,94},{-462,-1382,87},{515,-235,71},{-782,-549,90},{-308,-865,78},{-778,-2385,98},{1542,-3369,100},{1216,-2047,96}}
local function key(v) return math.round(v.X)..","..math.round(v.Z) end
local pairsByFoot={} local oldParts={} local stats={}
for _,p in mesh:GetDescendants() do if p:IsA("WedgePart") then
 local a=verts(p) local k=key(a[2]).."|"..key(a[3])
 local q=pairsByFoot[k]
 if not q then pairsByFoot[k]={p,a} else
 assert((q[2][2]-a[2]).Magnitude<.1)
 for i,s in sites do local id=s[1]..","..s[2]
 local x,y,z=a[1],q[2][1],a[3]
 if key(x)==id then x,z=z,x elseif key(y)==id then y,z=z,y end
 if key(z)==id then
 stats[i]=(stats[i] or 0)+1
 table.insert(oldParts,p) table.insert(oldParts,q[1])
 s[4]=s[4] or {} table.insert(s[4],{x,y,z}) break
 end end
 end end end
local rgb=Color3.fromRGB
local function part(parent,kind,name,sz,cf,col,mat,solid)
 local p=Instance.new(kind) p.Name=name p.Anchored=true p.CanCollide=solid or false p.CanTouch=false p.CanQuery=solid or false p.CastShadow=false
 p.Material=mat or Enum.Material.Slate p.Color=col p.Size=sz p.CFrame=cf p.Parent=parent return p
end
local function tri(a,b,c,col)
 local ab,ac,bc=(a-b).Magnitude,(a-c).Magnitude,(b-c).Magnitude
 if ab>math.max(ac,bc) then a,c=c,a elseif ac>bc then a,b=b,a end
 local v=(c-b).Unit local foot=b+v*(a-b):Dot(v)
 local up=(a-foot).Unit
 for _,p in {b,c} do
  local back=(foot-p).Unit local right=up:Cross(back)
  assert((foot-p).Magnitude>.01)
  part(floor,"WedgePart","Cliff",V(2.6,(a-foot).Magnitude,(foot-p).Magnitude),CFrame.fromMatrix((a+p)/2-right*math.sign(right.Y)*1.3,right,up,back),col,Enum.Material.Slate,true)
 end
end

local function lift(v,h) return V(v.X,h,v.Z) end
for i,s in sites do
 local ring={} local counts={}
 for _,face in s[4] do
 local x,y,z=table.unpack(face)
 for _,v in {x,y} do
 local k=key(v) counts[k]=(counts[k] or 0)+1
 if not ring[k] then
 local a=math.atan2(v.Z-z.Z,v.X-z.X)
 local f=.49+.115*math.sin(a*2+i)+.056*math.sin(a*5-i)
 local w=.5+.5*math.cos(a+i*2)
 local h=math.min(-16,z.Y+4+6*math.sin(a*3+i))
 local lip=lift(z:Lerp(v,f),h-11*w)
 local ledge=lift(z:Lerp(v,f-.038-w*.056),h-21-w*13)
 local foot=lift(z:Lerp(v,math.max(.13,f-.092-w*.21)),-s[3]+4+9*w)
 ring[k]={v,lip,ledge,foot}
 end end
 local l,r=ring[key(x)],ring[key(y)]
 local shades={rgb(124,151,150),rgb(53,84,103),rgb(39,63,87),rgb(61,94,109)}
 for j=1,3 do
 local a,b,c,d=l[j],r[j],l[j+1],r[j+1]
 tri(a,b,d,shades[j]) tri(a,c,d,shades[j]:Lerp(rgb(33,56,82),.18))
 end
 tri(l[4],r[4],lift(z,-s[3]),shades[4])
 end
 for _,n in counts do assert(n==2,"Incomplete site "..i) end
end
for _,p in floor:GetChildren() do local s=p.Size local dy,dz=.18,.18 p.Size=s+V(0,dy,dz) p.CFrame=p.CFrame*CFrame.new(0,dy/6,-dz/6) end for _,p in floor:GetChildren() do local s=p.Size local r=(s.Y+s.Z-math.sqrt(s.Y*s.Y+s.Z*s.Z))/2 local k=math.min(.04,.09/r) p.Size=s+V(0,k*s.Y,k*s.Z) p.CFrame=p.CFrame*CFrame.new(0,k*(s.Y/2-r),-k*(s.Z/2-r)) end
local function archiveItem(p)
 local bin=archive:FindFirstChild(p.Parent.Name) or node(p.Parent.Name,archive)
 p.Parent=bin
end

local kit=node("ReefMasters",nil)
local reefs=node("WildReefs",nil)
local CF,A=CFrame.new,CFrame.Angles
local smooth=Enum.Material.SmoothPlastic
local function master(n)
 local m=node(n,kit,"Model") m.WorldPivot=CFrame.identity return m
end
local function put(m,n,sz,cf,c,shape,glow)
 local p=part(m,shape=="w" and "WedgePart" or "Part",n,sz,cf,c,glow and Enum.Material.Neon or smooth)
 if shape=="c" then p.Shape=Enum.PartType.Cylinder end
 return p
end
local function twig(m,a,b,r,c,g)
 return put(m,"Branch",V((a-b).Magnitude+r*.42,r,r),CFrame.lookAt((a+b)/2,b)*A(0,math.pi/2,0),c,"c",g)
end
local function disc(m,at,d,h,c,tilt)
 return put(m,"Shelf",V(h,d,d),CF(at)*A(0,0,1.571+tilt),c,"c")
end
local ink,blue,jade,mint=rgb(40,61,82),rgb(69,110,132),rgb(38,142,128),rgb(95,205,164)
local rose,peach,gold=rgb(221,69,92),rgb(255,143,107),rgb(255,205,106)
local function crag(m,x,y,z,w,h,angle,color)
 local cf=CF(x,y,z)*A(.13,angle,-.13)
 put(m,"Basalt",V(w,h,w*.84),cf,color)
 put(m,"Split face",V(w,h,w*.56),cf*CF(0,0,-w*.7)*A(0,0,.0),color:Lerp(ink,.44),"w")
 put(m,"Crown",V(w*.99,h*.38,w*.85),cf*CF(0,h*.68,0)*A(0,1.57,0)*CFrame.identity,color:Lerp(mint,.19),"w")
end
local cliff=master("Split basalt")
crag(cliff,0,2,0,7,10,.4,blue)
crag(cliff,4,1,1,4,7,-.6,ink)
crag(cliff,-3,0,2,5,5,1.4,blue)
local fan=master("Sunset sea fan")
local function branch(a,b,r,depth)
 twig(fan,a,b,r,depth==2 and rose or peach)
 if depth==0 then
 twig(fan,b,b+(b-a).Unit*.54,.26,gold,true)
 else
 local d=(b-a)
 for _,s in {-1,1} do
 local turn=.42*s+.11
 branch(b,b+A(.16*s,0,turn):VectorToWorldSpace(d)*(.72+s*.05),r*.66,depth-1)
 end end
end
for _,v in {V(-2,2,.3),V(.2,3.7,0),V(2.7,1.8,-.7)} do branch(V(0,-.35,0),v,.64,2) end
local plates=master("Apricot scroll coral")
for i=1,6 do
 local a=i*2.4 local p=V(math.cos(a)*1.85,i*.62-.3,math.sin(a)*1.85)
 local d=5-i*.36
 twig(plates,V(0,p.Y-.48,0),p,.5,rose)
 disc(plates,p,d,.46,rose,math.sin(a)*.19)
 disc(plates,p+V(0,.2,0),d+.18,.16,peach,math.sin(a)*.19)
 disc(plates,p+V(0,.3,0),d*.78,.13,rgb(186,61,83),math.sin(a)*.19)
end
twig(plates,V(0,-1,0),V(0,3.5,0),1.65,rose)
local weed=master("Jade ribbon garden")
for i=1,6 do
 local h=4+(i*7)%8 local a=i*2.4 local p=V(2*math.sin(a),-.8,2*math.cos(a))
 for j=1,3 do
 local q=p+V(math.sin(a+j)*1.4+.65,h/3,.4*math.cos(a+j))
 local cf=CFrame.lookAt((p+q)/2,q)*A(1.571,0,a*.4)
 put(weed,"Blade",V(1.06-j*.13,(p-q).Magnitude+.24,.22),cf,j==3 and mint or j==2 and jade or rgb(26,101,111))
 p=q
 end end
local sponge=master("Violet chimneys")
for i=1,5 do
 local a=i*2.4 local p=V(1.36*math.sin(a),-.6,1.36*math.cos(a))
 local t=p+V(p.X*.6,2.8+(i*5)%4,p.Z*.6) local u=(t-p).Unit
 twig(sponge,p,t,1.25,rgb(119,82,161))
 twig(sponge,t,t+u*.12,1.46,rgb(220,146,243))
 twig(sponge,t+u*.34,t+u*.41,.88,ink)
end
local arch=master("Eroded bridge")
for i=0,12 do
 local a=i*math.pi/12
 local p=V(14*math.cos(a),14*math.sin(a)-1,math.sin(3*a))
 local cf=CF(p)*A(0,0,a)
 put(arch,"Keystone",V(4.7+math.sin(i),4.65,6),cf,blue:Lerp(ink,.24+.18*math.cos(i)))
 put(arch,"Lip",V(1.2,4.5,6.3),cf*CF(2.38,0,0),blue:Lerp(jade,.33))
end
for _,x in {-14,14} do crag(arch,x,0,0,7,7,x,ink) end

archive.Parent=ss kit.Parent=ss reefs.Parent=o
for _,p in oldParts do archiveItem(p) end
floor.Parent=o.SeaFloorLowPoly

local rng=Random.new(7843)
local function rand(a,b) return rng:NextNumber(a,b) end
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly}
local function bed(x,z)
 local h=workspace:Raycast(V(x,0,z),V(0,-110,0),rp)
 return h and h.Position.Y
end
local n=0
local function stamp(g,src,x,z,scale,angle)
 local h=bed(x,z)
 if not h or h>-10 then return end
 local m=src:Clone()
 m:ScaleTo(scale)
 m:PivotTo(CF(x,h-.14,z)*A(0,angle,0))
 local c,d=m:GetBoundingBox()
 if c.Y+d.Y/2>-6 then m:ScaleTo(scale*(-h-6)/(c.Y+d.Y/2-h)) end
 m.Parent=g n+=1
 return m
end
local function bridge(g,x,z,scale)
 local best=100 local ang=0
 for i=0,11 do local a=i*math.pi/12 local dx,dz=14*scale*math.cos(a),14*scale*math.sin(a)
 local d=math.abs((bed(x+dx,z-dz) or 0)-(bed(x-dx,z+dz) or 0))
 if d<best then best=d ang=a end end
 local m=stamp(g,arch,x,z,scale,ang)
 if m then
 for _,s in {-1,1} do
 local v=m:GetPivot()*V(s*14*m:GetScale(),0,0)
 local h=bed(v.X,v.Z)
 if h and h<v.Y-1 then crag(m,v.X,(h+v.Y)/2,v.Z,7*m:GetScale(),v.Y-h+4,ang,ink) end
 end end
end
local pool={plates,weed,sponge,fan}
for i,s in sites do
 local g=node("Shelf_"..s[1].."_"..s[2],reefs)
 local face=s[4][1]
 local z=face[3]
 local dir=(face[1]-z)*.49
 local p=z+dir
 if i%3~=0 then bridge(g,z.X,z.Z,1.17+i%4*.19) end
 for j=1,5 do
 local a=rand(-.3,.3)+j*1.256+i
 local x,w=math.cos(a),math.sin(a)
 local r=({31,75,48,84,22})[j]
 local u,v=z.X+x*r,z.Z+w*r
 local k=rand(1.1,2.2)
 stamp(g,cliff,u,v,k,a)
 stamp(g,pool[1+(i+j)%4],u-x*6,v-w*6,k*.93,-a+1.57)
 stamp(g,pool[1+(i+j+2)%4],u-x*5-w*6,v-w*5+x*6,k*.64,-a+.7)
 end
end
local scenery=o.UnderwaterScenery
for _,g in scenery:GetChildren() do if g.Name:match("^Biomes") then
 for _,c in g:GetChildren() do
 local x,z=c.Name:match("^Cluster_([%-0-9]+)_([%-0-9]+)$")
 if x then
 x,z=tonumber(x),tonumber(z)
 local delta=1e5
 for _,s in sites do delta=math.min(delta,Vector2.new(x-s[1],z-s[2]).Magnitude) end
 local isArch=c:FindFirstChild("ArchPoly_1")
 local upgrade=c:FindFirstChild("PolyRockA") and (g.Name=="Biomes_LanternHarbor" or g.Name=="Biomes_SunnyIsland" or g.Name=="Biomes_Driftshore")
 if upgrade or isArch or delta<167 then
 local band=node(g.Name.."_"..c.Name,reefs)
 local rem={}
 for _,b in c:GetChildren() do if b:IsA("BasePart") then
 if b.Name:match("^ArchPoly") or (upgrade and b.Name:match("^Poly") or upgrade and b.Name:match("^Kelp") or upgrade and b.Name:match("^Coral")) then table.insert(rem,b) end
 end end
 if #rem>0 then
 local bin=node(g.Name.."_"..c.Name,archive)
 for _,b in rem do b.Parent=bin end
 end
 if delta<167 and #c:GetChildren()>0 then
 local by=math.huge local anchor
 for _,b in c:GetChildren() do if b:IsA("BasePart") and b.Position.Y-b.Size.Y/2<by then by=b.Position.Y-b.Size.Y/2 anchor=b.Position end end
 if anchor then local h=bed(anchor.X,anchor.Z) if h and by-h>2 then
 for _,b in c:GetChildren() do if b:IsA("BasePart") then b.Position+=V(0,h-by-.6,0) end end end end
 end
 if isArch and delta>40 then bridge(band,x,z,rand(.8,1.45)) end
 if upgrade then
 local a=rand(0,6.28) local k=rand(.64,1.48)
 local u,v=x+math.cos(a)*9,z+math.sin(a)*9
 stamp(band,cliff,u,v,k*.78,a)
 stamp(band,pool[rng:NextInteger(1,4)],u+5*k,v,k,a+.4)
 if rand(0,1)>.55 then stamp(band,weed,u-4*k,v-2,k*.71,a) end
 end
 end end end end end
local garden=node("RiftGardens",reefs)
for i,v in {{-963,-1011},{-931,-1020},{-961,-1042},{-924,-1057},{-938,-1072},{-962,-1095},{-942,-1106}} do
 stamp(garden,pool[1+i%4],v[1],v[2],1.22,i*.57)
 stamp(garden,pool[1+(i+1)%4],v[1]+3,v[2]-3,.78,i*.46)
end

history:SetWaypoint("Wild reef shelves")
end

do
local o=workspace.OuterWaters local mesh=o.SeaFloorLowPoly.WholeOceanMesh local old=o:FindFirstChild("Driftshore_DeepRift_Design") local V=Vector3.new local orig={} local function verts(p) local h=p.Size/2 local r=p.CFrame.RightVector.Y>0 and 1 or -1 local function a(y,z) return p.CFrame*V(h.X*r,h.Y*y,h.Z*z) end return {a(-1,-1),a(-1,1),a(1,1)} end

local ss=game:GetService("ServerStorage")
mesh=ss.ShelfArchive
local function node(n,p,c) local a=Instance.new(c or "Folder") a.Name=n a.Parent=p return a end
local archive=node("ShelfArchive",nil)
local floor=node("Escarpments",nil)
local sites={{1542,-3369,100}}
local function key(v) return math.round(v.X)..","..math.round(v.Z) end
local pairsByFoot={} local oldParts={} local stats={}
for _,p in mesh:GetDescendants() do if p:IsA("WedgePart") and p.Name=="Tri" then
 local a=verts(p) local k=key(a[2]).."|"..key(a[3])
 local q=pairsByFoot[k]
 if not q then pairsByFoot[k]={p,a} else
 assert((q[2][2]-a[2]).Magnitude<.1)
 for i,s in sites do local id=s[1]..","..s[2]
 local x,y,z=a[1],q[2][1],a[3]
 if key(x)==id then x,z=z,x elseif key(y)==id then y,z=z,y end
 if key(z)==id then
 stats[i]=(stats[i] or 0)+1
 table.insert(oldParts,p) table.insert(oldParts,q[1])
 s[4]=s[4] or {} table.insert(s[4],{x,y,z}) break
 end end
 end end end
local rgb=Color3.fromRGB
local function part(parent,kind,name,sz,cf,col,mat,solid)
 local p=Instance.new(kind) p.Name=name p.Anchored=true p.CanCollide=solid or false p.CanTouch=false p.CanQuery=solid or false p.CastShadow=false
 p.Material=mat or Enum.Material.Slate p.Color=col p.Size=sz p.CFrame=cf p.Parent=parent return p
end
local function tri(a,b,c,col)
 local ab,ac,bc=(a-b).Magnitude,(a-c).Magnitude,(b-c).Magnitude
 if ab>math.max(ac,bc) then a,c=c,a elseif ac>bc then a,b=b,a end
 local v=(c-b).Unit local foot=b+v*(a-b):Dot(v)
 local up=(a-foot).Unit
 for _,p in {b,c} do
  local back=(foot-p).Unit local right=up:Cross(back)
  assert((foot-p).Magnitude>.01)
  part(floor,"WedgePart","Cliff",V(2.6,(a-foot).Magnitude,(foot-p).Magnitude),CFrame.fromMatrix((a+p)/2-right*math.sign(right.Y)*1.3,right,up,back),col,Enum.Material.Slate,true)
 end
end

local function lift(v,h) return V(v.X,h,v.Z) end
for i,s in sites do
 local ring={} local counts={}
 for _,face in s[4] do
 local x,y,z=table.unpack(face)
 for _,v in {x,y} do
 local k=key(v) counts[k]=(counts[k] or 0)+1
 if not ring[k] then
 local a=math.atan2(v.Z-z.Z,v.X-z.X)
 local f=.49+.115*math.sin(a*2+i)+.056*math.sin(a*5-i)
 local w=.5+.5*math.cos(a+i*2)
 local h=math.min(-16,z.Y+4+6*math.sin(a*3+i))
 local lip=lift(z:Lerp(v,f),h-11*w)
 local ledge=lift(z:Lerp(v,f-.038-w*.056),math.max(-94,h-21-w*13))
 local foot=lift(z:Lerp(v,math.max(.13,f-.092-w*.21)),-s[3]+4+9*w)
 ring[k]={v,lip,ledge,foot}
 end end
 local l,r=ring[key(x)],ring[key(y)]
 local shades={rgb(124,151,150),rgb(53,84,103),rgb(39,63,87),rgb(61,94,109)}
 for j=1,3 do
 local a,b,c,d=l[j],r[j],l[j+1],r[j+1]
 tri(a,b,d,shades[j]) tri(a,c,d,shades[j]:Lerp(rgb(33,56,82),.18))
 end
 tri(l[4],r[4],lift(z,-s[3]),shades[4])
 end
 for _,n in counts do assert(n==2,"Incomplete site "..i) end
end
for _,p in floor:GetChildren() do local s=p.Size local dy,dz=.18,.18 p.Size=s+V(0,dy,dz) p.CFrame=p.CFrame*CFrame.new(0,dy/6,-dz/6) end for _,p in floor:GetChildren() do local s=p.Size local r=(s.Y+s.Z-math.sqrt(s.Y*s.Y+s.Z*s.Z))/2 local k=math.min(.04,.09/r) p.Size=s+V(0,k*s.Y,k*s.Z) p.CFrame=p.CFrame*CFrame.new(0,k*(s.Y/2-r),-k*(s.Z/2-r)) end
local function archiveItem(p)
 local bin=archive:FindFirstChild(p.Parent.Name) or node(p.Parent.Name,archive)
 p.Parent=bin
end
local old=o.SeaFloorLowPoly.Escarpments
local bin=node("OriginalDeepFacets",ss.ShelfArchive)
for _,p in old:GetChildren() do if math.abs(p.Position.X-1542)<280 and math.abs(p.Position.Z+3369)<275 then p.Parent=bin end end
for _,p in floor:GetChildren() do p.Parent=old end
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-140,0),rp) end local function y(x,z) return hit(x,z).Position.Y end
local reefs=o.WildReefs local kit=game.ServerStorage.ReefMasters
local sites={{-937,-225,84},{-451,-390,76},{-131,-230,59},{566,-1555,99},{-634,-1066,94},{-462,-1382,87},{515,-235,71},{-782,-549,90},{-308,-865,78},{-778,-2385,98},{1542,-3369,100},{1216,-2047,96}}
local rng=Random.new(27)
local function rand(a,b) return rng:NextNumber(a,b) end
local fixed=0
for i,s in sites do
 local center=V(s[1],0,s[2])
 reefs:SetAttribute("Cliff"..i,center)
 local g=reefs["Shelf_"..s[1].."_"..s[2]]
 for _,p in g:GetChildren() do
 local v=p:GetPivot().Position
 if p.Name~="Eroded bridge" and p.Name~="Split basalt" then
 local best=0 local b=v
 for j=1,15 do
 local a=j*2.4
 local x,z=v.X+math.cos(a)*9,v.Z+math.sin(a)*9
 local h=y(x,z)
 local d=math.abs(h-y(x+2,z))+math.abs(h-y(x,z+2))
 local rank=5-d-math.abs(h-v.Y)*.08
 for _,q in g:GetChildren() do if q.Name=="Split basalt" and (q:GetPivot().Position-V(x,h,z)).Magnitude<6*q:GetScale() then rank-=10 end end
 if rank>best and h<-24 then best=rank b=V(x,h-.36,z) end
 end
 if best>0 then p:PivotTo(p:GetPivot()+ (b-v)) fixed+=1 end
 end end
 for j=1,7 do
 local a=i+j*.75 local r=rand(45,63)
 local x,z=center.X+math.cos(a)*r,center.Z+math.sin(a)*r
 local h=y(x,z)
 if h<-32 then
 local m=kit["Split basalt"]:Clone()
 m:ScaleTo(math.min(rand(1.4,3.2),(-h-9)/11))
 m:PivotTo(CFrame.new(x,h-1,z)*CFrame.Angles(.2,a,.18))
 m.Parent=g
 end end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Reef faces")
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-105,0),rp) end local function y(x,z) return hit(x,z).Position.Y end
local kit=game.ServerStorage.ReefMasters local reefs=o.WildReefs
local C,A=CFrame.new,CFrame.Angles
local rng=Random.new(299)
local function polish(g)
 for _,p in g:GetDescendants() do
 if p:IsA("BasePart") then
 if p.Name=="Keystone" or p.Name=="Lip" then
 p.Size*=V(1,1.22,1.09)
 p.Material=Enum.Material.Slate
 elseif p.Name=="Basalt" then
 local c=p.CFrame local d=p.Size
 p.Material=Enum.Material.Slate
 p.Size=d*V(.91,.75,.97)
 p.CFrame=c*C(0,-d.Y*.12,0)
 for i=-1,1,2 do
 local a=Instance.new("WedgePart") a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false a.CastShadow=false
 a.Material=Enum.Material.Slate a.Color=p.Color:Lerp(Color3.fromRGB(64,103,107),i==1 and .28 or .58)
 a.Size=d*V(.94,.77,.62)
 a.CFrame=c*C(0,d.Y*.105,i*d.Z*.20)*A(0,i==1 and math.pi or 0,.09)
 a.Name="Fracture" a.Parent=p.Parent
 end
 elseif p.Name=="Crown" then
 p.Material=Enum.Material.Slate p.CFrame=p.CFrame*C(0,-p.Size.Y*.68,0)*A(.2,.22,.18)
 p.Size*=V(.72,1,.7)
 elseif p.Name=="Split face" then p.Material=Enum.Material.Slate
 end end end
end
polish(kit) polish(reefs)
for _,g in reefs:GetChildren() do if g.Name:match("^Shelf_") then
 local arch=g:FindFirstChild("Eroded bridge")
 if arch then
 local cf=arch:GetPivot() local s=arch:GetScale()
 for i,v in {{-9,13,0,.79,"Sunset sea fan"},{-5,15,0,.67,"Jade ribbon garden"},{7,14,0,.72,"Apricot scroll coral"},{10,11,2,.56,"Violet chimneys"},{-12,8,3,.58,"Apricot scroll coral"}} do
 local a=kit[v[5]]:Clone() a:ScaleTo(v[4]*s) a:PivotTo(cf*C(V(v[1],v[2],v[3])*s)*A(0,.26*i,0)) a.Parent=g
 end
 local core=arch:FindFirstChild("Keystone")
 local light=Instance.new("PointLight") light.Color=Color3.fromRGB(80,235,226) light.Range=32 light.Brightness=1.7 light.Shadows=false
 local attach=Instance.new("Attachment") attach.Parent=core attach.WorldPosition=cf*V(0,s*10,2) light.Parent=attach
 end end end
end

do
local reefs=workspace.OuterWaters.WildReefs
for _,g in reefs:GetChildren() do for _,m in g:GetChildren() do
 if m:IsA("Model") then
 local c,d=m:GetBoundingBox()
 if c.Y+d.Y/2>-6.5 then m:PivotTo(m:GetPivot()-Vector3.new(0,c.Y+d.Y/2+6.5,0)) end
 end end end
game:GetService("ChangeHistoryService"):SetWaypoint("Reef crowns")
end
```
