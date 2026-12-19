--!strict
-- Separate art revision. Layout and gameplay staging remain unchanged.
local stage=game:GetService("ServerStorage").HorizonBlockout_Staging.LanternHarbor
assert(not stage:FindFirstChild("Art_9_2_Revision"),"Revision already exists")
local art=stage.Art_9_2:Clone()
art.Name="Art_9_2_Revision";art.Parent=stage
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local stone={rgb(76,98,108),rgb(90,112,118),rgb(105,123,124),rgb(117,133,130)}
local grass={rgb(89,139,94),rgb(94,145,98),rgb(99,149,101)}
local sand=rgb(204,176,117)
local navy=rgb(42,65,76)
local teal=rgb(39,112,116)
local red=rgb(184,88,62)
local gold=rgb(224,172,79)
local cream=rgb(239,215,164)
local timber=rgb(151,96,57)
for _,p in art:GetDescendants() do
 if p:IsA("BasePart") then
  if p.Material~=Enum.Material.Neon and p.Material~=Enum.Material.Glass then p.Material=Enum.Material.SmoothPlastic end
  local n=p.Name
  if string.find(n,"Grass") or string.find(n,"Hill") or string.find(n,"Summit") then
   local key=string.gsub(n,"_[AB]$","")
   p.Color=grass[(#key%3)+1]
  elseif string.find(n,"Beach") or string.find(n,"ShoreWall") then p.Color=sand
  elseif string.find(n,"Tower_") then
   local k=tonumber(string.match(n,"Tower_(%d+)")) or 0
   p.Color=if k%2==0 then cream else rgb(222,196,147)
  elseif string.find(n,"Roof") or string.find(n,"Eave") then p.Color=teal
  elseif string.find(n,"Board") then
   local k=math.floor(p.Position.X+p.Position.Z)
   p.Color=if k%3==0 then rgb(178,120,71) else timber
  elseif string.find(n,"Post") or string.find(n,"Rim") then p.Color=navy
  elseif string.find(n,"Band") or string.find(n,"Ridge") then p.Color=red
  elseif string.find(n,"Frame") or string.find(n,"Cap") or string.find(n,"Handrail") then p.Color=gold end
 end
end
local details=Instance.new("Folder");details.Name="StyleRevision";details.Parent=art
local function part(n: string,size: Vector3,cf: CFrame,col: Color3)
 local p=Instance.new("Part");p.Name=n;p.Size=size;p.CFrame=cf;p.Anchored=true
 p.Material=Enum.Material.SmoothPlastic;p.Color=col;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=details
 return p
end
local function face(n: string,a: Vector3,b: Vector3,c: Vector3,col: Color3)
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
 local back=(c-b).Unit;local foot=b+back*(a-b):Dot(back);local h=(a-foot).Magnitude
 if h<.1 then return end
 local up=(a-foot).Unit;local right=up:Cross(back).Unit
 if right.Y<0 then b,c=c,b;back=(c-b).Unit;foot=b+back*(a-b):Dot(back);up=(a-foot).Unit;right=up:Cross(back).Unit end
 local function half(p: Vector3,q: Vector3,flip: boolean)
  local len=(q-p).Magnitude;if len<.1 then return end
  local w=Instance.new("WedgePart");w.Name=n;w.Anchored=true;w.Size=Vector3.new(.24,h,len)
  local center=(p+q)/2+up*h/2-right*.12
  w.CFrame=if flip then CFrame.fromMatrix(center,-right,up,-back) else CFrame.fromMatrix(center,right,up,back)
  w.Color=col;w.Material=Enum.Material.SmoothPlastic;w.CanCollide=false;w.CanTouch=false;w.CanQuery=false;w.Parent=details
 end
 half(b,foot,false);half(foot,c,true)
end
-- Asymmetric strata and a broad, walkable opening.
for _,p in art.Arch:GetDescendants() do
 if p:IsA("BasePart") then p.Transparency=1;p.CanTouch=false end
end
local outer={{-15,2.8},{-16,11},{-12,18},{-6,23},{2,25},{9,19},{14,10},{15,2.8}}
local inner={{-6,2.8},{-6,9},{-4,13},{-1,16},{3,16},{6,12},{7,8},{7,2.8}}
local function at(p: {number},x: number): Vector3 return Vector3.new(x,p[2],-1015+p[1]) end
for i=1,#outer-1 do
 local j=i+1
 for _,x in {-402,-388} do
  local a,b,c,d=at(outer[i],x),at(outer[j],x),at(inner[j],x),at(inner[i],x)
  face("ArchStratum",a,b,c,stone[(i%3)+1])
  face("ArchStratum",a,c,d,stone[((i+1)%3)+1])
 end
 for _,ring in {outer,inner} do
  local a,b,c,d=at(ring[i],-402),at(ring[j],-402),at(ring[j],-388),at(ring[i],-388)
  face("ArchRim",a,b,c,stone[2]);face("ArchRim",a,c,d,stone[3])
 end
 task.wait()
end
-- Broad overlapping roof courses and contrasting fascia.
for _,side in {-1,1} do
 for row=0,3 do
  local z=-880+side*(1.5+row*3)
  local y=17.1-(1.5+row*3)*5/12+.45
  for col=0,5 do
   local x=-492.5+(col+.5)*25/6
   local cf=CFrame.new(x,y,z)*CFrame.Angles(side*math.atan(5/12),0,0)
   part("RoofCourse",Vector3.new(25/6-.08,.22,3.25),cf,if (row+col)%3==0 then rgb(48,126,127) else teal)
  end
 end
end
for _,x in {-492.7,-467.3} do
 part("Fascia",Vector3.new(.65,.8,23),CFrame.new(x,11.7,-880),cream)
end
for _,x in {-492,-468} do
 part("CornerTrim",Vector3.new(.75,8.5,.8),CFrame.new(x,7.7,-890.5),gold)
end
return {path=art:GetFullName(),parts=#art:GetDescendants()}
