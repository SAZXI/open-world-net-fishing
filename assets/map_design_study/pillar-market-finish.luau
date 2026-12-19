--!strict
-- Finish the carved Sunken Reach market after the cave surfaces are staged.
local art=game:GetService("ServerStorage").HorizonBlockout_Staging.SunkenReach.Art_ShopInPillar
local cave=art.PillarCave
assert(not cave:FindFirstChild("MarketFittings"))
local f=Instance.new("Folder");f.Name="MarketFittings";f.Parent=cave
local u=Vector3.new(50,0,70).Unit
local base=Vector3.new(800,0,-3750)
local function at(distance: number,y: number): Vector3 return base+u*distance+Vector3.new(0,y,0) end
local function frame(distance: number,y: number): CFrame return CFrame.lookAt(at(distance,y),at(distance+1,y)) end
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local stone=rgb(82,102,110)
local wood=rgb(151,96,57)
local gold=rgb(224,172,79)
local dark=rgb(42,65,76)
local cream=rgb(239,215,164)
local function part(n: string,size: Vector3,cf: CFrame,col: Color3,solid: boolean): Part
 local p=Instance.new("Part");p.Name=n;p.Size=size;p.CFrame=cf;p.Anchored=true
 p.Color=col;p.Material=Enum.Material.SmoothPlastic;p.CanCollide=solid;p.CanTouch=false;p.CanQuery=solid;p.Parent=f;return p
end
part("CaveFloor",Vector3.new(24,.5,68),frame(52,2.85),stone,true)
for i=0,22 do
 local dist=18+(i+.5)*68/23
 part("WalkwayBoard",Vector3.new(19,.12,68/23-.09),frame(dist,3.16),if i%3==0 then rgb(175,116,67) else wood,false)
end
local cf=frame(29,3.23)
part("Counter",Vector3.new(13,2.8,3),cf*CFrame.new(0,1.4,-3),wood,true)
part("CounterTop",Vector3.new(14,.45,3.5),cf*CFrame.new(0,2.9,-3),cream,true)
for _,x in {-7.5,7.5} do
 part("TimberPost",Vector3.new(.8,10,.8),cf*CFrame.new(x,5,-2),dark,true)
end
local sign=part("MarketSign",Vector3.new(13,2.5,.6),cf*CFrame.new(0,9,-2),dark,false)
local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Front;gui.CanvasSize=Vector2.new(520,100);gui.Parent=sign
local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
label.Text="SUNKEN REACH";label.TextColor3=cream;label.Font=Enum.Font.GothamBold;label.TextScaled=true;label.Parent=gui
for _,x in {-9,9} do
 for _,dist in {32,47} do
  local c=frame(dist,10)*CFrame.new(x,0,0)
  part("LanternMount",Vector3.new(.9,2,.9),c,dark,false)
  local glow=part("Lantern",Vector3.new(.65,1.2,.65),c*CFrame.new(0,0,-.3),gold,false)
  glow.Material=Enum.Material.Neon
  local light=Instance.new("PointLight");light.Color=gold;light.Brightness=1.5;light.Range=15;light.Shadows=true;light.Parent=glow
 end
end
return {parts=#f:GetDescendants(),path=f:GetFullName()}
