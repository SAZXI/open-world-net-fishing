--!strict
-- Run in Studio Edit to create an isolated review gallery. Clone the models to place them.
local name="SunnyTreeReview_10_12"
assert(not workspace:FindFirstChild(name),"Tree review already exists")
local root=Instance.new("Folder");root.Name=name
local function part(parent: Instance,label: string,size: Vector3,cf: CFrame,color: Color3): Part
    local p=Instance.new("Part");p.Name=label;p.Size=size;p.CFrame=cf;p.Color=color
    p.Material=Enum.Material.SmoothPlastic;p.Anchored=true;p.CanTouch=false;p.CanQuery=false;p.CanCollide=false;p.Parent=parent
    return p
end
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
-- Two thin wedges form a triangle. The surface is flat shaded.
local function face(parent: Instance,a: Vector3,b: Vector3,c: Vector3,color: Color3)
    if (a-b).Magnitude>(b-c).Magnitude and (a-b).Magnitude>=(c-a).Magnitude then a,b,c=c,a,b
    elseif (c-a).Magnitude>(b-c).Magnitude and (c-a).Magnitude>(a-b).Magnitude then a,b,c=b,c,a end
    local back=(c-b).Unit;local foot=b+back*(a-b):Dot(back)
    local h=(a-foot).Magnitude;if h<.035 then return end
    local up=(a-foot).Unit;local right=up:Cross(back).Unit
    local function half(p: Vector3,q: Vector3,flip: boolean)
        local len=(q-p).Magnitude;if len<.035 then return end
        local w=Instance.new("WedgePart");w.Name="Facet";w.Size=Vector3.new(.12,h,len)
        local center=(p+q)/2+up*h/2-right*.06
        w.CFrame=if flip then CFrame.fromMatrix(center,-right,up,-back) else CFrame.fromMatrix(center,right,up,back)
        w.Color=color;w.Material=Enum.Material.SmoothPlastic;w.Anchored=true
        w.CanCollide=false;w.CanTouch=false;w.CanQuery=false;w.Parent=parent
    end
    half(b,foot,false);half(foot,c,true)
end
local bark=rgb(151,113,77);local barkLight=rgb(184,143,96);local barkDark=rgb(119,87,60)
local leafDark=rgb(49,111,69);local leafMid=rgb(69,139,78);local leafLight=rgb(105,161,87)
local goldGreen=rgb(145,160,83)
local function model(label: string,p: Vector3): Model
    local m=Instance.new("Model");m.Name=label;m.Parent=root
    local pivot=part(m,"Pivot",Vector3.new(.2,.2,.2),CFrame.new(p),bark);pivot.Transparency=1
    m.PrimaryPart=pivot;return m
