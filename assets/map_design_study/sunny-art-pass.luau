--!strict
-- Edit-mode staging command. Preserve the approved blockout and live world.
local storage=game:GetService("ServerStorage")
local stage=storage.HorizonBlockout_Staging
local source=stage.SunnyIsland.Blockout_8_3
assert(not stage.SunnyIsland:FindFirstChild("Art_9_1"),"Art pass already exists")
local art=source:Clone()
art.Name="Art_9_1"
art.Parent=stage.SunnyIsland
local details=Instance.new("Folder");details.Name="ArtDetails";details.Parent=art
local function group(name: string): Folder
 local f=Instance.new("Folder");f.Name=name;f.Parent=details;return f
end
local terrain=art.Terrain
for _,p in terrain:GetDescendants() do
 if p:IsA("BasePart") then
  if p:IsA("WedgePart") and string.sub(p.Name,-2)=="_B" then p.CFrame=p.CFrame+p.CFrame.RightVector*.3 end
  if string.find(p.Name,"Grass") then p.Material=Enum.Material.Grass;p.Color=Color3.fromRGB(102,151,86)
  elseif string.find(p.Name,"Ridge") then p.Material=Enum.Material.Slate;p.Color=Color3.fromRGB(106,121,92)
  else p.Material=Enum.Material.Sand;p.Color=Color3.fromRGB(218,187,126) end
 end
end
local function part(parent: Instance,name: string,size: Vector3,cf: CFrame,color: Color3,mat: Enum.Material,collide: boolean): Part
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true
 p.CanCollide=collide;p.CanTouch=false;p.CanQuery=collide;p.Color=color;p.Material=mat;p.Parent=parent
 return p
end
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local wood={rgb(157,103,60),rgb(174,117,68),rgb(166,110,64)}
local dark=rgb(85,60,42)
local brass=rgb(214,173,89)
local cream=rgb(230,204,149)
local teal=rgb(43,112,117)
local function beam(parent: Instance,name: string,a: Vector3,b: Vector3,width: number,color: Color3,mat: Enum.Material,collide: boolean)
 local cf=CFrame.lookAt((a+b)/2,b)*CFrame.Angles(-math.pi/2,0,0)
 return part(parent,name,Vector3.new(width,(b-a).Magnitude,width),cf,color,mat,collide)
end
local function triangle(parent: Instance,name: string,a: Vector3,b: Vector3,c: Vector3,color: Color3,mat: Enum.Material)
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
 local back=(c-b).Unit;local foot=b+back*(a-b):Dot(back);local h=(a-foot).Magnitude
 if h<.1 then return end
 local up=(a-foot).Unit;local right=up:Cross(back).Unit
 if right.Y<0 then b,c=c,b;back=(c-b).Unit;foot=b+back*(a-b):Dot(back);up=(a-foot).Unit;right=up:Cross(back).Unit end
 local function wedge(p: Vector3,q: Vector3,flip: boolean)
  local len=(q-p).Magnitude;if len<.1 then return end
  local w=Instance.new("WedgePart");w.Name=name;w.Size=Vector3.new(.18,h,len);w.Anchored=true
  w.CanCollide=false;w.CanTouch=false;w.CanQuery=false;w.Color=color;w.Material=mat
  local center=(p+q)/2+up*h/2-right*.09
  if flip then w.CFrame=CFrame.fromMatrix(center,-right,up,-back)
  else w.CFrame=CFrame.fromMatrix(center,right,up,back) end
  w.Parent=parent
 end
 wedge(b,foot,false);wedge(foot,c,true)
end
-- Replace the shop mass with a sheltered counter and pitched roof.
local facilities=art.Facilities
for _,n in {"ShopMass","ShopRoof"} do local p=facilities:FindFirstChild(n);if p then p:Destroy() end end
local shop=group("Market")
local function block(n: string,x: number,y: number,z: number,w: number,h: number,d: number,col: Color3,mat: Enum.Material,solid: boolean)
 return part(shop,n,Vector3.new(w,h,d),CFrame.new(x,y,z),col,mat,solid)
