--!strict
-- Edit-mode art study. Replace __SITES__ with underwater_art_sites.json.
local sites=game:GetService("HttpService"):JSONDecode([==[__SITES__]==])
local seabed=game:GetService("ServerStorage").HorizonBlockout_Staging.Seabed
assert(not seabed:FindFirstChild("UnderwaterArt_9_4"),"Already staged")
local root=Instance.new("Folder");root.Name="UnderwaterArt_9_4";root.Parent=seabed
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local stone={rgb(76,98,108),rgb(90,112,118),rgb(105,123,124)}
local coral={rgb(193,112,83),rgb(170,105,122),rgb(99,158,150)}
local sand=rgb(171,157,115)
local function face(f: Instance,a: Vector3,b: Vector3,c: Vector3,col: Color3)
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
 local back=(c-b).Unit;local foot=b+back*(a-b):Dot(back);local h=(a-foot).Magnitude
 if h<.1 then return end
 local up=(a-foot).Unit;local right=up:Cross(back).Unit
 if right.Y<0 then b,c=c,b;back=(c-b).Unit;foot=b+back*(a-b):Dot(back);up=(a-foot).Unit;right=up:Cross(back).Unit end
 local function half(p: Vector3,q: Vector3,flip: boolean)
  local len=(q-p).Magnitude;if len<.1 then return end
  local w=Instance.new("WedgePart");w.Name="Facet";w.Anchored=true;w.Size=Vector3.new(.18,h,len)
  local center=(p+q)/2+up*h/2-right*.09
  w.CFrame=if flip then CFrame.fromMatrix(center,-right,up,-back) else CFrame.fromMatrix(center,right,up,back)
  w.Color=col;w.Material=Enum.Material.SmoothPlastic;w.CanCollide=false;w.CanTouch=false;w.CanQuery=false;w.CastShadow=false;w.Parent=f
 end
 half(b,foot,false);half(foot,c,true)
end
local function quad(f: Instance,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color3)
 face(f,a,b,c,col);face(f,a,c,d,col)
end
local function beam(f: Instance,a: Vector3,b: Vector3,width: number,col: Color3)
 local p=Instance.new("Part");p.Name="CoralStem";p.Anchored=true
 p.Size=Vector3.new(width,width,(b-a).Magnitude)
 p.CFrame=CFrame.lookAt((a+b)/2,b);p.Color=col;p.Material=Enum.Material.SmoothPlastic
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=f
end
local function rock(f: Instance,x: number,y: number,z: number,r: number,h: number,seed: number)
 local low={};local high={}
 for i=0,5 do
  local a=i*math.pi/3+seed;local s=r*(.85+(i%3)*.12)
  table.insert(low,Vector3.new(x+math.cos(a)*s,y-2,z+math.sin(a)*s*.8))
  table.insert(high,Vector3.new(x+math.cos(a)*s*.55,y+h*(.8+(i%2)*.15),z+math.sin(a)*s*.45))
 end
 for i=1,6 do local j=i%6+1
  quad(f,low[i],low[j],high[j],high[i],stone[(i+seed)%3+1])
  face(f,high[i],high[j],Vector3.new(x-r*.15,y+h,z),stone[3])
 end
end
for index,s in sites do
 local f=Instance.new("Folder");f.Name=s.region.."_"..index;f.Parent=root
 local function floor(dx: number,dz: number): number
  local a=math.clamp((dx+20)/5,0,7.9999);local b=math.clamp((dz+20)/5,0,7.9999)
  local i=math.floor(a)+1;local j=math.floor(b)+1;local u=a%1;local v=b%1
  local g=s.grid
  return (g[j][i]*(1-u)+g[j][i+1]*u)*(1-v)+(g[j+1][i]*(1-u)+g[j+1][i+1]*u)*v
 end
 if s.kind=="sand" then
  for row=0,4 do
   local z=-10+row*5;local col=if row%2==0 then sand else rgb(162,150,111)
   local function point(x: number,side: number): Vector3
    local zz=z+math.sin(x*.19+row)*1.2+side*.85
    return Vector3.new(s.x+x,floor(x,zz)+(if side==0 then .38 else .02),s.z+zz)
   end
   for j=0,5 do
    local a=-12+j*4;local b=a+4
    quad(f,point(a,-1),point(b,-1),point(b,0),point(a,0),col)
    quad(f,point(a,0),point(b,0),point(b,1),point(a,1),col)
   end
  end
 else
  for j=0,2 do
   local dx=(j-1)*5;local dz=math.sin(index+j*2)*4
   rock(f,s.x+dx,floor(dx,dz),s.z+dz,if s.kind=="ridge" then 4 else 3,if s.kind=="ridge" then 2.2 else 1.7,index+j)
  end
  if s.kind=="reef" then
   for j=0,2 do
    local dx=(j-1)*5;local dz=5+math.sin(index+j)*2
    local base=Vector3.new(s.x+dx,floor(dx,dz)-.3,s.z+dz)
    local angle=index*.8+j*1.7
    local side=Vector3.new(math.cos(angle),0,math.sin(angle))
    local forward=Vector3.new(-side.Z,0,side.X)
    local col=coral[(index+j)%3+1]
    local hub=base+Vector3.new(0,1.6,0)
    beam(f,base,hub,.5,col)
    local last=hub
    for k=0,5 do
     local t=k/5;local top=hub+side*((t-.5)*5)+Vector3.new(0,2.4+math.sin(t*math.pi)*2.1,0)+forward*(math.sin(t*math.pi)*.7)
     if k>0 then face(f,hub,last,top,col) end
     last=top
    end
   end
  end
 end
 task.wait()
end
return {sites=#sites,descendants=#root:GetDescendants()}
