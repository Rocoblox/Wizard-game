-- Throws bodies around: shoves and ragdolls (W-009, Q-W05).
-- The server switches the joints (so everyone sees the floppy body). The body's physics owner
-- does the Humanoid part and the throw: the player's own computer for players, the server for
-- dummies.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ragdoll = require(Shared.Modules.Ragdoll)
local Remotes = require(script.Parent.Remotes)

local RagdollService = {}

local cfg = Config.Combat.Ragdoll
local tokens: { [Model]: number } = {}
local downAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- os.clock() when it went limp

-- Owner rules (2026-12-10): while you are knocked down, or inside your own Dome, nothing hurts you, knocks you
-- down again or throws you around, so you get the chance to stand back up and fight.
-- FLING_GRACE: the hit that knocked you down may still add its own follow-up throw for this long.
local FLING_GRACE = 0.15
function RagdollService.isProtected(char: Model): boolean
	-- (also while casting a Legendary / Mythic: nothing touches the caster, W-064)
	return char:GetAttribute("Ragdolled") == true or char:GetAttribute("UltimateCasting") == true
		or (char:GetAttribute("DomeUntil") or 0) > workspace:GetServerTimeNow()
end

local function now()
	return workspace:GetServerTimeNow()
end

local function getParts(char: Model)
	return char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- A short shove that keeps the victim on their feet.
local function serverPush(root: BasePart, velocity: Vector3, time: number)
	local att = root:FindFirstChild("RootAttachment") or Instance.new("Attachment", root)
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att :: Attachment
	lv.MaxForce = 1e6
	lv.VectorVelocity = velocity
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	task.delay(time, function()
		lv:Destroy()
	end)
end

-- How a knocked-down body spins while it flies (radians/s, world space), by the spell's Knockback.Tumble:
--   Flip  head over heels toward the push (launches: Rock Pillar, Force Slam)
--   Blast thrown back and tumbling, a little random (blasts and bolts)
--   Spin  spun round like a top (wind, water)
--   Roll  rolled sideways along the ground (dash)
function RagdollService.spin(velocity: Vector3, tumble: string?): Vector3
	local flatDir = Vector3.new(velocity.X, 0, velocity.Z)
	local dir = if flatDir.Magnitude > 1
		then flatDir.Unit
		else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
	local side = Vector3.new(0, 1, 0):Cross(dir) -- the axis to tip the body toward the push
	local r = function(a)
		return (math.random() * 2 - 1) * a
	end
	if tumble == "Flip" then
		return side * (9 + r(2)) + Vector3.new(r(1.5), r(1.5), r(1.5))
	elseif tumble == "Spin" then
		return Vector3.new(0, (13 + r(3)) * (if math.random() < 0.5 then -1 else 1), 0) + side * 3
	elseif tumble == "Roll" then
		return dir * (8 + r(2)) + side * 2
	end
	return side * (5 + r(2)) + Vector3.new(r(3), r(3), r(3)) -- Blast / default
end

function RagdollService.canRagdoll(char: Model): boolean
	return (char:GetAttribute("RagdollImmuneUntil") or 0) <= now()
end

-- Held still by a spell (Freeze, Root, a Bubble or Cage trap): not knocked down on top of it (W-055).
function RagdollService.isHeld(char: Model): boolean
	local t = now()
	return (char:GetAttribute("FrozenUntil") or 0) > t
		or (char:GetAttribute("TrappedUntil") or 0) > t
		or (char:GetAttribute("RootedUntil") or 0) > t
end

