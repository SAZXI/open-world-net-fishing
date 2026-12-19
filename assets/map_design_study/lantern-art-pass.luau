--!strict
-- Edit-mode staging only. Preserve the original blockout.
local stage=game:GetService("ServerStorage").HorizonBlockout_Staging.LanternHarbor
assert(not stage:FindFirstChild("Art_9_2"),"Harbor art pass already exists")
local art=stage.Blockout_8_4:Clone()
art.Name="Art_9_2";art.Parent=stage
local detail=Instance.new("Folder");detail.Name="HarborDetails";detail.Parent=art
local function group(n: string): Folder
 local f=Instance.new("Folder");f.Name=n;f.Parent=detail;return f
end
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local timber=rgb(143,91,53)
local boards={rgb(164,109,65),rgb(178,120,72),rgb(155,100,59)}
local dark=rgb(74,56,42)
local cream=rgb(229,208,160)
local brass=rgb(204,157,73)
local red=rgb(164,73,48)
local rock={rgb(103,110,101),rgb(119,124,109),rgb(92,102,100)}
local function part(f: Instance,n: string,size: Vector3,cf: CFrame,col: Color3,mat: Enum.Material,solid: boolean): Part
 local p=Instance.new("Part");p.Name=n;p.Size=size;p.CFrame=cf;p.Anchored=true
 p.Color=col;p.Material=mat;p.CanCollide=solid;p.CanTouch=false;p.CanQuery=solid;p.Parent=f
 return p