end
block("Floor",360,3.22,-420,24,.4,20,wood[2],Enum.Material.WoodPlanks,true)
block("Back",360,7.7,-410.5,24,9,.7,cream,Enum.Material.Wood,true)
for _,x in {348.4,371.6} do
 block("Side",x,7.7,-420,.7,9,20,wood[2],Enum.Material.Wood,true)
 for _,z in {-429,-411} do block("Post",x,8,-420+(z+420),1.1,10,1.1,dark,Enum.Material.Wood,true) end
end
block("Counter",357,4.9,-426,15,3,3,wood[1],Enum.Material.WoodPlanks,true)
block("CounterTop",357,6.5,-426,16,.45,3.6,cream,Enum.Material.WoodPlanks,true)
local slope=math.atan(5/12)
for _,side in {-1,1} do
 local cf=CFrame.new(360,14.3,-420+side*6)*CFrame.Angles(side*slope,0,0)
 part(shop,"RoofPanel",Vector3.new(29,.65,13),cf,teal,Enum.Material.Slate,true)
 part(shop,"Eave",Vector3.new(29,.7,.7),CFrame.new(360,11.8,-420+side*12),dark,Enum.Material.Wood,false)
end
block("RidgeBeam",360,17,-420,29,.7,.9,brass,Enum.Material.Wood,false)
local sign=block("MarketSign",360,10.1,-430.2,12,2.5,.5,dark,Enum.Material.Wood,false)
local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Front;gui.CanvasSize=Vector2.new(480,100);gui.Parent=sign
local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
label.Text="SUNNY MARKET";label.TextColor3=cream;label.Font=Enum.Font.GothamBold;label.TextScaled=true;label.Parent=gui
task.wait()
-- Timber decks retain their original collision base.
local docks=group("TimberDocks")
for _,n in {"FishingPier_Deck","FishingHead_Deck","BoatDock_Deck","BoatHead_Deck"} do
 local base=art.Docks:FindFirstChild(n)
 if base and base:IsA("BasePart") then
  local size=base.Size;local cf=base.CFrame
  local alongZ=size.Z>=size.X
  local length=if alongZ then size.Z else size.X
  local width=if alongZ then size.X else size.Z
  local count=math.ceil(length/3)
  local top=cf.Position.Y+size.Y/2
  base.Size=Vector3.new(size.X,math.max(.2,size.Y-.35),size.Z)
  base.CFrame=cf*CFrame.new(0,-.175,0);base.Color=dark;base.Material=Enum.Material.Wood
  for i=1,count do
   local off=-length/2+(i-.5)*length/count
   local pos=if alongZ then cf*CFrame.new(0,top-cf.Position.Y-.175,off) else cf*CFrame.new(off,top-cf.Position.Y-.175,0)
   local sz=if alongZ then Vector3.new(width,.35,length/count-.12) else Vector3.new(length/count-.12,.35,width)
   part(docks,"DeckBoard",sz,pos,wood[(i%3)+1],Enum.Material.WoodPlanks,false)
  end
  for i=0,math.floor(length/18) do
   local off=-length/2+2+i*(length-4)/math.max(1,math.floor(length/18))
   for _,side in {-1,1} do
    local p=if alongZ then cf:PointToWorldSpace(Vector3.new(side*(width/2-.5),0,off)) else cf:PointToWorldSpace(Vector3.new(off,0,side*(width/2-.5)))
    part(docks,"MooringPost",Vector3.new(1,4,1),CFrame.new(p.X,3.3,p.Z),dark,Enum.Material.Wood,true)
    part(docks,"PostCap",Vector3.new(1.2,.35,1.2),CFrame.new(p.X,5.45,p.Z),brass,Enum.Material.Metal,false)
   end
  end
 end
 task.wait()
end
-- Individual showcase pools stay inside their assigned plots.
local pools=group("ShowcaseRims")
for _,p in art.Plots:GetDescendants() do
 if p:IsA("BasePart") and string.find(p.Name,"_Showcase_") then
  p.Color=rgb(45,149,160);p.Material=Enum.Material.SmoothPlastic
  local x,z=p.Position.X,p.Position.Z
  for _,s in {-1,1} do
   part(pools,"Rim",Vector3.new(12.8,.65,.65),CFrame.new(x,3.38,z+s*6.1),cream,Enum.Material.Sandstone,false)
   part(pools,"Rim",Vector3.new(.65,.65,11.6),CFrame.new(x+s*6.1,3.38,z),cream,Enum.Material.Sandstone,false)
  end
 end