-- Knock a body: velocity in studs/s; ragdollTime 0 = shove only.
-- selfMove: the caster moving their own body (Grapple), which a Dome or being down doesn't stop.
function RagdollService.knock(
	char: Model,
	velocity: Vector3,
	ragdollTime: number,
	pushTime: number,
	tumble: string?,
	selfMove: boolean?
)
	local hum, root = getParts(char)
	if not hum or not root or hum.Health <= 0 then
		return
	end
	if not selfMove then
		if char:GetAttribute("UltimateCasting") then
			return -- casting a Legendary / Mythic: can't be moved or ragdolled (W-064)
		end
		if (char:GetAttribute("DomeUntil") or 0) > now() then
			return -- inside their own Dome: nothing moves them
		end
		if char:GetAttribute("Ragdolled") and os.clock() - (downAt[char] or 0) > FLING_GRACE then
			return -- already down: not thrown around again
		end
	end
	local owner = Players:GetPlayerFromCharacter(char)

	-- W-055: a shove that is part of an ability hit (a wall's shove, a drag) knocks down like any other hit
	local kd = Config.Combat.HitKnockdown
	if
		kd.Enabled
		and not selfMove
		and ragdollTime < kd.Ragdoll
		and now() - (char:GetAttribute("KnockHitAt") or -math.huge) <= kd.RecentHit
		and not RagdollService.isHeld(char)
	then
		ragdollTime = kd.Ragdoll
	end

	if ragdollTime > 0 and RagdollService.canRagdoll(char) and not char:GetAttribute("Ragdolled") then
		Ragdoll.start(char)
		downAt[char] = os.clock()
		local token = (tokens[char] or 0) + 1
		tokens[char] = token
		if owner then
			Remotes.HitReaction:FireClient(owner, "Ragdoll", velocity, nil, RagdollService.spin(velocity, tumble))
		else
			Ragdoll.enterPhysics(hum)
			root.AssemblyLinearVelocity = velocity
			root.AssemblyAngularVelocity = RagdollService.spin(velocity, tumble)
		end
		task.spawn(function()
			-- stay down for ragdollTime after landing (W-030), never longer than MaxTime in total
			local started = os.clock()
			local landed = RagdollService.waitForLanding(char, root, token)
			if not landed then
				return
			end
			local left = math.min(ragdollTime, cfg.MaxTime - (os.clock() - started))
			if left > 0 then
				task.wait(left)
			end
			if tokens[char] == token then
				RagdollService.getUp(char)
			end
		end)
	elseif char:GetAttribute("Ragdolled") then
		-- already floppy: just add the throw
		if owner then
			Remotes.HitReaction:FireClient(owner, "Fling", velocity)
		else
			root.AssemblyLinearVelocity += velocity
		end
	else
		if owner then
			Remotes.HitReaction:FireClient(owner, "Push", velocity, pushTime)
		else
			serverPush(root, velocity, math.max(pushTime, 0.1))
		end
	end
end

-- Drive a body that is already limp (ragdolled): set its velocity and spin outright (Wind Orb carrying it round
-- its funnel, W-040). Does nothing to a standing body.
function RagdollService.steer(char: Model, velocity: Vector3, spin: Vector3)
	local hum, root = getParts(char)
	if not hum or not root or hum.Health <= 0 or not char:GetAttribute("Ragdolled") then
		return
	end
	local owner = Players:GetPlayerFromCharacter(char)
	if owner then
		Remotes.HitReaction:FireClient(owner, "Steer", velocity, nil, spin)
	else
		Ragdoll.steer(root, velocity, spin)
	end
end

-- Waits until a thrown body is back on the ground (or MaxAirTime passed). False if the
-- ragdoll was replaced or the body is gone.
function RagdollService.waitForLanding(char: Model, root: BasePart, token: number): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local t0 = os.clock()
	task.wait(0.2) -- let the throw lift it off first
	while os.clock() - t0 < cfg.MaxAirTime do
		if tokens[char] ~= token or char.Parent == nil then
			return false
		end
		local near = workspace:Raycast(root.Position, Vector3.new(0, -3.5, 0), params)
		if near and math.abs(root.AssemblyLinearVelocity.Y) < 6 then
			break
		end
		task.wait(0.05)
	end
	return tokens[char] == token and char.Parent ~= nil
end

function RagdollService.getUp(char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or char.Parent == nil then
		return
	end
	Ragdoll.stop(char)
	char:SetAttribute("RagdollImmuneUntil", now() + cfg.ImmuneAfterGetUp)
	local owner = Players:GetPlayerFromCharacter(char)
	if owner then
		Remotes.HitReaction:FireClient(owner, "GetUp")
	else
		Ragdoll.exitPhysics(hum, cfg.GetUpLift)
	end
end

-- Every body: ready the joints, and go floppy on death instead of falling apart.
function RagdollService.prepare(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then
		return
	end
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	Ragdoll.setup(char)
	hum.Died:Connect(function()
		tokens[char] = (tokens[char] or 0) + 1
		Ragdoll.start(char)
	end)
	char.Destroying:Connect(function()
		tokens[char] = nil
	end)
end

return RagdollService
