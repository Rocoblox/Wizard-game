-- Form "Turret" (Phase E, Rare Technique Bolt + Wall, Wizard Combo Spells section 5): "a small tower that shoots
-- bolts at nearby players". The tower rises Distance studs in front of the caster (on the ground) and stands for
-- Duration seconds (the cooldown counts from when it goes, like a wall). Every Turret.Every seconds it shoots one
-- bolt at the nearest body (never its caster) within Turret.Range that it can see, leading a moving target a
-- little (Turret.Lead). The bolts are server-flown small bolts (Forms/Shot.luau): the server decides every hit.
-- It is only drawn, not solid (nothing in the notes says it can be walked into or broken: open question).
-- Messages ("SpellStep", fx = the spell id: Fx/<SpellId>.luau): "up" (the tower rises), "shots" (a bolt leaves the eye), "shotEnd" (Shot.luau), "down".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local Shot = require(script.Parent.Shot)
local HitService = require(script.Parent.Parent.HitService) -- (Epic Water Turret's Collapse)

local Turret = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- The nearest body the eye can see, and where to aim at it (a little ahead of where it is running).
local function pick(ctx, eye: Vector3)
	local t = ctx.spell.Turret
	local best, bestDist = nil, t.Range
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
		if vRoot and not victim:GetAttribute("Burrowed") then
			local d = (vRoot.Position - eye).Magnitude
			if d <= bestDist and not workspace:Raycast(eye, vRoot.Position - eye, params) then
				best, bestDist = vRoot, d
			end
		end
	end
	if not best then
		return nil
	end
	local vel = best.AssemblyLinearVelocity
	local lead = Vector3.new(vel.X, 0, vel.Z) * (bestDist / t.Speed) * t.Lead
	return (best.Position + lead - eye).Unit
end

function Turret.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local t = spell.Turret
	local root: BasePart = ctx.root
	local fwd = flat(ctx.aim - root.Position)
	if fwd == Vector3.zero then
		fwd = flat(root.CFrame.LookVector)
	end
	-- stand it on the ground in front (or just in front of a wall, if one is closer)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local reach = spell.Distance
	local wall = workspace:Raycast(root.Position, fwd * spell.Distance, params)
	if wall then
		reach = math.max(wall.Distance - 1.5, 1.5)
	end
	local above = root.Position + fwd * reach + Vector3.new(0, 4, 0)
	local g = workspace:Raycast(above, Vector3.new(0, -30, 0), params)
	local base = if g then g.Position else root.Position + fwd * reach - Vector3.new(0, 3, 0)
	local eye = base + Vector3.new(0, t.Height, 0)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = ctx.spellId,
		step = "up",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		base = base,
		normal = if g then g.Normal else Vector3.yAxis,
		facing = fwd,
		duration = spell.Duration,
	})
	local endAt = os.clock() + spell.Duration
	local n = 0
	task.wait(t.FirstShot)
	while os.clock() < endAt and Targets.isAlive(ctx.caster) do
		local dir = pick(ctx, eye)
		if dir then
			n += 1
			Remotes.SpellFx:FireAllClients("SpellStep", {
				fx = ctx.spellId,
				step = "shots",
				caster = ctx.caster,
				spell = ctx.spellId,
				seq = ctx.seq,
				list = { { tag = n, from = eye, dir = dir } },
			})
			Shot.fly(ctx, eye, dir, {
				Speed = t.Speed,
				Range = t.Range + 6,
				HitRadius = t.HitRadius,
				Damage = spell.Damage,
				Knock = spell.Knockback,
			}, n)
			task.wait(t.Every)
		else
			task.wait(0.1) -- nobody in sight: keep looking
		end
	end
	-- (Epic Water Turret: option Collapse) the tower falls in a wave: everyone within Collapse.Radius of its foot
	-- (never the caster) is hit for Collapse.Damage with the Collapse.Knock push and the spell's effects
	local victims = {}
	local cl = spell.Collapse
	if cl then
		local sightP = RaycastParams.new()
		sightP.FilterType = Enum.RaycastFilterType.Exclude
		sightP.FilterDescendantsInstances = Targets.all()
		local center = base + Vector3.new(0, 1.5, 0)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot then
				local off = vRoot.Position - center
				local d = Vector3.new(off.X, 0, off.Z)
				if d.Magnitude <= cl.Radius and math.abs(off.Y) < 6 and not workspace:Raycast(center, off, sightP) then
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = center,
						dir = if d.Magnitude > 0.1 then d.Unit else fwd,
						point = vRoot.Position,
						damage = cl.Damage,
						knock = cl.Knock,
					})
					if outcome == "hit" then
						table.insert(victims, victim)
					end
				end
			end
		end
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = ctx.spellId,
		step = "down",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		base = base,
		victims = victims,
	})
end

return Turret