end
-- Grounded, bent palms with folded fronds.
local palms=group("CoastalPalms")
local spots={{-270,-270,2.8},{-260,-250,2.8},{-250,-235,2.8},
 {-135,-365,2.8},{-50,-375,2.8},{-20,-370,2.8},{40,-380,2.8},{65,-378,2.8},
 {110,-382,2.8},{150,-390,2.8},{180,-410,2.8},{425,-426,2.8},
 {445,-405,2.8},{500,-390,2.8},{555,-375,2.8},{600,-350,2.8},{650,-330,2.8},
 {730,-275,2.8},{750,-255,2.8},{740,-235,2.8},{250,-150,2.8},{280,-130,2.8},{315,-145,3.0}}
local leaf={rgb(56,126,72),rgb(76,149,78),rgb(103,165,79)}
for i,s in spots do
 local f=Instance.new("Folder");f.Name="Palm_"..i;f.Parent=palms
 local base=Vector3.new(s[1],s[3]-.3,s[2]);local angle=i*2.39996
 local bend=Vector3.new(math.cos(angle),0,math.sin(angle))*(2+i%3)
 local height=19+i%5*1.6
 local prev=base
 for j=1,5 do
  local t=j/5;local next=base+Vector3.new(0,height*t,0)+bend*t*t
  beam(f,"Trunk",prev,next,2.1-.95*t,wood[1],Enum.Material.Wood,true)
  prev=next
 end
 for j=0,6 do
  local a=angle+j*math.pi*2/7;local dir=Vector3.new(math.cos(a),0,math.sin(a))
  local side=Vector3.new(-dir.Z,0,dir.X);local length=8+(i+j)%4
  local mid=prev+dir*length*.48+Vector3.new(0,2.2,0)
  local tip=prev+dir*length+Vector3.new(0,-2.8,0)
  local l=mid+side*1.7-Vector3.new(0,.75,0);local r=mid-side*1.7-Vector3.new(0,.75,0)
  local col=leaf[(i+j)%3+1]
  triangle(f,"Frond",prev,l,mid,col,Enum.Material.Grass)
  triangle(f,"Frond",prev,mid,r,col,Enum.Material.Grass)
  triangle(f,"Frond",mid,l,tip,col,Enum.Material.Grass)
  triangle(f,"Frond",r,mid,tip,col,Enum.Material.Grass)
 end
 task.wait()
end
-- Irregular shore outcrops, away from casting heads and plot entrances.
local rocks=group("ShoreRocks")
local stone={rgb(103,116,108),rgb(124,132,116),rgb(91,105,103)}
local rockSpots={{-300,-275},{-286,-225},{-240,-320},{-100,-397},{120,-420},
 {205,-471},{405,-468},{520,-419},{680,-342},{785,-275},{775,-226},{350,-135},{200,-147}}
for i,s in rockSpots do
 local f=Instance.new("Folder");f.Name="Outcrop_"..i;f.Parent=rocks
 for k=0,2 do
  local x=s[1]+k*4;local z=s[2]+(k%2)*5
  local radius=5-k*1.2;local y=1.2;local top=5+(i+k)%4
  local low={};local high={}
  for j=0,5 do
   local a=j*math.pi/3+i;local r=radius*(.85+(j%3)*.1)
   table.insert(low,Vector3.new(x+math.cos(a)*r,y-2,z+math.sin(a)*r))
   table.insert(high,Vector3.new(x+math.cos(a)*r*.55,top+(j%2)*.7,z+math.sin(a)*r*.55))
  end
  local col=stone[(i+k)%3+1]
  for j=1,6 do local n=j%6+1
   triangle(f,"RockFace",low[j],low[n],high[n],col,Enum.Material.Slate)
   triangle(f,"RockFace",low[j],high[n],high[j],col,Enum.Material.Slate)
   triangle(f,"RockCap",high[j],high[n],Vector3.new(x,top+.5,z),col,Enum.Material.Slate)
  end
 end
 task.wait()
end
return {parts=#art:GetDescendants(),palms=#spots,rockClusters=#rockSpots,path=art:GetFullName()}
