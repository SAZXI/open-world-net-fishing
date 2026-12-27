--!strict
-- Authored R15 pose playback. Each client renders the same public fishing events.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Clips = require(script.Parent:WaitForChild("FishingPoseLibrary"))
local NetNetModel = require(script.Parent:WaitForChild("NetNetModel"))
local CastMotion = require(script.Parent:WaitForChild("NetCastMotion"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NetConfig"))
local FishConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FishConfig"))
local CosmeticsConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticsConfig"))

local Controller = {}
type Joint = Motor6D | AnimationConstraint
type Pose = { [string]: { number } }
type Key = { time: number, pose: Pose }
type Clip = { duration: number, loop: boolean, keys: { Key } }
type Session = {
	character: Model, joints: { [string]: Joint }, previous: { [string]: CFrame },
	clip: string, started: number, duration: number, from: Pose?, blend: number,
	target: Vector3?, seated: boolean, strength: number, expires: number?,
	visualYaw: number,
	bundle: NetNetModel.Handle?, bundleId: string?,
	gradeAt: number?, grade: string?,
	challenge: boolean?,
}
local library: { [string]: Clip } = Clips :: any
local sessions: { [number]: Session } = {}
local localPlayer = Players.LocalPlayer
local initialized = false
local names = {
	Waist = "Waist", Neck = "Neck",
	LeftShoulder = "LeftShoulder", RightShoulder = "RightShoulder",
	LeftElbow = "LeftElbow", RightElbow = "RightElbow",
	LeftWrist = "LeftWrist", RightWrist = "RightWrist",
	LeftHip = "LeftHip", RightHip = "RightHip",
	LeftKnee = "LeftKnee", RightKnee = "RightKnee",
	LeftAnkle = "LeftAnkle", RightAnkle = "RightAnkle",
}

local function collect(character: Model): { [string]: Joint }
	local result: { [string]: Joint } = {}
	for _, obj in character:GetDescendants() do
		local normalized = string.gsub(obj.Name, "%s", "")
		if names[normalized] and (obj:IsA("Motor6D") or obj:IsA("AnimationConstraint")) then
			result[normalized] = obj
		end
	end
	return result
end

local function sample(session: Session, now: number): Pose
	local clip = library[session.clip]
	local elapsed = math.max(0, now - session.started)
	local t = if clip.loop then elapsed % clip.duration else math.min(elapsed / session.duration, 1) * clip.duration
	if session.clip == "Cast" or session.clip == "SeatedCast" then
		local phase = math.clamp(elapsed / session.duration, 0, 1)
		-- Match the release pose to the net leaving the hand at 40% of the cast.
		t = CastMotion.PoseTime(phase)
	end
	local keys = clip.keys
	local result: Pose = {}
	for name in keys[1].pose do
		-- Lead with the head, then the body, hands and wrists. Preserve clip endpoints.
		local delay = if name == "Neck" then -0.035
			elseif string.find(name, "Wrist") then 0.045
			elseif string.find(name, "Elbow") then 0.025
			elseif string.find(name, "Shoulder") then 0.012 else 0
		local u = if clip.duration > 0 then t / clip.duration else 0
		local jointTime = if clip.loop then t else math.clamp(t - delay * math.sin(math.pi * u), 0, clip.duration)
		local index = #keys - 1
		for i = 1, #keys - 1 do
			if jointTime <= keys[i + 1].time then index = i; break end
		end
		local a, b = keys[index], keys[index + 1]
		local span = math.max(b.time - a.time, 0.0001)
		local alpha = math.clamp((jointTime - a.time) / span, 0, 1)
		-- Monotone cubic tangents carry momentum through breakdowns.
		local function tangent(k: number, axis: number): number
			if k == 1 or k == #keys then return 0 end
			local before, here, after = keys[k - 1], keys[k], keys[k + 1]
			local left = (here.pose[name][axis] - before.pose[name][axis]) / (here.time - before.time)
			local right = (after.pose[name][axis] - here.pose[name][axis]) / (after.time - here.time)
			if left * right <= 0 then return 0 end
			return 2 * left * right / (left + right)
		end
		local from = if session.from then session.from[name] else nil
		local blend = if session.blend > 0 then math.clamp(elapsed / session.blend, 0, 1) else 1
		blend = blend * blend * (3 - 2 * blend)
		local v = {}
		for axis = 1, 3 do
			local x, y = a.pose[name][axis], b.pose[name][axis]
			local s2, s3 = alpha * alpha, alpha * alpha * alpha
			local value = (2*s3-3*s2+1)*x + (s3-2*s2+alpha)*span*tangent(index, axis)
				+ (-2*s3+3*s2)*y + (s3-s2)*span*tangent(index + 1, axis)
			if session.clip == "NetIdle" or session.clip == "SeatedIdle" then value = 0 end
			if (session.clip == "Haul" or session.clip == "SeatedHaul") and name == "Waist" and axis == 1 then
				local phase = math.clamp(elapsed / session.duration, 0, 1)
				value += (session.strength - 1) * 30 * math.sin(math.pi * phase) ^ 2
			end
			v[axis] = if from then from[axis] + (value - from[axis]) * blend else value
		end
		result[name] = v
	end
	return result
end

local function clearOffsets(session: Session)
	for name, offset in session.previous do
		local joint = session.joints[name]
		if joint and joint.Parent then
			joint.Transform = offset:Inverse() * joint.Transform
		end
	end
	table.clear(session.previous)
end

local function remove(id: number)
	local session = sessions[id]
	if session then
		clearOffsets(session)
		if session.bundle then session.bundle.model:Destroy() end
		sessions[id] = nil
	end
end

local function getSession(id: number): Session?
	local player = Players:GetPlayerByUserId(id)
	local character = if player then player.Character else nil
	if not character then return nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 or humanoid.Health <= 0 then return nil end
	local existing = sessions[id]
	if existing and existing.character == character then return existing end
	remove(id)
	local joints = collect(character)
	if not joints.Waist or not joints.LeftShoulder then return nil end
	local session: Session = {
		character = character, joints = joints, previous = {}, clip = "NetIdle",
		started = os.clock(), duration = 2, from = nil, blend = 0,
		target = nil, seated = false, strength = 1, visualYaw = 0,
	}
	sessions[id] = session
	return session
end

local function play(id: number, clip: string, duration: number?, target: Vector3?, strength: number?)
	local session = getSession(id)
	if not session then return end
	local now = os.clock()
	local humanoid = session.character:FindFirstChildOfClass("Humanoid")
	session.seated = humanoid ~= nil and humanoid.SeatPart ~= nil
	if session.seated then
		if clip == "Cast" then clip = "SeatedCast"
		elseif clip == "Haul" then clip = "SeatedHaul"
		elseif clip == "NetIdle" then clip = "SeatedIdle" end
	end
	if session.clip == clip then
		if target then session.target = target end
		return
	end
	session.from = sample(session, now)
	session.clip = clip
	session.started = now
	session.duration = math.max(duration or library[clip].duration, 0.05)
	session.blend = if clip == "Cast" or clip == "SeatedCast" then 0.06
		elseif clip == "Haul" or clip == "SeatedHaul" then math.min(0.12, session.duration * 0.12) else 0.18
	session.target = if clip == "NetIdle" or clip == "SeatedIdle" then nil else target or session.target
	session.strength = math.clamp(strength or 1, 0.75, 1.2)
	session.expires = nil
end

local function updateBundle(id: number, session: Session, now: number)
	local player = Players:GetPlayerByUserId(id)
	local equipped = if player then player:GetAttribute("EquippedNet") else nil
	local netId = NetConfig.ResolveId(if typeof(equipped) == "string" then equipped else nil) or NetConfig.DefaultNetId
	local elapsed = now - session.started
	local visible = session.clip == "Aim"
		or ((session.clip == "Cast" or session.clip == "SeatedCast") and elapsed < session.duration * CastMotion.ReleaseFraction)
	if not visible then
		if session.bundle then session.bundle.model:Destroy(); session.bundle = nil end
		return
	end
	local left = session.character:FindFirstChild("LeftHand") :: BasePart?
	local right = session.character:FindFirstChild("RightHand") :: BasePart?
	local root = session.character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not left or not right or not root then return end
	local skinId = if player then player:GetAttribute("EquippedNetSkin") else nil
	local bundleKey = netId .. ":" .. tostring(skinId)
	if session.bundle and session.bundleId ~= bundleKey then
		session.bundle.model:Destroy()
		session.bundle = nil
	end
	local created = false
	if not session.bundle then
		local folder = workspace:FindFirstChild("FishingHeldNets")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "FishingHeldNets"
			folder.Parent = workspace
		end
		local skin = if typeof(skinId) == "string" then CosmeticsConfig.Get(skinId) else nil
		local isNetSkin = skin ~= nil and skin.Slot == "netSkin"
		local spec = NetConfig.Get(netId)
		local radius = (if spec then spec.RingDiameter else 6.5) * 0.5
		local camera = workspace.CurrentCamera
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local distance = if camera then (camera.CFrame.Position - (session.target or root.Position)).Magnitude else math.huge
		local lowDetail = id ~= localPlayer.UserId and (touch or distance > 40)
		session.bundle = NetNetModel.Build(folder, netId, radius,
			if isNetSkin and skin then skin.PrimaryColor else nil,
			if isNetSkin and skin then skin.AccentColor else nil,
			if isNetSkin and skin then skin.UseNeonRim == true else false, lowDetail)
		session.bundleId = bundleKey
		created = true
	end
	-- The dominant hand carries the net. A fixed hand-space grip avoids
	-- the bundle sliding between hands as the arms swing.
	local bundle = session.bundle :: NetNetModel.Handle
	local grip = CastMotion.GripFrame(right)
	if created then
		NetNetModel.Pose(bundle, grip, CastMotion.HeldShape(bundle.radius))
	else
		NetNetModel.Move(bundle, grip)
	end
end

function Controller.OnVisual(payload: any)
	if typeof(payload) ~= "table" or typeof(payload.playerId) ~= "number" then return end
	local id, action = payload.playerId, payload.action
	local target = if typeof(payload.targetPos) == "Vector3" then payload.targetPos else nil
	if action == "Cast" then
		play(id, "Cast", if typeof(payload.duration) == "number" then payload.duration else 0.5, target)
		if sessions[id] then sessions[id].challenge = payload.castMode == "Challenge" end
	elseif action == "Splash" then
		play(id, "SoakIdle", nil, target)
	elseif action == "Haul" then
		-- Preview entries are capped at three. Size and count estimate visual effort.
		local count, sizeSum = 0, 0
		if typeof(payload.previewCatches) == "table" then
			for _, item in ipairs(payload.previewCatches) do
				if typeof(item) == "table" then
					local tier = FishConfig.ResolveSizeTier(if typeof(item.sizeTier) == "string" then item.sizeTier else nil)
					count += 1
					sizeSum += (tier.SortOrder - 1) / 4
				end
			end
		end
		local effort = if count > 0 then math.clamp(0.55 * (count - 1) / 2 + 0.45 * sizeSum / count, 0, 1) else 0
		play(id, "Haul", if typeof(payload.duration) == "number" then payload.duration else nil,
			target, 1 + effort * 0.16)
	elseif action == "Cancel" and sessions[id] then
		play(id, "Retrieve", nil, target)
		sessions[id].expires = os.clock() + library.Retrieve.duration + 0.15
	end
end

function Controller.OnGrade(grade: string)
	local session = sessions[localPlayer.UserId]
	if session and (grade == "Perfect" or grade == "Good" or grade == "Miss") then
		session.gradeAt = os.clock()
		session.grade = grade
	end
end

function Controller.Init(remote: RemoteEvent)
	if initialized then return end
	initialized = true
	remote.OnClientEvent:Connect(Controller.OnVisual)
	Players.PlayerRemoving:Connect(function(player) remove(player.UserId) end)
	-- Remove only our previous contribution before the Animator evaluates.
	RunService.PreAnimation:Connect(function()
		for _, session in sessions do clearOffsets(session) end
	end)
	local nextNearbyScan = 0
	RunService.PreSimulation:Connect(function(dt: number)
		local now = os.clock()
		if now >= nextNearbyScan then
			nextNearbyScan = now + 0.75
			local camera = workspace.CurrentCamera
			if camera then
				for _, player in Players:GetPlayers() do
					if player == localPlayer then continue end
					local root = if player.Character then player.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
					local near = root ~= nil and (root.Position - camera.CFrame.Position).Magnitude < 100
					local session = sessions[player.UserId]
					if near and player:GetAttribute("EquippedNet") ~= nil then
						if not session then getSession(player.UserId) end
					elseif session and (session.clip == "NetIdle" or session.clip == "SeatedIdle") then
						remove(player.UserId)
					end
				end
			end
		end
		-- Hovering over water is common while waiting. Keep the ordinary
		-- character idle until a cast is actually accepted.
		local current = sessions[localPlayer.UserId]
		if not current and localPlayer:GetAttribute("EquippedNet") ~= nil
			and localPlayer:GetAttribute("PhotoModeActive") ~= true then
			getSession(localPlayer.UserId)
		elseif current and (current.clip == "NetIdle" or current.clip == "SeatedIdle" or current.clip == "Aim")
			and localPlayer:GetAttribute("PhotoModeActive") == true then
			remove(localPlayer.UserId)
		end
		for id, session in sessions do
			local humanoid = session.character:FindFirstChildOfClass("Humanoid")
			local player = Players:GetPlayerByUserId(id)
			if not player or player.Character ~= session.character or not humanoid or humanoid.Health <= 0
				or (session.expires and now >= session.expires) then
				remove(id)
				continue
			end
			local clip = library[session.clip]
			if not clip.loop and now - session.started >= session.duration then
				if session.clip == "Cast" or session.clip == "SeatedCast" then
					play(id, "SoakIdle")
				elseif session.clip == "Haul" or session.clip == "SeatedHaul" then
					play(id, "NetIdle")
					session.expires = now + 0.65
				elseif session.clip == "Retrieve" then
					play(id, "NetIdle")
				end
			end
			local pose = sample(session, now)
			session.seated = humanoid.SeatPart ~= nil
			local gradePulse = 0
			if session.gradeAt then
				local phase = (now - session.gradeAt) / 0.32
				if phase >= 1 then
					session.gradeAt = nil
				else
					gradePulse = math.sin(math.clamp(phase, 0, 1) * math.pi)
						* (if session.grade == "Perfect" then 1 elseif session.grade == "Good" then 0.5 else -0.4)
				end
			end
			local yaw = 0
			local root = session.character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and session.target then
				local d = root.CFrame:VectorToObjectSpace(session.target - root.Position)
				if Vector2.new(d.X, d.Z).Magnitude > 0.1 then
					yaw = math.clamp(math.atan2(-d.X, -d.Z), -0.65, 0.65)
				end
			end
			-- Keep the look direction continuous through haul and idle transitions.
			session.visualYaw += (yaw - session.visualYaw) * (1 - math.exp(-9 * math.clamp(dt, 0, 0.1)))
			yaw = session.visualYaw
			for name, angles in pose do
				local joint = session.joints[name]
				if not joint or not joint.Parent then continue end
				-- Free idle uses the avatar's normal animation. While the net soaks,
				-- look toward the water and let both arms hang naturally.
				if (session.clip == "NetIdle" or session.clip == "SeatedIdle")
					and now - session.started >= session.blend and math.abs(yaw) < 0.001 then continue end
				if session.clip == "SoakIdle" and now - session.started >= session.blend
					and (string.find(name, "Shoulder") or string.find(name, "Elbow")
						or string.find(name, "Wrist")) then continue end
				local leg = string.find(name, "Hip") or string.find(name, "Knee") or string.find(name, "Ankle")
				-- Keep locomotion and seat contacts under the base Animator's control.
				local moving = humanoid.MoveDirection.Magnitude > 0.1
				if leg and (session.seated or moving or (clip.loop and now - session.started >= session.blend)
					or session.clip == "Aim") then continue end
				local basis = CFrame.identity
				if joint:IsA("Motor6D") then
					basis = joint.C0.Rotation
				elseif joint.Attachment0 then
					basis = joint.Attachment0.CFrame.Rotation
				end
				local turn = if name == "Waist" then yaw * 0.65 elseif name == "Neck" then yaw * 0.35 else 0
				local accent = if name == "LeftShoulder" or name == "RightShoulder" then 9 * gradePulse else 0
				if session.challenge and (session.clip == "Cast" or session.clip == "SeatedCast") then
					local wind = math.sin(math.clamp((now - session.started) / session.duration / 0.4, 0, 1) * math.pi)
					if name == "Waist" then accent = 4 * wind end
				end
				local rotation = CFrame.Angles(math.rad(angles[1] + accent), math.rad(angles[2]) + turn, math.rad(angles[3]))
				local offset = basis:Inverse() * rotation * basis
				joint.Transform = offset * joint.Transform
				session.previous[name] = offset
			end
		end
	end)
	RunService.PreRender:Connect(function()
		local now = os.clock()
		for id, session in sessions do
			updateBundle(id, session, now)
		end
	end)
end

return Controller
