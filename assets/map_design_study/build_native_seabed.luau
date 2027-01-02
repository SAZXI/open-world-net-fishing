--!strict
-- Studio Edit. Bake the current seabed into persistent colored CSG patches.
-- The source remains untouched until the patches have been checked.
local storage=game:GetService("ServerStorage")
local geometry=game:GetService("GeometryService")
local status=storage.NativeBakeStatus
assert(not storage:FindFirstChild("NativeSeabedBaked"))
local output=Instance.new("Folder")
output.Name="NativeSeabedBaked";output.Parent=storage
local scratch=Instance.new("Folder")
scratch.Name="NativeSeabedScratch";scratch.Parent=storage
local q=RaycastParams.new()
q.FilterType=Enum.RaycastFilterType.Include
q.FilterDescendantsInstances={workspace.Seabed}
local step,nx,nz=75,80,96
local nodes:{[number]:{[number]:{p:Vector3,col:Color3}}}={}
local function smooth(t:number):number
 t=math.clamp(t,0,1);return t*t*(3-2*t)
end
local sand=Color3.fromRGB(157,145,109)
local silt=Color3.fromRGB(105,124,111)
local deep=Color3.fromRGB(71,98,106)
for i=0,nx do
 nodes[i]={}
 for j=0,nz do
  local x,z=-1950+i*step,-6780+j*step
  local hit=workspace:Raycast(Vector3.new(math.clamp(x,-1949.9,4049.9),100,math.clamp(z,-6779.9,419.9)),Vector3.new(0,-300,0),q)
  local y=if hit then hit.Position.Y else -45
  local col=sand:Lerp(silt,smooth((-y-12)/28)):Lerp(deep,smooth((-y-36)/50))
  col=col:Lerp(Color3.fromRGB(142,148,112),math.clamp(.5+math.noise(x*.012,z*.012,9)*.6,0,1)*.10)
  nodes[i][j]={p=Vector3.new(x,y,z),col=col}
 end
 if i%8==0 then task.wait() end
end
type Vertex={p:Vector3,col:Color3}
local pieces:{BasePart}={}
local function triangle(a:Vertex,b:Vertex,c:Vertex)
 local normal=(c.p-a.p):Cross(b.p-a.p)
 if normal.Magnitude<.01 then return end
 normal=normal.Unit
 if normal.Y<0 then normal=-normal end
 local function quant(v:number):number return math.clamp(math.round(v*255/4)*4/255,0,1) end
 local col=Color3.new(quant((a.col.R+b.col.R+c.col.R)/3),quant((a.col.G+b.col.G+c.col.G)/3),quant((a.col.B+b.col.B+c.col.B)/3))
 local ap,bp,cp=a.p,b.p,c.p
 local ab,ac,bc=(bp-ap).Magnitude,(cp-ap).Magnitude,(cp-bp).Magnitude
 if ab>ac and ab>bc then cp,ap=ap,cp elseif ac>ab and ac>bc then ap,bp=bp,ap end
 local right=(cp-ap):Cross(bp-ap).Unit
 local back=(cp-bp).Unit
 local up=back:Cross(right).Unit
 local height=math.abs((ap-bp):Dot(up))
 local function wedge(width:number,center:Vector3,r:Vector3,k:Vector3)
  if width<.05 or height<.05 then return end
  local p=Instance.new("WedgePart")
  p.Size=Vector3.new(.2,height,width)
  p.CFrame=CFrame.fromMatrix(center-normal*.1,r,up,k)
  p.Color=col;p.Material=Enum.Material.Plastic;p.Anchored=true
  p.CanTouch=false;p.CastShadow=false;p.Parent=scratch
  table.insert(pieces,p)
 end
 wedge(math.abs((bp-ap):Dot(back)),(ap+bp)/2,right,back)
 wedge(math.abs((cp-ap):Dot(back)),(ap+cp)/2,-right,-back)
end
local count,failures=0,0
for ti=0,nx-1,4 do
 for tj=0,nz-1,4 do
  for i=ti,ti+3 do for j=tj,tj+3 do
   local a,b,c,d=nodes[i][j],nodes[i+1][j],nodes[i+1][j+1],nodes[i][j+1]
   if (i+j)%2==0 then triangle(a,c,b);triangle(a,d,c)
   else triangle(a,d,b);triangle(b,d,c) end
  end end
  if #pieces>1 then
   local others=table.clone(pieces);table.remove(others,1)
   local ok,result=pcall(function()
    return geometry:UnionAsync(pieces[1],others,{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Default})
   end)
   if ok and #result>0 then
    for _,p in result do
     p.Name="SedimentPatch_"..ti.."_"..tj;p.Anchored=true;p.CanTouch=false;p.CastShadow=false
     if p:IsA("PartOperation") then p.UsePartColor=false end
     p.Parent=output
    end
    for _,p in pieces do p:Destroy() end
   else
    failures+=1
    for _,p in pieces do p.Parent=output end
   end
  else
   for _,p in pieces do p.Parent=output end
  end
  table.clear(pieces);count+=1
  if count%12==0 then status:SetAttribute("SeabedPatches",count);task.wait() end
 end
end
scratch:Destroy()
status:SetAttribute("SeabedFailures",failures)
return count
