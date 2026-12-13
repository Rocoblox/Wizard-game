-- Wind carry (owner 2026-12-10: "players hit with it fly around with the wind in the air and get ragdolled";
-- Hurricane: "make them fly around in the spin itself and ragdoll them"). A wind spell catches a body, knocks it
-- down (limp) and whirls it round `center` in the air for c.Time seconds, rising to c.Rise studs on a circle of
-- c.Orbit studs, then throws it out of the wind. Like the Wind Orb's carry (Forms/Bolt.luau, W-040) it drives the
-- limp body with RagdollService.steer.
-- Numbers (spell.Carry in Config, all PLACEHOLDER): Time, Rise, Orbit, Spin (radians/s round the centre),
-- Pull (how hard it is held on its path), Ragdoll (seconds down after landing), Throw / ThrowUp (the throw out).
-- A body that can't be knocked down (just stood up, inside a Dome) isn't carried: carry() returns false.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local RagdollService = require(script.Parent.Parent.RagdollService)

local WindCarry = {}

local carrying: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

function WindCarry.isCarried(victim: Model): boolean
	return carrying[victim] == true
end

-- Could this body be caught by the wind right now? (Sandstorm Dash asks first, so a body that can't be carried
-- still gets the normal shove.)
function WindCarry.canCarry(victim: Model): boolean
	return Targets.root(victim) ~= nil
		and not carrying[victim]
		and Targets.isAlive(victim)
		and RagdollService.canRagdoll(victim)
		and not RagdollService.isProtected(victim)
end

-- throwDir (optional, Epic wave 4 Storm Hook): throw it out along this flat direction instead of away from the centre.
function WindCarry.carry(victim: Model, center: Vector3, c, throwDir: Vector3?): boolean
	local root = Targets.root(victim)
	if not root or not WindCarry.canCarry(victim) then
		return false
	end
	RagdollService.knock(victim, Vector3.new(0, c.Rise * 2, 0), c.Ragdoll, 0, "Spin")
	if not victim:GetAttribute("Ragdolled") then
		return false
	end
	carrying[victim] = true
	local off = root.Position - center
	local a = math.atan2(off.Z, off.X)
	local r = math.clamp(Vector3.new(off.X, 0, off.Z).Magnitude, c.Orbit * 0.5, c.Orbit)
	local bob = math.random() * math.pi * 2
	task.spawn(function()
		local t0 = os.clock()
		local last = t0
		while os.clock() - t0 < c.Time do
			task.wait(0.1)
			local vRoot = Targets.root(victim)
			if not vRoot or not victim:GetAttribute("Ragdolled") or not Targets.isAlive(victim) then
				carrying[victim] = nil
				return
			end
			local t = os.clock()
			local dt = t - last
			last = t
			local k = math.min((t - t0) / 0.5, 1) -- rises over the first half second
			a += c.Spin * dt
			r += (c.Orbit - r) * math.min(dt * 3, 1)
			local goal = center
				+ Vector3.new(
					math.cos(a) * r,
					c.Rise * (0.35 + 0.65 * k) + math.sin(t * 4 + bob) * 1.2,
					math.sin(a) * r
				)
			local along = Vector3.new(-math.sin(a), 0, math.cos(a)) * c.Spin * r -- keep up with the whirl
			RagdollService.steer(victim, (goal - vRoot.Position) * c.Pull + along, Vector3.new(0, 10, 4))
		end
		-- thrown out of the wind (it lands and stays down Ragdoll s, RagdollService)
		local vRoot = Targets.root(victim)
		if vRoot and victim:GetAttribute("Ragdolled") then
			local out = Vector3.new(vRoot.Position.X - center.X, 0, vRoot.Position.Z - center.Z)
			out = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
			if throwDir and throwDir.Magnitude > 0.1 then
				out = throwDir.Unit
			end
			RagdollService.steer(victim, out * c.Throw + Vector3.new(0, c.ThrowUp, 0), Vector3.new(0, 8, 0))
		end
		carrying[victim] = nil
	end)
	return true
end

return WindCarry
