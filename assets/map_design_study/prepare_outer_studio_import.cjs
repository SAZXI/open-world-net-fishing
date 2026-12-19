const fs=require('node:fs'),path=require('node:path');
const dir=__dirname;
const m=JSON.parse(fs.readFileSync(path.join(dir,'studio_outer_blockout_manifest.json'),'utf8'));
const source=`--!strict
-- Run in the Studio Command Bar in Edit mode. Creates isolated staging only.
local storage=game:GetService("ServerStorage")
local stage=storage:FindFirstChild("HorizonBlockout_Staging")
assert(stage,"Missing existing Horizon staging")
local http=game:GetService("HttpService")
local data=http:JSONDecode([==[${JSON.stringify(m)}]==])
local regions={Driftshore="Driftshore",DeepRift="DeepReef",SunkenReach="SunkenReach"}
for _,name in regions do
 local f=stage:FindFirstChild(name)
 assert(f and not f:FindFirstChild("Blockout_8_5"),"Missing region or existing blockout")
end
local roots={}
for prefix,name in regions do
 local f=Instance.new("Folder");f.Name="Blockout_8_5";f.Parent=stage:FindFirstChild(name)
 roots[prefix]=f
end
local function root(name)
 for prefix,f in roots do if string.sub(name,1,#prefix)==prefix then return f end end
 error("Unknown region: "..name)
end
local function vec(a) return Vector3.new(a[1],a[2],a[3]) end
local batch=Instance.new("Folder")
local count=0
local function flush()
 if count==0 then return end
 -- Keep each parent insertion bounded.
 for _,p in batch:GetChildren() do
  local target=root(p.Name)
  p.Parent=target
 end
 batch:Destroy();batch=Instance.new("Folder");count=0;task.wait()
end
local function add(p)
 p.Parent=batch;count+=1
 if count>=80 then flush() end
end
for _,t in data.triangles do
 local a,b,c=vec(t.points[1]),vec(t.points[2]),vec(t.points[3])
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
 local back=(c-b).Unit
 local foot=b+back*(a-b):Dot(back)
 local h=(a-foot).Magnitude
 if h>.1 then
  local up=(a-foot).Unit;local right=up:Cross(back).Unit
  if right.Y<0 then b,c=c,b;back=(c-b).Unit;foot=b+back*(a-b):Dot(back);up=(a-foot).Unit;right=up:Cross(back).Unit end
  local function wedge(s,p,q,dir)
   local len=(q-p).Magnitude
   if len<.1 then return end
   local v=Instance.new("WedgePart");v.Name=t.name.."_"..s;v.Anchored=true;v.CanTouch=false
   v.Size=Vector3.new(.3,h,len);v.Color=Color3.fromRGB(t.color[1],t.color[2],t.color[3])
   local center=(p+q)/2+up*h/2
   if dir==1 then v.CFrame=CFrame.fromMatrix(center-right*.15,right,up,back)
   else v.CFrame=CFrame.fromMatrix(center+right*.15,-right,up,-back) end
   add(v)
  end
  wedge("A",b,foot,1);wedge("B",foot,c,-1)
 end
end
for _,b in data.boxes do
 local p=Instance.new("Part");p.Name=b.name;p.Anchored=true;p.CanTouch=false
 p.Size=vec(b.size);p.CFrame=CFrame.new(vec(b.position))*CFrame.Angles(0,b.yaw or 0,0)
 p.Color=Color3.fromRGB(b.color[1],b.color[2],b.color[3]);add(p)
end
flush()
batch:Destroy()
print("Outer region staging created. Review before saving.")
`;
fs.writeFileSync(path.join(dir,'outer-blockout-studio-command.luau'),source);