end
for _,f in {art.Terrain,art.Trails,art.Arch,art.Landmarks} do
 for _,p in f:GetDescendants() do
  if p:IsA("BasePart") then
   if p:IsA("WedgePart") and string.sub(p.Name,-2)=="_B" then p.CFrame=p.CFrame+p.CFrame.RightVector*.3 end
   if f==art.Terrain then
    if string.find(p.Name,"Grass") or string.find(p.Name,"Hill") or string.find(p.Name,"Summit") then
     p.Material=Enum.Material.Grass;p.Color=rgb(94,137,86)
    else p.Material=Enum.Material.Slate;p.Color=rock[1] end
   elseif f==art.Trails then p.Material=Enum.Material.Sandstone;p.Color=rgb(198,175,123)
   elseif f==art.Arch then p.Material=Enum.Material.Slate;p.Color=rock[(#p.Name%3)+1]
   else
    if string.find(p.Name,"Lantern_") then
     p.Material=Enum.Material.Glass;p.Color=rgb(255,203,110);p.Transparency=.5
    elseif string.find(p.Name,"Tower_") then p.Material=Enum.Material.SmoothPlastic;p.Color=cream
    elseif string.find(p.Name,"Roof") or string.find(p.Name,"Band") then p.Material=Enum.Material.Slate;p.Color=red end
   end
  end
 end
 task.wait()
end
-- Replace the quay deck surface with timber boards over its existing structure.
local docks=group("TimberAndMooring")
for _,p in art.Docks:GetChildren() do
 if p:IsA("BasePart") and not string.find(p.Name,"Pile") then
  local cf=p.CFrame;local size=p.Size;local top=p.Position.Y+size.Y/2
  local longZ=size.Z>=size.X
  local length=if longZ then size.Z else size.X
  local width=if longZ then size.X else size.Z
  local count=math.ceil(length/3)
  p.Size=Vector3.new(size.X,math.max(.2,size.Y-.35),size.Z)
  p.CFrame=cf*CFrame.new(0,-.175,0);p.Color=dark;p.Material=Enum.Material.Wood
  for i=1,count do
   local off=-length/2+(i-.5)*length/count
   local pos=if longZ then cf*CFrame.new(0,top-cf.Position.Y-.175,off) else cf*CFrame.new(off,top-cf.Position.Y-.175,0)
   local sz=if longZ then Vector3.new(width,.35,length/count-.12) else Vector3.new(length/count-.12,.35,width)
   part(docks,"Board",sz,pos,boards[i%3+1],Enum.Material.WoodPlanks,false)
  end
  if string.find(p.Name,"BoatDock") or string.find(p.Name,"DockHead") then
   for _,endSide in {-1,1} do
    for _,side in {-1,1} do
     local pos=if longZ then cf:PointToWorldSpace(Vector3.new(side*(width/2-.6),0,endSide*(length/2-2)))
      else cf:PointToWorldSpace(Vector3.new(endSide*(length/2-2),0,side*(width/2-.6)))
     part(docks,"MooringPost",Vector3.new(1.1,4,1.1),CFrame.new(pos.X,3.5,pos.Z),dark,Enum.Material.Wood,true)
     part(docks,"PostCap",Vector3.new(1.35,.4,1.35),CFrame.new(pos.X,5.6,pos.Z),brass,Enum.Material.Metal,false)
    end
   end
  end
 end
end
-- Lighthouse lantern cage and warm beacon.
local light=group("LighthouseFittings")
local cx,cz=-650,-1060
part(light,"Beacon",Vector3.new(3.5,4.8,3.5),CFrame.new(cx,44,cz),rgb(255,193,87),Enum.Material.Neon,false)
for i=0,7 do
 local a=i*math.pi/4
 part(light,"LanternFrame",Vector3.new(.45,6.4,.45),CFrame.new(cx+4.5*math.cos(a),44,cz+4.5*math.sin(a)),dark,Enum.Material.Metal,false)
end
local function rail(f: Instance,n: string,y: number,r: number,thick: number,col: Color3)
 for i=0,7 do
  local a=i*math.pi/4;local b=(i+1)*math.pi/4
  local p=Vector3.new(cx+r*math.cos(a),y,cz+r*math.sin(a))
  local q=Vector3.new(cx+r*math.cos(b),y,cz+r*math.sin(b))
  part(f,n,Vector3.new(thick,thick,(q-p).Magnitude+.15),CFrame.lookAt((p+q)/2,q),col,Enum.Material.Metal,false)
 end
end
for _,y in {25,32,37} do
 rail(light,"TowerBand",y,6-(y-21)*2/19+.15,.65,red)
end
rail(light,"GalleryRim",40.8,7,.85,dark)
rail(light,"GalleryHandrail",43.2,7,.35,brass)
for i=0,7 do
 local a=i*math.pi/4
 part(light,"GalleryPost",Vector3.new(.35,2.6,.35),CFrame.new(cx+7*math.cos(a),42,cz+7*math.sin(a)),dark,Enum.Material.Metal,false)
end
-- Small windows face the approach.
for _,y in {27.5,34.5} do
 part(light,"WindowFrame",Vector3.new(2.6,3.8,.6),CFrame.new(cx,y,cz+5),dark,Enum.Material.Wood,false)
 part(light,"Window",Vector3.new(1.8,2.8,.65),CFrame.new(cx,y,cz+5.1),rgb(255,206,116),Enum.Material.Neon,false)
end
-- Sheltered market counter, open toward the quay.
local market=group("HarborMarket")
for _,n in {"ShopMass","ShopRoof"} do local p=art.Facilities:FindFirstChild(n);if p then p:Destroy() end end
local function block(n: string,x: number,y: number,z: number,w: number,h: number,d: number,col: Color3,mat: Enum.Material,solid: boolean)
 return part(market,n,Vector3.new(w,h,d),CFrame.new(x,y,z),col,mat,solid)
end
block("Floor",-480,3.2,-880,26,.4,22,timber,Enum.Material.WoodPlanks,true)
block("Back",-480,7.8,-870,26,9,.8,cream,Enum.Material.Wood,true)
for _,x in {-492.5,-467.5} do
 block("Side",x,7.8,-880,.8,9,20,timber,Enum.Material.Wood,true)
 for _,z in {-890,-870} do block("Post",x,8,-0+z,1.2,10,1.2,dark,Enum.Material.Wood,true) end
end
block("Counter",-485,5,-887,12,3,3,timber,Enum.Material.WoodPlanks,true)
block("CounterTop",-485,6.6,-887,12.5,.5,3.5,cream,Enum.Material.WoodPlanks,true)
for _,side in {-1,1} do
 local cf=CFrame.new(-480,14.4,-880+side*6)*CFrame.Angles(side*math.atan(5/12),0,0)
 part(market,"Roof",Vector3.new(31,.7,13),cf,red,Enum.Material.Slate,true)
 block("Eave",-480,11.8,-880+side*12,31,.7,.8,dark,Enum.Material.Wood,false)
end
block("Ridge",-480,17.1,-880,31,.8,1,brass,Enum.Material.Metal,false)
local sign=block("Sign",-480,10.2,-890.7,13,2.4,.5,dark,Enum.Material.Wood,false)
local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Front;gui.CanvasSize=Vector2.new(520,100);gui.Parent=sign
local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
label.Text="LANTERN MARKET";label.TextColor3=cream;label.Font=Enum.Font.GothamBold;label.TextScaled=true;label.Parent=gui
-- Guide pads remain available for later gameplay registration.
for _,n in {"FishBuyerGuide","GearStallGuide"} do
 local p=art.Facilities:FindFirstChild(n)
 if p and p:IsA("BasePart") then p.Color=brass;p.Material=Enum.Material.WoodPlanks end
end
-- Low, uneven outcrops frame the arch feet without closing its opening.
local outcrops=group("HeadlandOutcrops")
local function face(a: Vector3,b: Vector3,c: Vector3,col: Color3)
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
 local back=(c-b).Unit;local foot=b+back*(a-b):Dot(back);local h=(a-foot).Magnitude
 if h<.1 then return end
 local up=(a-foot).Unit;local right=up:Cross(back).Unit
 if right.Y<0 then b,c=c,b;back=(c-b).Unit;foot=b+back*(a-b):Dot(back);up=(a-foot).Unit;right=up:Cross(back).Unit end
 local function half(p: Vector3,q: Vector3,flip: boolean)
  local len=(q-p).Magnitude;if len<.1 then return end
  local w=Instance.new("WedgePart");w.Name="RockFacet";w.Anchored=true;w.Size=Vector3.new(.2,h,len)
  local center=(p+q)/2+up*h/2-right*.1
  w.CFrame=if flip then CFrame.fromMatrix(center,-right,up,-back) else CFrame.fromMatrix(center,right,up,back)
  w.Color=col;w.Material=Enum.Material.Slate;w.CanCollide=false;w.CanTouch=false;w.CanQuery=false;w.Parent=outcrops
 end
 half(b,foot,false);half(foot,c,true)
end
local spots={{-405,-1030},{-400,-1033},{-387,-1032},{-405,-999},{-397,-998},{-387,-1000}}
for i,s in spots do
 local x,z=s[1],s[2];local low={};local high={}
 for j=0,5 do
  local a=j*math.pi/3+i;local r=3.8+(j%3)*.5
  table.insert(low,Vector3.new(x+r*math.cos(a),1.5,z+r*math.sin(a)))
  table.insert(high,Vector3.new(x+r*.53*math.cos(a),5+(j%2)*1.1+i%3,z+r*.53*math.sin(a)))
 end
 for j=1,6 do
  local k=j%6+1;local col=rock[(i+j)%3+1]
  face(low[j],low[k],high[k],col);face(low[j],high[k],high[j],col)
  face(high[j],high[k],Vector3.new(x,7+i%3,z),col)
 end
 task.wait()
end
return {path=art:GetFullName(),parts=#art:GetDescendants()}
