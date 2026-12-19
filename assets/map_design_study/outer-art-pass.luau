--!strict
-- Step 9.3. Edit-mode art copies, preserving the blockouts.
local stage=game:GetService("ServerStorage").HorizonBlockout_Staging
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local stone={rgb(76,98,108),rgb(90,112,118),rgb(105,123,124),rgb(117,133,130)}
local grass={rgb(89,139,94),rgb(94,145,98),rgb(99,149,101)}
local navy=rgb(42,65,76)
local teal=rgb(39,112,116)
local red=rgb(184,88,62)
local gold=rgb(224,172,79)
local cream=rgb(239,215,164)
local timber=rgb(151,96,57)
local function part(f: Instance,n: string,size: Vector3,cf: CFrame,col: Color3,solid: boolean): Part
 local p=Instance.new("Part");p.Name=n;p.Size=size;p.CFrame=cf;p.Anchored=true
 p.Color=col;p.Material=Enum.Material.SmoothPlastic;p.CanCollide=solid;p.CanTouch=false;p.CanQuery=solid;p.Parent=f
 return p
end
local function face(f: Instance,a: Vector3,b: Vector3,c: Vector3,col: Color3)
 if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
 elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
 local back=(c-b).Unit;local foot=b+back*(a-b):Dot(back);local h=(a-foot).Magnitude
 if h<.1 then return end
 local up=(a-foot).Unit;local right=up:Cross(back).Unit
 if right.Y<0 then b,c=c,b;back=(c-b).Unit;foot=b+back*(a-b):Dot(back);up=(a-foot).Unit;right=up:Cross(back).Unit end
 local function half(p: Vector3,q: Vector3,flip: boolean)
  local len=(q-p).Magnitude;if len<.1 then return end
  local w=Instance.new("WedgePart");w.Name="StoneFacet";w.Anchored=true;w.Size=Vector3.new(.24,h,len)
  local center=(p+q)/2+up*h/2-right*.12
  w.CFrame=if flip then CFrame.fromMatrix(center,-right,up,-back) else CFrame.fromMatrix(center,right,up,back)
  w.Color=col;w.Material=Enum.Material.SmoothPlastic;w.CanCollide=false;w.CanTouch=false;w.CanQuery=false;w.Parent=f
 end
 half(b,foot,false);half(foot,c,true)
end
local function rock(f: Instance,x: number,y: number,z: number,r: number,h: number,seed: number)
 local low={};local mid={};local top={}
 for j=0,6 do
  local a=j*math.pi*2/7+seed;local s=r*(.84+(j%3)*.11)
  table.insert(low,Vector3.new(x+math.cos(a)*s,y-6,z+math.sin(a)*s*.8))
  table.insert(mid,Vector3.new(x+math.cos(a)*s*.8,y+h*.55,z+math.sin(a)*s*.65))
  table.insert(top,Vector3.new(x+math.cos(a)*s*.4-r*.17,y+h*(.86+(j%2)*.1),z+math.sin(a)*s*.35))
 end
 for j=1,7 do local k=j%7+1
  local col=stone[(j+seed)%3+2]
  face(f,low[j],low[k],mid[k],stone[2]);face(f,low[j],mid[k],mid[j],col)
  face(f,mid[j],mid[k],top[k],col);face(f,mid[j],top[k],top[j],col)
  face(f,top[j],top[k],Vector3.new(x-r*.17,y+h,z),stone[4])
 end
