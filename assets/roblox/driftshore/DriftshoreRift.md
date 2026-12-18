# Driftshore Rift

## Play the route

In Play Solo, steer to **Set Course → Rift Gate** at X −947, Z −1006. Jump forward out of the boat. Hold C to descend and Space to rise. Pass the broken arch, follow the lantern coral past the ribs and look for a golden glow beyond the bend. The deepest floor is about 65 studs below sea level. There is open water overhead for the whole route.

Swim within 12 studs of the Tide Pearl at (−949, −57, −1093). A living swimmer can call a public Shimmering School directly above the shell. Rise into the rings and cast. The school lasts 90 seconds under the existing hotspot rules. The pearl rests for five minutes from activation, shared by everyone on that server. Occupied hotspot slots can queue a dive for up to two minutes. No guaranteed rarity or direct coin grant is attached to a dive.

## What the terrain teaches

- A broad shelf at the entry leaves room to orient the camera. The channel shifts sideways as it descends, so the ribs and the far ridge appear in sequence.
- The blue coral marks the descent. Gold appears at occasional forks and at the destination. The pearl starts as a faint glow and the shell comes into focus as the camera closes from 78 to 46 studs.
- The weather, daylight and depth determine visibility. The camera fades the two intersecting haze sheets locally. Only the floor participates in collision. Props, the arch and the ribs leave the swimmer free to move.
- To inspect the reduced effects in Studio, set the **ReducedEffects** boolean attribute on **Workspace.OuterWaters.DriftshoreRift** to true during a playtest. Clear it afterwards. Frame time and low manual graphics settings also reduce effects automatically.

## Recovery for an earlier place file

The current Studio session already contains this build. Use the following only if the place reopens with its original eight floor wedges and **without** the rift. Keep a separate copy of the existing place first. Sync the project scripts with Argon or Rojo and run the following block once in the Studio Command Bar in **Edit** mode. The builder checks for the expected wedge junction and stops on an already installed rift. It uses fixed seeds to preserve the route. The old prototype, if present, and the displaced wedges move to **ServerStorage.RiftBackup**.

Check for 256 wedges in **Workspace.OuterWaters.SeaFloorLowPoly.RiftFloor** and the separate **Workspace.OuterWaters.DriftshoreRift** model. Confirm **DriftshoreRiftEnabled** is true on Workspace. Play Solo and check the waypoint, dive, school and ascent. In Edit mode, use Undo immediately after building to roll back. For manual recovery, move each set of four original wedges from the backup into its matching **WholeOceanMesh** patch (Patch_0_16 or Patch_0_20), move both new models to ServerStorage and clear the Workspace attribute. The archived prototype can remain in storage.

The build uses native Studio geometry. Game behavior comes from the synced BoatConfig, BoatUiController, OceanWaveVisualController and FishSpawnerService modules.

