--!strict
-- Short, local accents drawn from each net's existing woven motif.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Designs = require(script.Parent:WaitForChild("NetVisualDesigns"))
local Motifs = require(script.Parent:WaitForChild("NetVisualMotifs"))

export type Phase = "Cast" | "Impact" | "Bite" | "Haul"
local NetThemeVfx = {}
local active = 0

type Motion = { turn: number, rise: number, time: number }
-- Rotation is in radians. Rise is strongest on the lifted accents.
local motion: { [string]: Motion } = {
	Twine = { turn = 0, rise = 0.08, time = 1.10 },
	Rope = { turn = 0.18, rise = 0.10, time = 1.05 },
	Reed = { turn = -0.12, rise = 0.24, time = 1.08 },
	Bamboo = { turn = 0.10, rise = 0.20, time = 0.95 },
	Iron = { turn = 0, rise = 0.04, time = 0.85 },
	Steel = { turn = 0.30, rise = 0.12, time = 0.82 },
	Silver = { turn = -0.35, rise = 0.22, time = 1.12 },
	LanternNet = { turn = 0.05, rise = 0.65, time = 1.25 },
	NightNet = { turn = -0.55, rise = 0.28, time = 1.20 },
	TideNet = { turn = 0.72, rise = 0.16, time = 1.00 },
	MagnetNet = { turn = -0.80, rise = 0.08, time = 0.90 },
	StormNet = { turn = 0.90, rise = 0.18, time = 0.72 },
	BubbleNet = { turn = 0.12, rise = 0.85, time = 1.15 },
	ChainNet = { turn = -0.25, rise = 0.06, time = 0.88 },
	GoldenNet = { turn = 0.40, rise = 0.38, time = 1.10 },
}

local function segmentFrame(a: Vector3, b: Vector3): CFrame
	local middle = (a + b) * 0.5
	return CFrame.lookAt(middle, b)
end

function NetThemeVfx.Emit(parent: Instance, netId: string, phase: Phase, position: Vector3, radius: number, tint: Color3)
	local design = Designs[netId]
	if not design or active >= 6 then return end
	local paths = Motifs[design.style]
	if not paths then return end
	active += 1
	local folder = Instance.new("Folder")
	folder.Name = "NetAccent_" .. netId .. "_" .. phase
	folder.Parent = parent
	local movement = motion[netId] or motion.Twine
	local duration = (if phase == "Impact" then 0.72 elseif phase == "Haul" then 0.62 else 0.42) * movement.time
	local startRadius = math.max(0.25, radius * (if phase == "Impact" then 0.55 else 0.20))
	local endRadius = math.max(startRadius * 1.1, radius * (if phase == "Impact" then 1.18 else 0.55))
	local maxSegments = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 12 else 18
	local pathSegments = 0
	for _, path in paths do pathSegments += math.max(0, #path - 1) end
	local count = if phase == "Impact" then math.clamp(math.floor(maxSegments / math.max(1, pathSegments)), 1, 3) else 1
	local made = 0
	local color = tint
	for i = 1, count do
		local angle = (i - 1) * math.pi * 2 / count + 0.25
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local startCenter = position + direction * startRadius
		local endCenter = position + direction * endRadius
		local rotation = CFrame.Angles(0, -angle + math.pi / 2, 0)
		local endRotation = rotation * CFrame.Angles(0, movement.turn, 0)
		for _, path in paths do
			for j = 1, #path - 1 do
				if made >= maxSegments then break end
				local a, b = path[j], path[j + 1]
				local function point(p: Vector2, center: Vector3, scale: number, frame: CFrame): Vector3
					return center + frame:VectorToWorldSpace(Vector3.new(p.X * scale, 0, p.Y * scale))
				end
				local scale0 = startRadius * (if count > 1 then 0.26 else 0.65)
				local scale1 = endRadius * (if count > 1 then 0.26 else 0.65)
				local p0, p1 = point(a, startCenter, scale0, rotation), point(b, startCenter, scale0, rotation)
				local lift = if phase == "Haul" or phase == "Cast" then movement.rise else movement.rise * 0.12
				local q0 = point(a, endCenter, scale1, endRotation) + Vector3.new(0, lift, 0)
				local q1 = point(b, endCenter, scale1, endRotation) + Vector3.new(0, lift, 0)
				if (p1 - p0).Magnitude < 0.001 or (q1 - q0).Magnitude < 0.001 then continue end
				local part = Instance.new("Part")
				part.Name = "WovenAccent"
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				part.Material = Enum.Material.Neon
				part.Color = color
				part.Size = Vector3.new(0.045, 0.035, (p1 - p0).Magnitude)
				part.CFrame = segmentFrame(p0, p1)
				part.Transparency = 0.38
				part.Parent = folder
				TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = segmentFrame(q0, q1),
					Size = Vector3.new(0.025, 0.025, (q1 - q0).Magnitude),
					Transparency = 1,
				}):Play()
				made += 1
			end
		end
	end
	Debris:AddItem(folder, duration + 0.15)
	task.delay(duration + 0.15, function() active = math.max(0, active - 1) end)
end

return NetThemeVfx
