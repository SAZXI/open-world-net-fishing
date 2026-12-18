--!strict
local NetDeformation = require(script.Parent:WaitForChild("NetDeformation"))

local NetCastMotion = {}
NetCastMotion.ReleaseFraction = 0.4

function NetCastMotion.Smooth(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

function NetCastMotion.GripFrame(hand: BasePart): CFrame
	local grip = hand.CFrame:PointToWorldSpace(Vector3.new(0, -hand.Size.Y * 0.35, 0))
	return CFrame.new(grip) * hand.CFrame.Rotation * CFrame.Angles(math.rad(65), 0, 0)
end

function NetCastMotion.HeldShape(radius: number): NetDeformation.Shape
	return { scale = 0.35 / math.max(radius, 0.01), lag = 0, sag = 0.08, ripple = 0, drag = 0, phase = 0 }
end

-- Correct the ballistic arc's initial tangent toward the moving hand.
function NetCastMotion.FlightPosition(start: Vector3, target: Vector3, velocity: Vector3, alpha: number, duration: number): Vector3
	local u = math.clamp(alpha, 0, 1)
	local delta = target - start
	local peak = math.clamp(delta.Magnitude * 0.20, 2.2, 8)
	local initial = delta + Vector3.yAxis * (4 * peak)
	local tangent = velocity * duration
	local limit = math.max(delta.Magnitude, 1) * 1.8
	if tangent.Magnitude > limit then tangent = tangent.Unit * limit end
	local correction = (tangent - initial) * 0.7
	return start:Lerp(target, u) + Vector3.yAxis * (4 * u * (1-u) * peak)
		+ correction * (u * (1-u) * (1-u))
end

-- Monotone cubic time mapping through the release pose, with continuous speed.
function NetCastMotion.PoseTime(phase: number): number
	local u = math.clamp(phase, 0, 1)
	local release = NetCastMotion.ReleaseFraction
	local a, b, x, y, m0, m1: number
	if u <= release then
		a, b, x, y, m0, m1 = 0, release, 0, 0.5, 1.25, 0.625
	else
		a, b, x, y, m0, m1 = release, 1, 0.5, 0.75, 0.625, 0.4166667
	end
	local t = (u - a) / (b - a)
	local t2, t3 = t * t, t * t * t
	return (2*t3-3*t2+1)*x + (t3-2*t2+t)*(b-a)*m0
		+ (-2*t3+3*t2)*y + (t3-t2)*(b-a)*m1
end

return table.freeze(NetCastMotion)
