--!strict
-- Studio Edit only. Refine the flowers created by add_sunny_meadow_patches.
local RunService=game:GetService("RunService")
assert(not RunService:IsRunning())
local root=workspace.SunnyIsland:FindFirstChild("MeadowPatches")
assert(root and not root:GetAttribute("FlowerDetailRefined"))
local function make(parent: Instance,name: string,size: Vector3,cf: CFrame,color: Color3,wedge: boolean): BasePart
	local p: BasePart=if wedge then Instance.new("WedgePart") else Instance.new("Part")
	p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color
	p.Material=Enum.Material.SmoothPlastic; p.Anchored=true
	p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
	p.Parent=parent
	return p
end
local count=0
for _,group in root:GetChildren() do
	local stems: {BasePart}={}
	local oldPetals: {BasePart}={}
	for _,p in group:GetChildren() do
		if p:IsA("BasePart") and p.Name=="FlowerStem" then table.insert(stems,p) end
		if p:IsA("BasePart") and p.Name=="FlowerPetal" then table.insert(oldPetals,p) end
	end
	-- Only replace petals from our own meadow groups.
	if #stems~=2 or #oldPetals~=6 then continue end
	local color=oldPetals[1].Color
	for _,p in oldPetals do p:Destroy() end
	for j,stem in stems do
		local top=stem.Position+Vector3.yAxis*(stem.Size.Y/2)
		for k=0,4 do
			local a=k*math.pi*2/5+j
			make(group,"FlowerPetal",Vector3.new(0.2,0.065,0.12),CFrame.new(top)*CFrame.Angles(0,a,0)*CFrame.Angles(0,0,0.23)*CFrame.new(0.12,0,0),color,true)
		end
		local center=make(group,"FlowerCenter",Vector3.new(0.12,0.09,0.12),CFrame.new(top),Color3.fromRGB(185,137,58),false)
		if center:IsA("Part") then center.Shape=Enum.PartType.Ball end
		for k=0,1 do
			local a=j+k*math.pi
			make(group,"FlowerLeaf",Vector3.new(0.28,0.055,0.13),CFrame.new(top-Vector3.yAxis*stem.Size.Y*0.65)*CFrame.Angles(0,a,0)*CFrame.Angles(0,0,0.45)*CFrame.new(0.11,0,0),Color3.fromRGB(104,136,72),true)
		end
		count+=1
	end
end
root:SetAttribute("FlowerDetailRefined",true)
return count