end
local function rings(parent: Instance,rows: {{Vector3}},colors: {Color3})
    for k=1,#rows-1 do
        for i=1,#rows[k] do
            local j=i%#rows[k]+1
            face(parent,rows[k][i],rows[k][j],rows[k+1][j],colors[k] or colors[#colors])
            face(parent,rows[k][i],rows[k+1][j],rows[k+1][i],colors[k] or colors[#colors])
        end
    end
end
local function trunk(parent: Instance,p: Vector3,h: number,lean: Vector3)
    local rows: {{Vector3}}={};local cols: {Color3}={}
    for n=0,7 do
        local t=n/7;local center=p+lean*(t*t*.65+t*.35)+Vector3.new(0,h*t,0)
        local r=1.1*(1-.52*t)+.38*math.exp(-t*18)
        for band=0,1 do
            local row: {Vector3}={}
            for i=0,6 do
                local a=i*math.pi*2/7
                table.insert(row,center+Vector3.new(math.cos(a)*r*(if band==0 then 1 else 1.045),if band==0 then 0 else .17,math.sin(a)*r*(if band==0 then 1 else 1.045)))
            end
            table.insert(rows,row);table.insert(cols,if band==0 then barkLight else barkDark)
        end
    end
    rings(parent,rows,cols)
    return p+lean+Vector3.new(0,h+.17,0)
end
local function frond(parent: Instance,p: Vector3,angle: number,len: number,lift: number,droop: number,bright: boolean)
    local d=Vector3.new(math.cos(angle),0,math.sin(angle));local side=Vector3.new(-d.Z,0,d.X)
    local function mid(t: number): Vector3
        return p+d*len*t+Vector3.new(0,lift*math.sin(math.pi*t)-droop*t*t,0)
    end
    for k=0,3 do
        local a,b=mid(k/4),mid((k+1)/4)
        face(parent,a-side*.16,b-side*.10,b+side*.10,leafMid)
        face(parent,a-side*.16,b+side*.10,a+side*.16,leafLight)
    end
    -- Paired, folded leaflets leave a readable fringe along each curved stem.
    for k=1,4 do
        local t=.08+k*.16
        for _,sign in {-1,1} do
            local a=mid(t);local spread=len*.20*math.sin(math.pi*t)^.65
            local tip=mid(math.min(1,t+.24))+side*sign*spread-Vector3.new(0,spread*.46,0)
            local rib=a:Lerp(tip,.53)+Vector3.new(0,spread*.18,0)
            local l=a:Lerp(tip,.45)-d*len*.075
            local r=a:Lerp(tip,.45)+d*len*.075
            face(parent,a,l,rib,if bright then leafLight else leafMid)
            face(parent,l,tip,rib,if bright then leafLight else leafMid)
            face(parent,a,rib,r,leafDark);face(parent,rib,tip,r,leafDark)
        end
    end
end
local function fruit(parent: Instance,p: Vector3,r: number)
    local rows: {{Vector3}}={}
    for k=1,3 do
        local row: {Vector3}={};local rad=({.46,1,.45})[k];local y=({-1,0,1})[k]*r
        for i=0,5 do local a=i*math.pi/3;table.insert(row,p+Vector3.new(math.cos(a)*r*rad,y,math.sin(a)*r*rad)) end
        table.insert(rows,row)
    end
    rings(parent,rows,{barkDark,goldGreen})
end
local tall=model("01_CovePalm",Vector3.new(-42,100,0))
local a=trunk(tall,Vector3.new(-42,100,0),18,Vector3.new(3.8,0,-1.2))
for i=0,9 do frond(tall,a,i*math.pi*2/10,8.4+(i%3)*.7,2.0+(i%2)*.6,2.3+(i%3)*.45,i%3==0) end
for i=0,2 do local t=i*math.pi*2/3;fruit(tall,a+Vector3.new(math.cos(t)*.8,-.8,math.sin(t)*.8),.48) end
local fan=model("02_ShoreFanPalm",Vector3.new(0,100,0))
local b=trunk(fan,Vector3.new(0,100,0),10,Vector3.new(-1.8,0,.8))
for i=0,6 do
    local ang=i*math.pi*2/7+.2;local d=Vector3.new(math.cos(ang),0,math.sin(ang));local side=Vector3.new(-d.Z,0,d.X)
    local joint=b+d*2.2+Vector3.new(0,1.3+(i%2)*.6,0)
    face(fan,b,joint-side*.22,joint+side*.22,barkLight)
    local rise=(d*.68+Vector3.yAxis*.85).Unit
    for j=0,6 do
        local a=-1.15+j*2.3/7;local z=-1.15+(j+1)*2.3/7;local m=(a+z)/2
        local function radial(t: number,r: number): Vector3
            return joint+(rise*math.cos(t)+side*math.sin(t))*r
        end
        local l=radial(a,2.5);local r=radial(z,2.5)
        local rib=radial(m,2.6)+d*.26
        local outerL=radial(a,3.55);local outerR=radial(z,3.55)
        local tip=radial(m,3.85)+d*.12
        face(fan,joint,l,rib,leafMid);face(fan,joint,rib,r,leafLight)
        face(fan,l,outerL,tip,leafMid);face(fan,l,tip,rib,leafMid)
        face(fan,rib,tip,r,leafLight);face(fan,r,tip,outerR,leafLight)
    end
end
local broad=model("03_CoastalCanopy",Vector3.new(42,100,0))
local base=Vector3.new(42,100,0)
local shade=rgb(66,108,60)
local green=rgb(96,143,64)
local sun=rgb(133,171,74)
local tips=rgb(162,187,93)
-- Curved, tapered wood with differently lit bark facets.
local function wood(points: {Vector3},radii: {number})
    local axis=(points[#points]-points[1]).Unit
    local guide=if math.abs(axis:Dot(Vector3.zAxis))>.9 then Vector3.xAxis else Vector3.zAxis
    local u=axis:Cross(guide).Unit;local v=axis:Cross(u).Unit
    local rows: {{Vector3}}={}
    for k,p in points do
        local row: {Vector3}={}
        for i=0,6 do
            local t=i*math.pi*2/7
            table.insert(row,p+(u*math.cos(t)+v*math.sin(t))*radii[k])
        end
        table.insert(rows,row)
    end
    for k=1,#rows-1 do
        for i=1,7 do
            local j=i%7+1
            local color=({barkLight,bark,bark,barkDark,bark,barkLight,bark})[i]
            face(broad,rows[k][i],rows[k][j],rows[k+1][j],color)
            face(broad,rows[k][i],rows[k+1][j],rows[k+1][i],color)
        end
    end
end
local fork=base+Vector3.new(-.7,5.8,.3)
wood({base-Vector3.yAxis*.25,base+Vector3.new(-.25,2.1,.15),fork,base+Vector3.new(-.4,10.8,-.4)},{1.55,1.0,.73,.3})
for i=0,4 do
    local t=i*math.pi*2/5+.3
    local d=Vector3.new(math.cos(t),0,math.sin(t))
    wood({base+d*.35+Vector3.yAxis*1.15,base+d*1.35+Vector3.yAxis*.3,base+d*2.35-Vector3.yAxis*.1},{.51,.39,.09})
end
local crowns={
    {Vector3.new(-3.4,8.3,.9),3.2},
    {Vector3.new(3.0,9.0,1.0),3.3},
    {Vector3.new(.2,9.0,-3.1),3.0},
    {Vector3.new(-.8,12.0,-.5),2.9},
    {Vector3.new(1.3,11.0,1.6),2.3},
}
local function leaf(origin: Vector3,d: Vector3,side: Vector3,len: number)
    local tip=origin+d*len
    local mid=origin:Lerp(tip,.52)+Vector3.yAxis*len*.14
    local l=origin:Lerp(tip,.48)+side*len*.24
    local r=origin:Lerp(tip,.48)-side*len*.24
    face(broad,origin,l,mid,sun);face(broad,l,tip,mid,tips)
    face(broad,origin,mid,r,green);face(broad,mid,tip,r,sun)
end
for n,entry in crowns do
    local center=base+(entry[1] :: Vector3);local radius=entry[2] :: number
    if n<=3 then
        wood({base+Vector3.new(-.5,3.8+n*.45,.2),center-Vector3.yAxis*1.1,center+Vector3.yAxis*.55},{.62,.36,.16})
    end
    local rows: {{Vector3}}={}
    for k=1,3 do
        local row: {Vector3}={}
        local r=({.42,.65,.35})[k]*radius;local y=({-.35,.9,2.25})[k]
        for i=0,7 do
            local t=i*math.pi/4+n*.65
            local variation=1+.10*math.sin(i*2.7+n*1.8)
            table.insert(row,center+Vector3.new(math.cos(t)*r*variation,y+.25*math.sin(i*2+n),math.sin(t)*r*variation))
        end
        table.insert(rows,row)
    end
    rings(broad,rows,{shade,green})
    local tip=center+Vector3.new(.15,3.05,-.1)
    for i=1,8 do
        face(broad,rows[3][i],rows[3][i%8+1],tip,if (i+n)%3==0 then tips else sun)
        face(broad,rows[1][i%8+1],rows[1][i],center-Vector3.yAxis*.85,shade)
    end
    -- Folded sprays overlap across the crown and hang over its edges.
    for i=0,7 do
        local t=i*math.pi/4+n*.72
        local out=Vector3.new(math.cos(t),0,math.sin(t))
        local side=Vector3.new(-out.Z,0,out.X)
        local start=center+out*radius*.52+Vector3.yAxis*(.8+.22*math.sin(i*2+n))
        for j=-2,2 do
            local dir=(out*.85+side*j*.46+Vector3.yAxis*(-.18+.12*(2-math.abs(j)))).Unit
            leaf(start,dir,side,1.7+(2-math.abs(j))*.25)
        end
        local lower=center+out*radius*.42+Vector3.yAxis*.15
        for j=-1,1 do
            local dir=(out+side*j*.58-Vector3.yAxis*.42).Unit
            leaf(lower,dir,side,1.65)
        end
        if i%2==0 then
            local upper=center+out*radius*.23+Vector3.yAxis*2.1
            for j=-1,1 do
                local dir=(out+side*j*.7+Vector3.yAxis*.16).Unit
                leaf(upper,dir,side,1.4)
            end
        end
    end
end
local platform=part(root,"ReviewPlatform",Vector3.new(124,1,32),CFrame.new(0,99.5,0),rgb(98,126,114))
for _,entry in {{tall,"Cove Palm",24},{fan,"Shore Fan Palm",18},{broad,"Coastal Canopy",18}} do
    local m=entry[1] :: Model
    local gui=Instance.new("BillboardGui");gui.Name="ReviewLabel";gui.Adornee=m.PrimaryPart
    gui.StudsOffsetWorldSpace=Vector3.new(0,entry[3] :: number,0);gui.Size=UDim2.fromOffset(150,32)
    gui.AlwaysOnTop=true;gui.Parent=m
    local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1)
    label.BackgroundColor3=rgb(32,56,51);label.TextColor3=rgb(242,230,196)
    label.Text=entry[2] :: string;label.TextSize=16;label.Font=Enum.Font.GothamBold;label.Parent=gui
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,6);corner.Parent=label
end
for _,x in {-42,0,42} do
    local marker=part(root,"Label",Vector3.new(25,.2,3.5),CFrame.new(x,100.2,12),rgb(60,83,78))
    local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Top;gui.Parent=marker
    local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
    label.Text=if x==-42 then "Cove Palm" elseif x==0 then "Shore Fan Palm" else "Coastal Canopy"
    label.TextColor3=rgb(238,231,204);label.TextScaled=true;label.Parent=gui
end
-- Keep the review gallery beyond the playable world bounds.
for _,p in root:GetDescendants() do
    if p:IsA("BasePart") then p.CFrame=p.CFrame+Vector3.new(0,0,1200) end
end
root.Parent=workspace
return {name=root.Name,descendants=#root:GetDescendants()}
