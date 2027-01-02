--!strict
-- Studio Edit. Place clustered rock spires around Sunken Reach.
local S=game:GetService("ServerStorage")
local root=workspace.OuterWaters.SunkenReach
assert(not S:FindFirstChild("SunkenSpikesStageV4") and not root:FindFirstChild("SurroundingSpikesV3"))
local stage=Instance.new("Folder",S);stage.Name="SunkenSpikesStageV4"
local rng=Random.new(51739)
local center=Vector2.new(1191,-5632)
local floor=RaycastParams.new();floor.FilterType=Enum.RaycastFilterType.Include
local ground={workspace.Seabed,workspace.Terrain}
for _,v in root:GetChildren() do if v.Name~="SurroundingSpikes" then table.insert(ground,v) end end
floor.FilterDescendantsInstances=ground
local specs={
 {86,82,17,11},{100,98,8,7},{109,76,5,6},
 {137,86,27,15},{149,76,12,10},{157,100,6,7},
 {186,82,20,13},{201,99,8,7},
 {229,89,28,15},{242,73,14,10},{251,100,5,6},
 {278,81,19,13},{293,99,7,7},
 {320,88,24,14},{335,76,10,9},
}
local count,facets=0,0
local function triangle(parent,a,b,c,inside,color)
 local n=(b-a):Cross(c-a)
 if n.Magnitude<.01 then return end
 n=n.Unit
 if n:Dot((a+b+c)/3-inside)<0 then n=-n end
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
 local back=(c-b).Unit
 local foot=b+back*(a-b):Dot(back)
 local h=(a-foot).Magnitude
 if h<.05 then return end
 local up=(a-foot).Unit;local right=up:Cross(back).Unit
 local function make(v,w,dir)
  local len=(w-v).Magnitude
  if len<.05 then return end
  local q=Instance.new("WedgePart");q.Name="RockFacet"
  q.Size=Vector3.new(.18,h+.005,len+.005)
  local mid=(v+w)/2+up*h/2-n*.09
  q.CFrame=if dir==1 then CFrame.fromMatrix(mid,right,up,back)
   else CFrame.fromMatrix(mid,-right,up,-back)
  q.Color=color;q.Material=Enum.Material.Plastic;q.Anchored=true
  q.CanTouch=false;q.CastShadow=false;q.Parent=parent;facets+=1
 end
 make(b,foot,1);make(foot,c,-1)
end
for _,spec in specs do
 local angle,rad,height,width=math.rad(spec[1]),spec[2],spec[3],spec[4]*.78
 local radial=Vector2.new(math.cos(angle),math.sin(angle))
 local tangent=Vector2.new(-radial.Y,radial.X)
 local at=center+radial*rad
 local hit=workspace:Raycast(Vector3.new(at.X,400,at.Y),Vector3.new(0,-550,0),floor)
 local dock=Vector2.new(1310,-5555)
 local cave=Vector2.new(1215,-5604)
 if not hit or hit.Position.Y>1 or (at-dock).Magnitude<48 or (at-cave).Magnitude<40 then continue end
 local bottom=math.min(-12,hit.Position.Y-2)
 local f=Instance.new("Folder",stage);f.Name=string.format("Spire_%02d",count+1)
 local n=rng:NextInteger(6,8);local ribs={}
 for i=1,n do ribs[i]=rng:NextNumber(.82,1.16) end
 local lean=radial*(-rng:NextNumber(6,17))+tangent*rng:NextNumber(-7,7)
 local levels={
  {bottom,2.4},{bottom*.52,1.85},{-7,1.22},{0,1},
  {height*.38,.55},{height*.74,.23}
 }
 local rings={};local axes={}
 for j,level in levels do
  local y,scale=level[1],level[2]
  local t=math.clamp((y-bottom)/(height-bottom),0,1)
  local c=at+lean*t
  axes[j]=Vector3.new(c.X,y,c.Y)
  rings[j]={}
  for i=1,n do
   local a=(i-1)*math.pi*2/n+.08*t
   local dx=radial*(math.cos(a)*width*scale*ribs[i]*(if math.cos(a)<0 then 2.7 else .55))
   local dz=tangent*(math.sin(a)*width*scale*ribs[i]*.40)
   local v=c+dx+dz
   local jitter=if j==4 then rng:NextNumber(-.35,.35) elseif j>4 then rng:NextNumber(-.04,.04)*height else 0
   rings[j][i]=Vector3.new(v.X,y+jitter,v.Y)
  end
 end
 local base=Color3.fromRGB(82,98,99)
 local high=Color3.fromRGB(106,117,112)
 for j=1,#rings-1 do
  for i=1,n do
   local k=i%n+1
   local a,b,c,d=rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]
   local col=base:Lerp(high,math.clamp((levels[j+1][1]+28)/65,0,1))
   local inside=(axes[j]+axes[j+1])/2
   if (i+j)%2==0 then triangle(f,a,b,c,inside,col);triangle(f,a,c,d,inside,col)
   else triangle(f,a,b,d,inside,col);triangle(f,b,c,d,inside,col) end
  end
 end
 local tip2=at+lean
 local tip=Vector3.new(tip2.X,height,tip2.Y)
 for i=1,n do
  triangle(f,rings[#rings][i],rings[#rings][i%n+1],tip,axes[#axes],high)
  triangle(f,rings[1][i%n+1],rings[1][i],axes[1],axes[1]+Vector3.yAxis,base)
 end
 count+=1;task.wait()
end
return {spires=count,facets=facets,stage=stage:GetFullName()}