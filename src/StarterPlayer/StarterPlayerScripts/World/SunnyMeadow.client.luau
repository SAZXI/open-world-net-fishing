--!strict
-- Client-only meadow with pre-sampled terrain and three distance levels.
local ContentProvider=game:GetService("ContentProvider")
local AssetService=game:GetService("AssetService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Quality=require(script.Parent:WaitForChild("AmbientQuality"))
local Samples=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SunnyMeadowSamples"))
local candidate=ReplicatedStorage:FindFirstChild("SunnyMeadowGrassTemplate")
local template:MeshPart?=if candidate and candidate:IsA("MeshPart") then candidate else nil
local ownedTemplate:MeshPart?=nil

type Cell={level:number,ix:number,iz:number,y:number,nx:number,nz:number,x:number,z:number}
type Desired={cell:Cell,alpha:number,distance:number}
type Tile={part:MeshPart,alpha:number}
local levels={1,2,4}
local maps:{[number]:{[number]:Cell}}={}
local ORIGIN_X=-210
local ORIGIN_Z=-710
local STEP=7.4
local folder=Instance.new("Folder")
folder.Name="SunnyMeadowClient"
folder.Parent=workspace
local active:{[string]:Tile}={}
local pool:{MeshPart}={}
local connections:{RBXScriptConnection}={}
local stopped=false

for _,level in levels do
 local map:{[number]:Cell}={}
 local data=Samples[level]
 local step=STEP*level
 for i=1,#data,5 do
  local ix,iz=data[i],data[i+1]
  map[iz*256+ix]={level=level,ix=ix,iz=iz,y=data[i+2]/20,
   nx=data[i+3]/1000,nz=data[i+4]/1000,
   x=ORIGIN_X+ix*step+(iz%2)*step/2,z=ORIGIN_Z+iz*step}
 end
 maps[level]=map
end
-- Begin fetching the shared mesh as soon as the client script starts.
task.spawn(function()
 if not template then
  local ok,result=pcall(function()
   return AssetService:CreateMeshPartAsync(Content.fromAssetId(6461638283))
  end)
  if not ok or not result then
   warn("Sunny meadow mesh creation failed: "..tostring(result))
   return
  end
  if stopped then result:Destroy();return end
  ownedTemplate=result
  template=result
 end
 local source=template
 if not source then return end
 local ok,err=pcall(function() ContentProvider:PreloadAsync({source}) end)
 if not ok then warn("Sunny meadow preload failed: "..tostring(err)) end
end)

local function smooth(a:number,b:number,x:number):number
 local t=math.clamp((x-a)/(b-a),0,1)
 return t*t*(3-2*t)
end
local function covered(level:number,x:number,z:number):boolean
 local step=STEP*level
 local iz=math.floor((z-ORIGIN_Z)/step+0.5)
 local ix=math.floor((x-ORIGIN_X-(iz%2)*step/2)/step+0.5)
 if ix<0 or ix>255 or iz<0 then return false end
 local cell=maps[level][iz*256+ix]
 if not cell then return false end
 local reach=4.25*level*0.86
 return math.abs(cell.x-x)<reach and math.abs(cell.z-z)<reach
end
local function frame(cell:Cell):(CFrame,Vector3,Color3)
 local up=Vector3.new(cell.nx,math.sqrt(math.max(0.01,1-cell.nx^2-cell.nz^2)),cell.nz).Unit
 local hash=math.abs((cell.ix*73+cell.iz*151+cell.ix*cell.iz*7)%17)
 local yaw=(hash%4)*math.pi/2
 local right=Vector3.new(math.cos(yaw),0,math.sin(yaw))
 right=(right-up*right:Dot(up)).Unit
 local back=right:Cross(up).Unit
 local height=0.82+(hash%5)*0.055
 local width=8.5*cell.level
 local cf=CFrame.fromMatrix(Vector3.new(cell.x,cell.y,cell.z)+up*(height/2-0.15),right,up,back)
 return cf,Vector3.new(width,height,width),Color3.fromRGB(101+hash%6,135+hash%7,49+hash%5)
end
local function acquire():MeshPart
 local p=table.remove(pool)
 if p then return p end
 local source=template
 assert(source,"Sunny meadow template is unavailable")
 local clone=source:Clone()
 clone.Name="MeadowPatch"
 clone.Anchored=true;clone.CanCollide=false;clone.CanTouch=false;clone.CanQuery=false;clone.CastShadow=false
 return clone
end
local function release(key:string)
 local tile=active[key]
 if not tile then return end
 active[key]=nil
 tile.part.Parent=nil
 if #pool<700 then table.insert(pool,tile.part) else tile.part:Destroy() end
end
local lastCenter:Vector3?=nil
local lastQuality=""
local elapsed=0.12
local wanted:{[string]:Desired}={}
local pending:{{key:string,entry:Desired}}={}
local function rebuild(pos:Vector3,quality:string)
 local near=if quality=="High" then 70 elseif quality=="Medium" then 60 else 48
 local mid=if quality=="High" then 140 elseif quality=="Medium" then 115 else 90
 local far=if quality=="High" then 220 elseif quality=="Medium" then 180 else 140
 local caps=if quality=="High" then {260,150,85} elseif quality=="Medium" then {180,110,60} else {110,70,40}
 local nextWanted:{[string]:Desired}={}
 for tier,level in levels do
  local candidates:{{key:string,entry:Desired}}={}
  local step=STEP*level
  local minD=if level==1 then 0 elseif level==2 then near-15 else mid-28
  local maxD=if level==1 then mid+12 elseif level==2 then far else far
  local minI=math.max(0,math.floor((pos.X-maxD-ORIGIN_X)/step)-1)
  local maxI=math.min(255,math.ceil((pos.X+maxD-ORIGIN_X)/step))
  local minJ=math.max(0,math.floor((pos.Z-maxD-ORIGIN_Z)/step))
  local maxJ=math.ceil((pos.Z+maxD-ORIGIN_Z)/step)
  for iz=minJ,maxJ do for ix=minI,maxI do
   local cell=maps[level][iz*256+ix]
   if not cell then continue end
   local d=Vector2.new(cell.x-pos.X,cell.z-pos.Z).Magnitude
   if d<minD or d>maxD then continue end
   local alpha=1
   if level==1 then
    alpha=if covered(2,cell.x,cell.z) then 1-smooth(near-12,near+8,d)
     else 1-smooth(mid-12,mid+12,d)
   elseif level==2 then
    alpha=if covered(1,cell.x,cell.z) then smooth(near-15,near+8,d) else 1
    alpha*=if covered(4,cell.x,cell.z) then 1-smooth(mid-28,mid+10,d)
     else 1-smooth(far-32,far,d)
   else
    alpha=smooth(mid-28,mid+10,d)*(1-smooth(far-32,far,d))
   end
   if alpha<0.025 then continue end
   local key=level..":"..ix..":"..iz
   table.insert(candidates,{key=key,entry={cell=cell,alpha=alpha,distance=d}})
  end end
  table.sort(candidates,function(a,b) return a.entry.distance<b.entry.distance end)
  local limit=math.min(caps[tier],#candidates)
  local cut=if #candidates>limit then candidates[limit].entry.distance else math.huge
  for i=1,limit do
   local item=candidates[i]
   if cut<math.huge then item.entry.alpha*=1-smooth(cut-14,cut+0.1,item.entry.distance) end
   if item.entry.alpha>=0.025 then nextWanted[item.key]=item.entry end
  end
 end
 wanted=nextWanted
 table.clear(pending)
 for key,tile in active do
  local entry=wanted[key]
  if not entry then release(key)
  else tile.alpha=entry.alpha;tile.part.LocalTransparencyModifier=1-entry.alpha end
 end
 for key,entry in wanted do
  if not active[key] then table.insert(pending,{key=key,entry=entry}) end
 end
 -- Fill the player's immediate surroundings first.
 table.sort(pending,function(a,b) return a.entry.distance>b.entry.distance end)
end
table.insert(connections,RunService.Heartbeat:Connect(function(dt)
 if stopped or not template then return end
 local camera=workspace.CurrentCamera
 if not camera then return end
 local pos=camera.CFrame.Position
 elapsed+=dt
 if elapsed>=0.12 then
  elapsed=0
  local quality=Quality.GetLevel()
  local outside=pos.X< -455 or pos.X>1205 or pos.Z< -955 or pos.Z>55 or pos.Y>120 or pos.Y< -30
  if outside then
   if lastCenter then
    for key in active do release(key) end
    table.clear(wanted);table.clear(pending);lastCenter=nil
   end
   return
  end
  if not lastCenter or (pos-lastCenter).Magnitude>3 or quality~=lastQuality then
   lastCenter=pos;lastQuality=quality
   debug.profilebegin("Fishnett/SunnyMeadowLayout")
   rebuild(pos,quality)
   debug.profileend()
  end
 end
 debug.profilebegin("Fishnett/SunnyMeadowFill")
 local deadline=os.clock()+0.004
 local made=0
 while #pending>0 and made<100 and os.clock()<deadline do
  local item=table.remove(pending)
  local entry=wanted[item.key]
  if not entry or active[item.key] then continue end
  local p=acquire()
  local cf,size,color=frame(entry.cell)
  p.Size=size;p.CFrame=cf;p.Color=color;p.LocalTransparencyModifier=1-entry.alpha
  p.Parent=folder
  active[item.key]={part=p,alpha=entry.alpha}
  made+=1
 end
 debug.profileend()
end))
script.Destroying:Connect(function()
 stopped=true
 for _,c in connections do c:Disconnect() end
 for _,p in pool do p:Destroy() end
 folder:Destroy()
 if ownedTemplate then ownedTemplate:Destroy() end
end)
