--!strict
-- Studio Edit. Replace the exposed Sunken Reach cap with a continuous tapered ridge.
local storage=game:GetService("ServerStorage")
local root=workspace.OuterWaters.SunkenReach
local old={}
for _,p in root:GetDescendants() do
 if p:IsA("WedgePart") and not p:IsDescendantOf(root.PillarCave)
  and (p.Name:match("^SunkenReach_Column_") or p:IsDescendantOf(root.SummitButtresses)) then table.insert(old,p) end
end
assert(#old>100)
assert(not storage:FindFirstChild("SunkenOuterCapStage") and not storage:FindFirstChild("SunkenOuterCapOriginal"))
local stage=Instance.new("Folder",storage);stage.Name="SunkenOuterCapStage"
local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=old
local count=0
local function triangle(a:Vector3,b:Vector3,c:Vector3,color:Color3,parent:Instance)
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude then a,b,c=b,c,a end
 if (c-b).Magnitude<.05 then return end
 local back=(c-b).Unit
 local foot=b+back*(a-b):Dot(back)
 local h=(a-foot).Magnitude
 if h<.05 then return end
 local up=(a-foot).Unit;local right=up:Cross(back).Unit
 local function wedge(v:Vector3,w:Vector3,dir:number)
  local len=(w-v).Magnitude
  if len<.05 then return end
  local p=Instance.new("WedgePart");p.Name="SummitFacet"
  p.Size=Vector3.new(.12,h+.015,len+.015)
  local center=(v+w)/2+up*h/2
  p.CFrame=if dir==1 then CFrame.fromMatrix(center-right*.06,right,up,back)
   else CFrame.fromMatrix(center+right*.06,-right,up,-back)
  p.Color=color;p.Material=Enum.Material.Plastic;p.Anchored=true
  p.CanTouch=false;p.CastShadow=false;p.Parent=parent;count+=1
 end
 wedge(b,foot,1);wedge(foot,c,-1)
end
local cut=165
for _,p in old do
 if p:IsA("WedgePart") then
  local s,cf=p.Size,p.CFrame
  local a=cf:PointToWorldSpace(Vector3.new(s.X/2,s.Y/2,s.Z/2))
  local b=cf:PointToWorldSpace(Vector3.new(s.X/2,-s.Y/2,-s.Z/2))
  local c=cf:PointToWorldSpace(Vector3.new(s.X/2,-s.Y/2,s.Z/2))
  if math.max(a.Y,b.Y,c.Y)<=cut then
   local q=p:Clone();q.Parent=stage
  elseif math.min(a.Y,b.Y,c.Y)<cut then
   local vs={a,b,c};local poly={}
   for i=1,3 do
    local v,w=vs[i],vs[i%3+1]
    if v.Y<=cut then table.insert(poly,v) end
    if (v.Y<cut)~=(w.Y<cut) then table.insert(poly,v+(w-v)*((cut-v.Y)/(w.Y-v.Y))) end
   end
   for i=2,#poly-1 do triangle(poly[1],poly[i],poly[i+1],p.Color,stage) end
  end
 end
end
local n=16
local function center(y:number):Vector3 return Vector3.new(1186,y,-5620) end
local function sample(y:number):({Vector3},{Color3})
 local c=center(y);local pts={};local colors={}
 for i=0,n-1 do
  local d=Vector3.new(math.cos(i*2*math.pi/n),0,math.sin(i*2*math.pi/n))
  local hit=workspace:Raycast(c+d*90,-d*110,rp)
  assert(hit,"Missing outer column edge")
  table.insert(pts,hit.Position+d*.8);table.insert(colors,hit.Instance.Color)
 end
 return pts,colors
end
local base,colors=sample(149)
local middle,_=sample(164)
local rings={base,middle}
local specs={
 {181,.87,1,-1,2.5},{198,.70,-1,1,3.0},{214,.52,-4,3,3.0},
 {229,.34,-8,5,2.5},{240,.19,-11,7,1.6},{248,.08,-13,8,.7}
}
for j,s in specs do
 local ring={}
 for i=1,n do
  local a=(i-1)*2*math.pi/n
  local v=middle[i]-center(164)
  local scale=s[2]*(1+.09*math.sin(3*a+j*.7)*math.sin(math.pi*j/7))
  table.insert(ring,Vector3.new(1186+s[3]+v.X*scale,s[1]+s[5]*math.sin(2*a+.8*j),-5620+s[4]+v.Z*scale))
 end
 table.insert(rings,ring)
end
for j=1,#rings-1 do
 for i=1,n do
  local k=i%n+1
  local a,b,c,d=rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]
  triangle(a,b,c,colors[i],stage);triangle(a,c,d,colors[i],stage)
 end
end
local tip=Vector3.new(1172,252,-5611)
for i=1,n do triangle(rings[#rings][i],rings[#rings][i%n+1],tip,colors[i],stage) end
return {newFacets=count,stage=stage:GetFullName()}
