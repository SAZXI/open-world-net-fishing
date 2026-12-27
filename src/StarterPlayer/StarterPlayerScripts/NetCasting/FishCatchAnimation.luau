--!strict
-- Cosmetic fish motion from the bite position to the net.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rig = require(script.Parent:WaitForChild("FishVisualRigUtil"))

type Motion = {
	handle: Rig.RiggedFishHandle,
	from: Vector3,
	to: Vector3,
	started: number,
	duration: number,
	flopSpeed: number,
}

local Animation = {}
local active: { Motion } = {}
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil
local MAX_ACTIVE = 8

local function update()
	local now = os.clock()
	for i = #active, 1, -1 do
		local motion = active[i]
		local t = math.clamp((now - motion.started) / motion.duration, 0, 1)
		if t >= 1 or not motion.handle.model.Parent then
			Rig.DestroyHandle(motion.handle)
			table.remove(active, i)
			continue
		end
		local travel = t * t * (3 - 2 * t)
		local delta = motion.to - motion.from
		local horizontal = Vector3.new(delta.X, 0, delta.Z)
		local dir = if horizontal.Magnitude > 0.01 then horizontal.Unit else Vector3.new(0, 0, -1)
		local height = math.clamp(horizontal.Magnitude * 0.28 + 1.8, 1.8, 4)
		local pos = motion.from:Lerp(motion.to, travel) + Vector3.new(0, math.sin(math.pi * t) * height, 0)
		local rise = delta.Y * 6 * t * (1 - t) + math.cos(math.pi * t) * math.pi * height
		local forward = math.max(0.35, horizontal.Magnitude * 6 * t * (1 - t))
		local pitch = math.clamp(math.atan2(rise, forward), math.rad(-65), math.rad(65))
		local yaw = math.atan2(-dir.X, -dir.Z)
		-- Let the body leave and enter the net without a sudden pitch change.
		local envelope = math.sin(math.pi * t) ^ 2
		local roll = envelope * math.sin(t * math.pi * 3) * math.rad(28)
		local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch * envelope, 0, roll)
		if t > 0.12 then Rig.CrossfadeMode(motion.handle, "Flop", 0.18) end
		local speed = 0.12 + envelope * 1.1
		local track = motion.handle.flopTrack
		if track and math.abs(speed - motion.flopSpeed) > 0.04 then
			track:AdjustSpeed(speed)
			motion.flopSpeed = speed
		end
		motion.handle.rootPart.CFrame = Rig.ToMeshCFrame(cf)
		Rig.SetTransparency(motion.handle, math.clamp((t - 0.72) / 0.28, 0, 1))
		Rig.UpdateMutationVisuals(motion.handle, now, i * 0.2)
	end
	if #active == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

function Animation.Play(from: Vector3, target: Vector3, fishId: string, mutations: { string }?)
	if GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true then return end
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - from).Magnitude > 110 or #active >= MAX_ACTIVE then return end
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "FishCatchMotion"
		folder.Parent = workspace
	end
	local handle = Rig.CloneHeroFish(fishId, 0.72, folder, "CaughtFish", true)
	if not handle then return end
	Rig.ApplyMutationVisuals(handle, mutations)
	Rig.SetSwimSpeed(handle, 1.6)
	local delta = target - from
	local flat = Vector3.new(delta.X, 0, delta.Z)
	local yaw = if flat.Magnitude > 0.01 then math.atan2(-flat.X, -flat.Z) else 0
	handle.rootPart.CFrame = Rig.ToMeshCFrame(CFrame.new(from + Vector3.new(0, -0.35, 0)) * CFrame.Angles(0, yaw, 0))
	table.insert(active, {
		handle = handle, from = from + Vector3.new(0, -0.35, 0),
		to = target + Vector3.new(0, 0.25, 0), started = os.clock(), duration = 0.72, flopSpeed = 1,
	})
	if not connection then connection = RunService.RenderStepped:Connect(update) end
end

function Animation.PlayPayload(payload: any)
	if typeof(payload) ~= "table" or typeof(payload.catchPos) ~= "Vector3" then return end
	local motion = payload.catchMotion
	if typeof(motion) ~= "table" or typeof(motion.target) ~= "Vector3" or typeof(motion.fishId) ~= "string" then return end
	local mutations: { string } = {}
	if typeof(motion.mutations) == "table" then
		for _, id in ipairs(motion.mutations) do
			if typeof(id) == "string" and #mutations < 2 then table.insert(mutations, id) end
		end
	end
	Animation.Play(payload.catchPos, motion.target, motion.fishId, mutations)
end

return Animation
