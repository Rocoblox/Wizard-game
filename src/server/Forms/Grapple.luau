-- Form "Grapple" (Rare Technique, Hook + Dash, cast in Arcane; Wizard Combo Spells section 5 row 28: "Pull yourself
-- to the spot you aim at"). Hook's throw + Dash's rush, in reverse: the claw flies from the right palm to the aimed
-- spot (the first solid thing on the line, at most Range studs away; with nothing there, the aimed point itself),
-- bites in, and the caster is pulled along the line to it. Like a Dash, anyone the body rushes past (HitRadius) is
-- hit once and knocked aside. The caster's own computer moves the body (RagdollService "Push", the same as any
-- shove); dummies are moved here.
-- Every screen draws it from "SpellStep" (fx "Grapple": cast, then arrive). Numbers: Config Spells.List.Grapple.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local Grapple = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

local function toSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (p - (a + ab * t)).Magnitude
end

-- Where the claw bites and where the body ends up. Same rule on every computer is not needed: the server sends both.
function Grapple.target(ctx, origin: Vector3): (Vector3, Vector3, boolean)
	local spell = ctx.spell
	local to = ctx.aim - origin
	if to.Magnitude < 1 then
		to = ctx.root.CFrame.LookVector * spell.Range
	end
	local dist = math.min(to.Magnitude, spell.Range)
	local dir = to.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all() -- it bites into the world, not into bodies
	local hit = workspace:Raycast(origin, dir * dist, params)
	if hit then
		return hit.Position, hit.Normal, true
	end
	return origin + dir * dist, -dir, false
end

function Grapple.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local g = spell.Grapple
	local root: BasePart = ctx.root
	if not root or not Targets.isAlive(ctx.caster) then
		return
	end
	local origin = CastPoint.origin(root, ctx.aim, ctx.spellId)
	local anchor, normal, solid = Grapple.target(ctx, origin)
	local flyTime = (anchor - origin).Magnitude / g.HookSpeed
	-- the body stops StopShort studs off the surface (standing on it when it is a floor)
	local goal = anchor + normal * g.StopShort
	if normal.Y > 0.7 then
		goal = anchor + Vector3.new(0, g.StandHeight, 0)
	end
	local path = goal - root.Position
	local pullTime = math.clamp(path.Magnitude / g.PullSpeed, g.MinPullTime, g.MaxPullTime)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "Grapple",
		step = "cast",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		origin = origin,
		anchor = anchor,
		normal = normal,
		solid = solid,
		fly = flyTime,
		pull = pullTime,
	})
	task.wait(flyTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		Remotes.SpellFx:FireAllClients("SpellStep", {
			fx = "Grapple",
			step = "release",
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
		})
		return
	end
	-- the pull: aimed from where the body is now
	path = goal - root.Position
	local velocity = path / pullTime
	RagdollService.knock(ctx.caster, velocity, 0, pullTime, nil, true)

	local hit: { [Model]: boolean } = {}
	local prev = root.Position
	local start = os.clock()
	local dir = flat(path)
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local now = root.Position
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and not hit[victim] and Targets.root(victim)
			if vRoot and toSegment(vRoot.Position, prev, now) <= spell.HitRadius then
				hit[victim] = true
				local side = flat(vRoot.Position - now)
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = prev,
					dir = dir * 0.6 + side * 0.8,
					point = vRoot.Position,
				})
			end
		end
		prev = now
		if os.clock() - start > pullTime + 0.25 or not Targets.isAlive(ctx.caster) then
			conn:Disconnect()
		end
	end)
	task.wait(pullTime)
	if root.Parent and Targets.isAlive(ctx.caster) and not ctx.caster:GetAttribute("Ragdolled") then
		-- brake: a short slow shove so the body doesn't fly on past the spot
		RagdollService.knock(ctx.caster, velocity * g.Carry, 0, 0.08, nil, true)
	end
	-- (Epic option ArriveBlast {Radius, Damage, EdgeForce, Knock}) landing bursts round the caster
	local ab = ctx.spell.ArriveBlast
	local victims, blast = nil, nil
	if ab and root.Parent and Targets.isAlive(ctx.caster) and not ctx.caster:GetAttribute("Ragdolled") then
		local feet = root.Position - Vector3.new(0, 3, 0)
		victims =
			TechniqueKit.slamArea(ctx, feet, ab.Radius, ab.EdgeForce or 0.5, { damage = ab.Damage, knock = ab.Knock })
		blast = ab.Radius
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = "Grapple",
		step = "arrive",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = root.Position,
		anchor = anchor,
		normal = normal,
		blast = blast,
		victims = victims,
	})
end

return Grapple
