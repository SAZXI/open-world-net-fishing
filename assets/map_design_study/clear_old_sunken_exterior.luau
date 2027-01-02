--!strict
-- Studio Edit. The sea-stack shell replaces the old exterior around the cave.
-- Keep cave walls, back walls, walkway, and fittings visible and collidable.
local cave=workspace.OuterWaters.SunkenReach.PillarCave
assert(workspace.OuterWaters.SunkenReach:FindFirstChild("SeaStackRock"))
local count=0
for _,p in cave:GetDescendants() do
	if p:IsA("BasePart") and (p.Name:match("^SunkenReach_Column_") or p.Name:match("^SunkenReach_Spur_"))
		and p.Transparency<1 then
		p:SetAttribute("SeaStackOldTransparency",p.Transparency)
		p:SetAttribute("SeaStackOldCollide",p.CanCollide)
		p:SetAttribute("SeaStackOldQuery",p.CanQuery)
		p:SetAttribute("SeaStackOldTouch",p.CanTouch)
		p.Transparency=1;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
		count+=1
	end
end
return count
