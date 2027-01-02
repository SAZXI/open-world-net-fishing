--!strict
-- Studio Edit. Merge the generated native facets into small, persistent terrain patches.
-- Supply SOURCE and TARGET. Original facets are kept until the output is checked.
local geometry=game:GetService("GeometryService")
local storage=game:GetService("ServerStorage")
local stage=storage:FindFirstChild("NativeTerrainBaked") or Instance.new("Folder")
stage.Name="NativeTerrainBaked"
stage.Parent=storage
assert(not stage:FindFirstChild(TARGET))
local output=Instance.new("Folder")
output.Name=TARGET
output.Parent=stage
local groups:{[string]:{BasePart}}={}
local span=48
for _,p in SOURCE:GetChildren() do
	if not p:IsA("BasePart") then continue end
	local key=math.floor(p.Position.X/span)..":"..math.floor(p.Position.Z/span)
	groups[key]=groups[key] or {}
	table.insert(groups[key],p)
end
local count,failed,processed=0,0,0
for key,parts in groups do
	local result:{BasePart}?=nil
	if #parts>1 then
		local others=table.clone(parts)
		table.remove(others,1)
		local ok,res=pcall(function()
			return geometry:UnionAsync(parts[1],others,{
				SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Default,
			})
		end)
		if ok and #res>0 then result=res :: any end
	end
	if result then
		for _,p in result do
			p.Name="TerrainPatch_"..key
			p.Anchored=true;p.CanTouch=false;p.CastShadow=false
			if p:IsA("PartOperation") then p.UsePartColor=false end
			p.Parent=output
			count+=1
		end
	else
		if #parts>1 then failed+=1 end
		for _,p in parts do
			local copy=p:Clone()
			copy.Parent=output
			count+=1
		end
	end
	processed+=1
	if processed%12==0 then task.wait() end
end
return {stage=output:GetFullName(),parts=count,unmergedGroups=failed,groups=processed}