```luau
--!strict
assert(game:GetService("RunService"):IsEdit(), "Run in Edit mode")
assert(not workspace.OuterWaters.SeaFloorLowPoly:FindFirstChild("RiftFloor"), "Rift already installed")
local history=game:GetService("ChangeHistoryService")
history:SetWaypoint("Before Driftshore Rift")
do
local o=workspace.OuterWaters local mesh=o.SeaFloorLowPoly.WholeOceanMesh local old=o:FindFirstChild("Driftshore_DeepRift_Design") local V=Vector3.new local orig={} local function verts(p) local h=p.Size/2 local r=p.CFrame.RightVector.Y>0 and 1 or -1 local function a(y,z) return p.CFrame*V(h.X*r,h.Y*y,h.Z*z) end return {a(-1,-1),a(-1,1),a(1,1)} end
for _,p in mesh:GetDescendants() do if p:IsA("WedgePart") and math.abs(p.Position.X+940)<255 and math.abs(p.Position.Z+1060)<255 then table.insert(orig,p) end end
local ss=game:GetService("ServerStorage")
assert(not o:FindFirstChild("DriftshoreRift") and not ss:FindFirstChild("RiftBackup"))
local targets={} local outer={}
for _,p in orig do
 local a=verts(p)
 if (a[3]-V(-958.79,-29.04,-1036.79)).Magnitude<.1 then
  table.insert(targets,p)
  local v=a[1]
  outer[if v.Z<-1150 then 1 elseif v.X>-850 then 2 elseif v.Z>-950 then 3 else 4]=v
 end
end
assert(#targets==8 and #outer==4)
local function folder(class,name,parent)
 local m=Instance.new(class) m.Name=name m.Parent=parent return m
end
local m=folder("Model","DriftshoreRift",nil)
m.WorldPivot=CFrame.new(-947,-39,-1051)
local floor=folder("Model","RiftFloor",nil)
floor.WorldPivot=m.WorldPivot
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
  part(floor,"WedgePart","RiftFacet",V(2.6,(a-foot).Magnitude,(foot-p).Magnitude),CFrame.fromMatrix((a+p)/2-right*math.sign(right.Y)*1.3,right,up,back),col,Enum.Material.Slate,true)
 end
end
local rows={
 {-1128,-944,{-30,-30,-31,-32,-32,-30,-30}},
 {-1111,-943,{-29,-23,-43,-57,-46,-25,-30}},
 {-1094,-949,{-30,-24,-58,-65,-60,-20,-30}},
 {-1077,-953,{-29,-19,-52,-61,-57,-25,-31}},
 {-1053,-934,{-29,-22,-44,-51,-42,-18,-30}},
 {-1033,-939,{-29,-16,-38,-46,-40,-24,-31}},
 {-1012,-955,{-29,-23,-33,-38,-35,-19,-30}},
 {-994,-946,{-29,-21,-25,-29,-26,-24,-30}},
 {-974,-946,{-29,-29,-28,-28,-29,-30,-30}}}
local grid={} local rng=Random.new(241)
local rim=rgb(82,104,115)
for j,row in rows do
 local z,x,h=row[1],row[2],row[3] local g={} grid[j]=g
 for i,px in {-1010,x-35,x-16,x,x+15,x+34,-888} do
  local interior=i>1 and i<7 and j>1 and j<#rows
  g[i]=V(px+(interior and rng:NextNumber(-3,3) or 0),h[i],z+(interior and rng:NextNumber(-4,4) or 0))
 end
end
local n,e,s,w=table.unpack(outer)
tri(w,n,grid[1][1],rim) tri(n,e,grid[1][7],rim) tri(e,s,grid[9][7],rim) tri(s,w,grid[9][1],rim)
for j=1,8 do
 tri(w,grid[j][1],grid[j+1][1],rim) tri(e,grid[j][7],grid[j+1][7],rim)
 for i=1,6 do
  if j==1 then tri(n,grid[1][i],grid[1][i+1],rim) tri(s,grid[9][i],grid[9][i+1],rim) end
  local a,b,c,d=grid[j][i],grid[j][i+1],grid[j+1][i],grid[j+1][i+1]
  local col=if i==2 or i==5 then rgb(47,69,89) elseif i==3 or i==4 then rgb(110,136,145):Lerp(rgb(52,73,110),math.clamp((-a.Y-30)/32,0,1)) else rim
  if (a-d).Magnitude<(b-c).Magnitude then tri(a,b,d,col) tri(a,c,d,col) else tri(a,b,c,col) tri(b,c,d,col) end
 end
end
local backup=folder("Folder","RiftBackup",ss)
for _,p in targets do
 local bin=backup:FindFirstChild(p.Parent.Name) or folder("Folder",p.Parent.Name,backup)
 p.Parent=bin
end
if old then old.Parent=backup end
floor.Parent=o.SeaFloorLowPoly m.Parent=o
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-105,0),rp) end local function y(x,z) return hit(x,z).Position.Y end for _,p in floor:GetChildren() do local s=p.Size local dy,dz=.18,.18 p.Size=s+V(0,dy,dz) p.CFrame=p.CFrame*CFrame.new(0,dy/6,-dz/6) end for _,p in floor:GetChildren() do local s=p.Size local r=(s.Y+s.Z-math.sqrt(s.Y*s.Y+s.Z*s.Z))/2 local k=math.min(.04,.09/r) p.Size=s+V(0,k*s.Y,k*s.Z) p.CFrame=p.CFrame*CFrame.new(0,k*(s.Y/2-r),-k*(s.Z/2-r)) end
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-105,0),rp) end local function y(x,z) return hit(x,z).Position.Y end local function folder(class,name,parent)
 local m=Instance.new(class) m.Name=name m.Parent=parent return m
end
local rgb=Color3.fromRGB
local function part(parent,kind,name,sz,cf,col,mat,solid)
 local p=Instance.new(kind) p.Name=name p.Anchored=true p.CanCollide=solid or false p.CanTouch=false p.CanQuery=solid or false p.CastShadow=false
 p.Material=mat or Enum.Material.Slate p.Color=col p.Size=sz p.CFrame=cf p.Parent=parent return p
end

local cf,ang=CFrame.new,CFrame.Angles
local rng=Random.new(19)
local function rand(a,b) return rng:NextNumber(a,b) end
local teal,cyan,amber=rgb(35,202,183),rgb(113,253,240),rgb(255,178,76)
local stone,basalt,moss=rgb(59,83,102),rgb(39,56,79),rgb(44,109,108)
local glow=Enum.Material.Neon
local gate=folder("Model","RiftGate",m)
local ridge=folder("Model","SunkenRidge",m)
local reef=folder("Model","LanternCoral",m)
local shrine=folder("Model","PearlSanctuary",m)
local function rod(parent,label,a,b,r,col,mat,wide)
 local p=part(parent,"Part",label,V(r,(a-b).Magnitude,wide or r),CFrame.lookAt((a+b)/2,b)*ang(math.pi/2,0,0),col,mat or Enum.Material.SmoothPlastic)
 return p
end
local function ball(parent,label,pos,sz,col,mat)
 local p=part(parent,"Part",label,sz,cf(pos),col,mat) p.Shape=Enum.PartType.Ball return p
end
local function light(p,color,range,power)
 local l=folder("PointLight","SoftGlow",p) l.Color=color l.Range=range l.Brightness=power l.Shadows=false
end
local function rock(parent,x,z,r,h,lean)
 local pos=V(x,y(x,z)-h*.35,z) local a=rand(0,6)
 local axis=cf(pos)*ang(0,a,0)
 for i=1,3 do
 local t=axis*ang(0,i*2.094,0)
 local p=part(parent,"WedgePart","Basalt",V(r*1.42,h*1.35,r*1.42),t*cf(0,h*.52,-r*.32)*ang(0,0,lean or .1),if i==2 then stone else basalt)
 end
end
local function fan(pos,size,rot,c)
 local base=cf(pos)*ang(0,rot,0)
 local function at(x,h,z) return base*V(x*size,h*size,z*size) end
 local stem=at(0,1.5,0)
 rod(reef,"Stem",at(0,-.55,0),stem,.36*size,moss)
 for i=-1,1 do
 local elbow=at(i*1.1,2.2-math.abs(i)*.45,i*.22)
 local tip=at(i*1.35,rand(2.8,3.9)-math.abs(i)*.6,i*.28)
 rod(reef,"Branch",stem,elbow,.23*size,c)
 rod(reef,"Branch",elbow,tip,.18*size,c)
 ball(reef,"Polyp",tip,V(.44,.68,.44)*size,c,glow)
 end
end
local function vent(pos)
 local p=ball(reef,"Vent",pos,V(1,.6,1),teal,glow)
 local b=folder("ParticleEmitter","Bubbles",p)
 b.Texture="rbxasset://textures/particles/sparkles_main.dds" b.Rate=3 b.Speed=NumberRange.new(1.4,2.7) b.Lifetime=NumberRange.new(3,5) b.Size=NumberSequence.new(.23,.05) b.Transparency=NumberSequence.new(.22,1) b.LightEmission=.75 b.Color=ColorSequence.new(cyan) b.SpreadAngle=Vector2.new(14,14)
end
for _,v in {{-982,-1034,6,9},{-974,-1039,4,11},{-985,-1045,6,5},{-914,-1058,6,8},{-919,-1062,4,12},{-918,-1069,5,7},{-971,-1098,5,11},{-975,-1103,6,8},{-934,-1111,6,13},{-927,-1108,4,10},{-933,-1118,4,6},{-962,-1081,4,6}} do rock(ridge,table.unpack(v)) end
for _,sign in {-1,1} do
 local x=-947+sign*19 local z=-1006
 local h=y(x,z)
 rock(gate,x,z,8,-13-h)
 local pts={V(x,h-3,z),V(x-sign*2,-18,z),V(x-sign*7,-12,z-1),V(-947+sign*(sign==1 and 5 or 2),-10,z-2)}
 for i=1,3 do
 local a,b=pts[i],pts[i+1] local u=(b-a).Unit
 rod(gate,"Broken arch",a-u*.65,b+u*.65,7-i,a.Y<-20 and basalt or stone,Enum.Material.Slate,9-i)
 rod(gate,"Weathered rim",a+V(0,1.2,1),b+V(0,1.2,1),6-i,moss,Enum.Material.Slate,7-i)
 end
 local tip=pts[4]+V(0,-1,2.4)
 for i=0,2 do local a=tip+V(sign*i*1.1,0,0) rod(gate,"Pendant",a,a-V(0,2+i*.7,0),.32,teal,glow) end
 fan(V(x,h+.3,z+5),1.4,.2,amber)
end
for i,v in {{-969,-1000},{-933,-1012},{-925,-1025},{-958,-1037},{-953,-1050},{-924,-1060},{-932,-1074},{-968,-1085},{-936,-1099},{-961,-1104},{-947,-1110}} do
 local x,z=v[1],v[2] local p=V(x,y(x,z),z)
 fan(p,rand(.85,1.52),rand(-.8,.8),i%3==1 and amber or teal)
 if i%2==0 then vent(p+V(0,.4,0)) end
 for k=1,3 do
 local u,w=x+rand(-3,3),z+rand(-2,2)
 local b=V(u,y(u,w)-.4,w)
 local top=b+V(rand(-.9,.9),rand(1,3),rand(-.7,.7))
 rod(reef,"Stalk",b,top,.32,moss)
 local cap=ball(reef,"Plate",top,V(2.4,.42,1.8),if i%2==0 then rgb(185,82,104) else rgb(78,154,137),Enum.Material.SmoothPlastic)
 end
end

local center=V(-949,-57,-1093)
local pearl=ball(m,"TidePearl",center,V(3.6,3.6,3.6),rgb(255,209,129),glow)
light(pearl,amber,22,2.4)
local base=center-V(0,6,0)
for i=0,10 do
 local a=i*math.pi*2/11 local dir=V(math.cos(a),0,math.sin(a))
 local tip=base+dir*5+V(0,3-dir.Z*2,0)
 rod(shrine,"Shell flute",base-V(0,1,0),tip,1.9,rgb(109,98,141),Enum.Material.Marble,1.5)
 ball(shrine,"Lip",tip,V(.63,.63,.63),cyan,glow)
end
for i=0,13 do
 local function arc(k) return center+V(8*math.cos(k*math.pi/9),8*math.sin(k*math.pi/9),-4) end
 local a,b=arc(i-2),arc(i-1)
 rod(shrine,"Tide dial",a,b,1.55,stone,Enum.Material.Slate,2.2)
 rod(shrine,"Inlay",a+V(0,0,1.15),b+V(0,0,1.15),.2,teal,glow)
end
local function hint(p,title,message,range)
 local gui=folder("BillboardGui","Discovery",p)
 gui.Size=UDim2.fromOffset(260,55) gui.StudsOffsetWorldSpace=V(0,4,0) gui.MaxDistance=range gui.LightInfluence=0 gui.AlwaysOnTop=false
 for i,str in {title,message} do
 local t=folder("TextLabel",i==1 and "Title" or "Hint",gui)
 t.BackgroundTransparency=1 t.Size=UDim2.fromScale(1,.5) t.Position=UDim2.fromScale(0,(i-1)*.5) t.Text=str t.TextSize=i==1 and 18 or 14 t.Font=Enum.Font.GothamBold t.TextColor3=i==1 and rgb(255,221,143) or rgb(197,255,250) t.TextStrokeTransparency=.26
 end end
hint(pearl,"TIDE PEARL","Swim close to call a school",34)
local mark=ball(gate,"Beacon",V(-947,-9,-1006),V(1.3,1.3,1.3),cyan,glow)
hint(mark,"DRIFTSHORE  /  RIFT GATE","Dive • Follow the lantern coral",115)
light(mark,teal,21,1.8)
for _,v in {{-948,-33,-1025},{-933,-42,-1054},{-953,-52,-1079}} do
 local p=ball(reef,"Lure",V(v[1],v[2],v[3]),V(.65,.65,.65),cyan,glow)
 light(p,teal,22,2)
end
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-105,0),rp) end local function y(x,z) return hit(x,z).Position.Y end
m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
local effects=Instance.new("Folder") effects.Name="Sunbeams" effects.Parent=m
local marker=m.RiftGate.Beacon
local function attachment(pos)
 local a=Instance.new("Attachment") a.Position=pos-marker.Position a.Parent=marker return a
end
local function shaft(a,b,width,alpha,kind)
 local beam=Instance.new("Beam") beam.Name=kind beam.Attachment0=attachment(a) beam.Attachment1=attachment(b)
 beam.FaceCamera=true beam.Width0=width beam.Width1=width*1.7 beam.LightEmission=.8 beam.Color=ColorSequence.new(Color3.fromRGB(147,245,246))
 beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.34,alpha),NumberSequenceKeypoint.new(1,1)}) beam.Enabled=false beam.Parent=effects
end
for i,x in {-971,-968,-962,-943,-924,-919} do
 local z=-1000-i*2
 shaft(V(x,-3,z),V(x+9,-31,z-6),i%2==0 and 1.7 or 4,.885,"Ray")
end
for i=1,8 do
 local x,z=-970+i*5,-993+math.sin(i)*2
 local a=V(x,y(x,z)+.28,z)
 local b=V(x+4,y(x+4,z-3)+.28,z-3)
 shaft(a,b,.34,.42,"Shimmer")
end
local gauge=marker.Discovery:Clone() gauge.Name="SurfaceCall" gauge.MaxDistance=78 gauge.AlwaysOnTop=true gauge.Enabled=false gauge.Title.Text="TIDE PEARL" gauge.StudsOffsetWorldSpace=V(0,6,0) gauge.Parent=m.TidePearl
for _,p in m:GetDescendants() do if p:IsA("ParticleEmitter") then p.Enabled=false end end
marker.Discovery.AlwaysOnTop=true
local motes=Instance.new("ParticleEmitter") motes.Name="Plankton" motes.Texture="rbxasset://textures/particles/sparkles_main.dds" motes.Rate=5 motes.Lifetime=NumberRange.new(4,6) motes.Speed=NumberRange.new(1,3) motes.SpreadAngle=Vector2.new(180,180) motes.LightEmission=.85 motes.Size=NumberSequence.new(.15,.04) motes.Transparency=NumberSequence.new(.32,1) motes.Color=ColorSequence.new(Color3.fromRGB(150,243,247)) motes.Enabled=false motes.Parent=m.TidePearl
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-105,0),rp) end local function y(x,z) return hit(x,z).Position.Y end
local mark=m.RiftGate.Beacon:Clone()
mark:ClearAllChildren()
mark.Name="SchoolMarker"
mark.Transparency=1
mark.Position=V(-949,-7,-1093)
mark.Parent=m
m.TidePearl.SurfaceCall.Parent=mark
mark.SurfaceCall.StudsOffsetWorldSpace=V(0,12,0)
workspace:SetAttribute("DriftshoreRiftEnabled",true)
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-105,0),rp) end local function y(x,z) return hit(x,z).Position.Y end
local gate=m.RiftGate.Beacon.Discovery
gate.MaxDistance=70
gate.AlwaysOnTop=false
gate.StudsOffsetWorldSpace=V(0,13,0)
gate.Hint.Text="Dive beneath the arch • Follow the lights"
local pearl=m.TidePearl.Discovery
local call=m.SchoolMarker.SurfaceCall
call.AlwaysOnTop=false
for _,gui in {gate,pearl,call} do
 gui.Brightness=4
 gui.Size=UDim2.fromOffset(300,52)
 gui.Hint.TextStrokeTransparency=0.08
 gui.Title.TextStrokeTransparency=0.08
end
end

do
local V=Vector3.new local o=workspace.OuterWaters local m=o.DriftshoreRift local floor=o.SeaFloorLowPoly.RiftFloor local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={o.SeaFloorLowPoly} local function hit(x,z) return workspace:Raycast(V(x,0,z),V(0,-105,0),rp) end local function y(x,z) return hit(x,z).Position.Y end local function folder(class,name,parent)
 local m=Instance.new(class) m.Name=name m.Parent=parent return m
end
local rgb=Color3.fromRGB
local function part(parent,kind,name,sz,cf,col,mat,solid)
 local p=Instance.new(kind) p.Name=name p.Anchored=true p.CanCollide=solid or false p.CanTouch=false p.CanQuery=solid or false p.CastShadow=false
 p.Material=mat or Enum.Material.Slate p.Color=col p.Size=sz p.CFrame=cf p.Parent=parent return p
end

local cf,ang=CFrame.new,CFrame.Angles
local rng=Random.new(19)
local function rand(a,b) return rng:NextNumber(a,b) end
local teal,cyan,amber=rgb(35,202,183),rgb(113,253,240),rgb(255,178,76)
local stone,basalt,moss=rgb(59,83,102),rgb(39,56,79),rgb(44,109,108)
local glow=Enum.Material.Neon
local function rod(parent,label,a,b,r,col,mat,wide)
 local p=part(parent,"Part",label,V(r,(a-b).Magnitude,wide or r),CFrame.lookAt((a+b)/2,b)*ang(math.pi/2,0,0),col,mat or Enum.Material.SmoothPlastic)
 return p
end
local function ball(parent,label,pos,sz,col,mat)
 local p=part(parent,"Part",label,sz,cf(pos),col,mat) p.Shape=Enum.PartType.Ball return p
end

local bones=folder("Model","LeviathanRibs",m)
local chalk=rgb(161,158,133)
local last
for i,v in {{-956,-1037,7,6},{-957,-1042,10,9},{-957,-1047,12,10},{-959,-1053,14,12},{-961,-1059,11,10},{-965,-1064,8,8},{-968,-1068,5,5}} do
 local x,z,h,w=table.unpack(v)
 local b=V(x,y(x,z)-.8,z)
 local spine=b+V(0,1,0)
 if last then rod(bones,"Spine",last,spine,1.7,rgb(108,121,112),Enum.Material.Limestone) end
 last=spine
 local a=b+V(2,h*.5,1)
 local c=b+V(w*.64,h*.94,1.6)
 local d=b+V(w,h,2.4)
 local e=d+V(2,-2.2,1)
 local old=b
 for j,p in {a,c,d,e} do
  if (i==2 or i==6) and j>2 then break end
  local u=(p-old).Unit
  rod(bones,"Rib",old-u*.22,p+u*.22,1.57-j*.28,chalk:Lerp(stone,(4-j)*.16),Enum.Material.Limestone,1.9-j*.28)
  old=p
 end
end
for _,v in {{-969,-1007},{-927,-1012},{-955,-1037},{-953,-1046},{-923,-1069},{-958,-1089},{-938,-1102}} do
 for i=1,4 do
  local x,z=v[1]+rand(-1.6,1.6),v[2]+rand(-1.7,1.7)
  local h=rand(2.2,6.2)
  local p=V(x,y(x,z)-.55,z)
  local tip=p+V(rand(-2.8,1.5),h,rand(-1.8,1))
  local k=rod(m.LanternCoral,"Kelp",p,tip,.16,moss:Lerp(rgb(66,166,128),rand(0,1)),Enum.Material.SmoothPlastic,.8)
  k.CFrame=k.CFrame*ang(0,rand(-1.3,1.3),0)
 end
end
end
history:SetWaypoint("Built Driftshore Rift")
```
