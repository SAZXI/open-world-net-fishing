--!strict
-- Opt in per Studio session with the Workspace attribute VisibleFishPrototype.
local RunService = game:GetService("RunService")

return table.freeze({
	Enabled = RunService:IsStudio() and workspace:GetAttribute("VisibleFishPrototype") == true,
	SpeciesIds = table.freeze({ "Minnow" }),
	ZoneId = "SunnyIsland",
	MaxRecords = 12,
	MaxClientVisuals = 12,
	VisualRange = 100,
	-- Allow for client interpolation and the visual update cadence at the net edge.
	ClaimInset = 0.25,
})