end
local specs={
 {name="Driftshore",x=500,z=-1580,pad=36,east=true,label="DRIFTSHORE MARKET",
  rocks={{290,-1655},{340,-1720},{490,-1740},{590,-1680},{520,-1530},{400,-1520}}},
 {name="DeepReef",x=-594,z=-2700,pad=24,east=false,label="RIFT OUTPOST",
  rocks={{-604,-2730},{-565,-2751},{-530,-2748},{-490,-2733},{-582,-2670}}},
 {name="SunkenReach",x=850,z=-3680,pad=36,east=true,label="REACH SUPPLY",
  rocks={{715,-3780,-23.7},{750,-3840,-50.1},{845,-3830,-16.9},{875,-3780,-9.5},{824,-3708,26.3}}}
}
for _,s in specs do
 local region=stage:FindFirstChild(s.name);assert(region and not region:FindFirstChild("Art_9_3"))
 local art=region.Blockout_8_5:Clone();art.Name="Art_9_3";art.Parent=region
 for _,p in art:GetDescendants() do
  if p:IsA("BasePart") then
   if p:IsA("WedgePart") and string.sub(p.Name,-2)=="_B" and not string.find(p.Parent.Name,"LandingRevision") then
    p.CFrame=p.CFrame+p.CFrame.RightVector*.3
   end
   p.Material=Enum.Material.SmoothPlastic
   local n=p.Name
   if string.find(n,"Column") or string.find(n,"Spur") or string.find(n,"Apron") then
    local y=p.Position.Y
    p.Color=if y<0 then stone[1] elseif y<65 then stone[2] elseif y<160 then stone[3] else stone[2]
   elseif string.find(n,"Land") or string.find(n,"Landing") then
    p.Color=if s.name=="Driftshore" then grass[(#string.gsub(n,"_[AB]$","")%3)+1] else stone[3]
   elseif string.find(n,"Shore") then p.Color=if s.name=="Driftshore" then rgb(204,176,117) else stone[2]
   end
  end
 end
 local detail=Instance.new("Folder");detail.Name="ArtDetails";detail.Parent=art
 local rocks=Instance.new("Folder");rocks.Name="Outcrops";rocks.Parent=detail
 for i,pos in s.rocks do
  local y=pos[3] or 2.8
  rock(rocks,pos[1],y,pos[2],if s.name=="DeepReef" then 3.5 else 6+i%3,4+i%4,i)
  task.wait()
 end
 local prefix=if s.name=="DeepReef" then "DeepRift" else s.name
 for _,suffix in {"_ShopMass","_Roof"} do
  local p=art:FindFirstChild(prefix..suffix,true);if p then p:Destroy() end
 end
 local shop=Instance.new("Folder");shop.Name="Market";shop.Parent=detail
 local origin=CFrame.new(s.x,3,s.z)*CFrame.Angles(0,if s.east then -math.pi/2 else math.pi/2,0)
 local w=if s.pad==24 then 14 else 21
 local d=if s.pad==24 then 10 else 15
 local function block(n: string,size: Vector3,pos: Vector3,col: Color3,solid: boolean): Part
  return part(shop,n,size,origin*CFrame.new(pos),col,solid)
 end
 block("Floor",Vector3.new(w,.4,d),Vector3.new(0,.2,0),timber,true)
 block("Back",Vector3.new(w,7,.7),Vector3.new(0,3.7,d/2-.35),cream,true)
 for _,x in {-w/2+.5,w/2-.5} do
  block("Side",Vector3.new(.7,7,d),Vector3.new(x,3.7,0),timber,true)
  for _,z in {-d/2+.5,d/2-.5} do block("Post",Vector3.new(1,8,1),Vector3.new(x,4,z),navy,true) end
 end
 block("Counter",Vector3.new(w*.68,2.5,2.5),Vector3.new(0,1.5,-d/2+2),timber,true)
 block("CounterTop",Vector3.new(w*.72,.45,3),Vector3.new(0,2.9,-d/2+2),cream,true)
 for _,side in {-1,1} do
  local cf=origin*CFrame.new(0,9,side*d/4)*CFrame.Angles(side*math.atan(4/(d/2)),0,0)
  part(shop,"Roof",Vector3.new(w+3,.6,d/2+2),cf,teal,true)
  for row=0,2 do
   local z=side*(row+.5)*d/6
   local y=11-math.abs(z)*4/(d/2)+.4
   part(shop,"RoofCourse",Vector3.new(w+2,.25,d/6+.2),origin*CFrame.new(0,y,z)*CFrame.Angles(side*math.atan(4/(d/2)),0,0),
    if row%2==0 then rgb(48,126,127) else teal,false)
  end
 end
 local sign=block("Sign",Vector3.new(w*.75,2,.5),Vector3.new(0,7,-d/2-.25),navy,false)
 local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Front;gui.CanvasSize=Vector2.new(500,90);gui.Parent=sign
 local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
 label.Text=s.label;label.TextColor3=cream;label.Font=Enum.Font.GothamBold;label.TextScaled=true;label.Parent=gui
 local docks=Instance.new("Folder");docks.Name="DockBoards";docks.Parent=detail
 for _,p in art:GetDescendants() do
  if p:IsA("Part") and string.find(p.Name,"Dock$") then
   local cf=p.CFrame;local sz=p.Size;local count=math.ceil(sz.Z/3)
   p.Size=Vector3.new(sz.X,sz.Y-.3,sz.Z);p.CFrame=cf*CFrame.new(0,-.15,0);p.Color=navy
   for i=1,count do
    local z=-sz.Z/2+(i-.5)*sz.Z/count
    part(docks,"Board",Vector3.new(sz.X,.3,sz.Z/count-.12),cf*CFrame.new(0,sz.Y/2-.15,z),
     if i%3==0 then rgb(178,120,72) else timber,false)
   end
   for _,side in {-1,1} do for _,endSide in {-1,1} do
    local pos=cf*CFrame.new(side*(sz.X/2-.5),0,endSide*(sz.Z/2-2))
    part(docks,"MooringPost",Vector3.new(1,4,1),pos*CFrame.new(0,1,0),navy,true)
    part(docks,"PostCap",Vector3.new(1.3,.35,1.3),pos*CFrame.new(0,3,0),gold,false)
   end end
  end
 end
 task.wait()
end
return "Outer art staged"
