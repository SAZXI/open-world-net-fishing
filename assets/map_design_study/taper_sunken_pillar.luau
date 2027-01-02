--!strict
-- Studio Edit. Taper the upper Sunken Reach rock while keeping its base fixed.
local storage=game:GetService("ServerStorage")
local root=workspace.OuterWaters.SunkenReach
local original=storage:FindFirstChild("SunkenSummitBeforeTaper")
assert(original and not storage:FindFirstChild("SunkenNaturalStage"))
assert(not storage:FindFirstChild("SunkenNaturalStage"))
local stage=Instance.new("Folder",storage);stage.Name="SunkenNaturalStage"
local count=0
local function deform(v:Vector3):Vector3
 local t=math.clamp((v.Y-80)/200,0,1)
 local smooth=t*t*(3-2*t)
 local axis=Vector3.new(1196-.09*v.Y,v.Y,-5632+.055*v.Y)
 local radial=v-axis
 local angle=math.atan2(radial.Z,radial.X)
 local ripple=1+.20*math.sin(3*angle+5*t)*math.sin(math.pi*t)
 local scale=(1-.90*smooth)*ripple
 local bend=math.sin(math.pi*t)
 return Vector3.new(axis.X+radial.X*scale-4*smooth+9*bend,
  v.Y+smooth*(radial.X*.28-radial.Z*.19),
  axis.Z+radial.Z*scale+3*smooth-6*bend*math.sin(2*math.pi*t))
end
local function triangle(a:Vector3,b:Vector3,c:Vector3,p:BasePart,parent:Instance)
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude then a,b,c=b,c,a end
 if (c-b).Magnitude<.05 then return end
 local back=(c-b).Unit
 local foot=b+back*(a-b):Dot(back)
 local h=(a-foot).Magnitude
 if h<.05 then return end
 local up=(a-foot).Unit
 local right=up:Cross(back).Unit
 local function wedge(s:string,v:Vector3,w:Vector3,dir:number)
  local len=(w-v).Magnitude
  if len<.05 then return end
  local q=Instance.new("WedgePart");q.Name=p.Name..s
  q.Size=Vector3.new(.12,h+.01,len+.01)
  local center=(v+w)/2+up*h/2
  q.CFrame=if dir==1 then CFrame.fromMatrix(center-right*.06,right,up,back)
   else CFrame.fromMatrix(center+right*.06,-right,up,-back)
  q.Color=p.Color;q.Material=p.Material;q.Anchored=true
  q.CanTouch=false;q.CanCollide=p.CanCollide;q.CastShadow=false;q.Parent=parent
  count+=1
 end
 wedge("_A",b,foot,1);wedge("_B",foot,c,-1)
end
for _,group in original:GetChildren() do
 local folder=Instance.new("Folder",stage);folder.Name=group.Name
 for _,p in group:GetDescendants() do
  if p:IsA("WedgePart") then
   local s,cf=p.Size,p.CFrame
   local a=cf:PointToWorldSpace(Vector3.new(s.X/2,s.Y/2,s.Z/2))
   local b=cf:PointToWorldSpace(Vector3.new(s.X/2,-s.Y/2,-s.Z/2))
   local c=cf:PointToWorldSpace(Vector3.new(s.X/2,-s.Y/2,s.Z/2))
   triangle(deform(a),deform(b),deform(c),p,folder)
  end
 end
 task.wait()
end
return {facets=count}
