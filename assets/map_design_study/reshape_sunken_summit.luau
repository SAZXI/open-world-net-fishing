--!strict
-- Studio Edit. Merge Sunken Reach's summit splinters into sloping buttresses.
local storage=game:GetService("ServerStorage")
local root=workspace.OuterWaters.SunkenReach
assert(not storage:FindFirstChild("SunkenSummitStageFinal"))
local groups={}
for _,p in storage.SunkenSummitOriginal:GetDescendants() do
 if p:IsA("WedgePart") and not p:IsDescendantOf(root.PillarCave) then
  local id=tonumber(p.Name:match("^SunkenReach_Spur_(%d+)_"))
  if id and id>=4 and id<=8 then
   groups[id]=groups[id] or {};table.insert(groups[id],p)
  end
 end
end
local stage=Instance.new("Folder",storage);stage.Name="SunkenSummitStageFinal"
local function axis(y)
 return Vector3.new(1196-.09*y,y,-5632+.055*y)
end
local function section(tris,y)
 local sum=Vector3.zero;local weight=0
 for _,v in tris do
  local pts={}
  for i=1,3 do
   local a,b=v[i],v[i%3+1]
   if (a.Y<y)~=(b.Y<y) then table.insert(pts,a+(b-a)*((y-a.Y)/(b.Y-a.Y))) end
  end
  if #pts==2 then
   local w=(pts[1]-pts[2]).Magnitude
   sum+=(pts[1]+pts[2])*(w/2);weight+=w
  end
 end
 return if weight>0 then sum/weight else nil
end
local count=0
for id,parts in groups do
 local tris={}
 local lo,hi=math.huge,-math.huge
 for _,p in parts do
  local cf,s=p.CFrame,p.Size
  -- The original wedge pairs sit on opposite sides of their shared face.
  local faceX=s.X/2
  local v={cf:PointToWorldSpace(Vector3.new(faceX,-s.Y/2,-s.Z/2)),
   cf:PointToWorldSpace(Vector3.new(faceX,-s.Y/2,s.Z/2)),
   cf:PointToWorldSpace(Vector3.new(faceX,s.Y/2,s.Z/2))}
  for _,q in v do lo=math.min(lo,q.Y);hi=math.max(hi,q.Y) end
  table.insert(tris,v)
 end
 local base=assert(section(tris,lo+(hi-lo)*.06))
 local tip=assert(section(tris,hi-(hi-lo)*.06))
 local drop=({[4]=54,[5]=52,[6]=31,[7]=57,[8]=63})[id]
 local baseShift=(axis(lo-38)-base)*.75
 local tipShift=(axis(hi-drop)-tip)*(if id==6 then .38 else .65)
 baseShift=Vector3.new(baseShift.X,0,baseShift.Z)
 tipShift=Vector3.new(tipShift.X,0,tipShift.Z)
 local function deform(v)
  local t=math.clamp((v.Y-lo)/(hi-lo),0,1)
  return v+baseShift:Lerp(tipShift,t)-Vector3.new(0,38*(1-t)+drop*t,0)
 end
 local folder=Instance.new("Folder",stage);folder.Name="Spur_"..id
 local function triangle(a,b,c,p)
  if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
  elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
  local back=(c-b).Unit
  local foot=b+back*(a-b):Dot(back)
  local h=(a-foot).Magnitude
  if h<.05 then return end
  local up=(a-foot).Unit;local right=up:Cross(back).Unit
  local function wedge(s,v,w,dir)
   local len=(w-v).Magnitude
   if len<.05 then return end
   local q=Instance.new("WedgePart");q.Name=p.Name.."_Buttress_"..s
   q.Size=Vector3.new(.12,h+.01,len+.01)
   local center=(v+w)/2+up*h/2
   q.CFrame=if dir==1 then CFrame.fromMatrix(center-right*.06,right,up,back)
    else CFrame.fromMatrix(center+right*.06,-right,up,-back)
   q.Color=p.Color;q.Material=p.Material;q.Anchored=true
   q.CanTouch=false;q.CanCollide=p.CanCollide;q.CastShadow=false;q.Parent=folder
   count+=1
  end
  wedge("A",b,foot,1);wedge("B",foot,c,-1)
 end
 for i,p in parts do
  local v=tris[i]
  triangle(deform(v[1]),deform(v[2]),deform(v[3]),p)
 end
 task.wait()
end
return {facets=count,stage=stage:GetFullName()}