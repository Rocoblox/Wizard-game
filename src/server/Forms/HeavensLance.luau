-- Form "HeavensLance": Legendary A2 Heaven's Lance (Angel, spear of light, long-range snipe). Vault: Wizard
-- Legendary Abilities.md "Batch 1", W-069. The server decides every hit; clients draw (client Fx/HeavensLance.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: lightning into the raised hand, the spear forms (the caster can't be hurt from the press on)
--   aim      AimTime s: the point under the mouse at the press (pushed out to MinRange / pulled in to MaxRange, on
--            the ground) shows a blue-white circle (Radius) on every screen, so players can run out of it
--   throw    FlightTime s: the spear flies in a shallow arc to the circle
--   strike   everyone within Radius (and HitHeight up) takes Damage and is knocked up (Knockback); the crater
--            glows and a light pillar fades for LeftoverStay s (drawn only). Arena pieces in the circle break.
-- The caster stays where they are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)

local HeavensLance = {}

-- The point the spear strikes: the aim pushed into [MinRange, MaxRange] flat studs from the caster, on the ground.
-- Shared with Throne Hammer (its landing point).
function HeavensLance.target(ctx, minRange: number, maxRange: number): (Vector3, Vector3)
	local root: BasePart = ctx.root
	local params = Kit.params()
	local dir = Kit.aimDir(ctx)
	local flat = Vector3.new(ctx.aim.X - root.Position.X, 0, ctx.aim.Z - root.Position.Z)
	local dist = math.clamp(flat.Magnitude, minRange, maxRange)
	local p = Vector3.new(root.Position.X, 0, root.Position.Z) + dir * dist
	local top = math.max(root.Position.Y, ctx.aim.Y) + 60
	local hit = workspace:Raycast(Vector3.new(p.X, top, p.Z), Vector3.new(0, -top - 200, 0), params)
	if hit then
		return hit.Position, hit.Normal
	end
	return Vector3.new(p.X, root.Position.Y - 3, p.Z), Vector3.yAxis
end

function HeavensLance.cast(ctx)
	local s = ctx.spell
	-- the aim is locked at the press
	local point, normal = HeavensLance.target(ctx, s.MinRange, s.MaxRange)
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local root: BasePart = ctx.root
	local dir = Kit.aimDir(ctx)
	Kit.send("HeavensLance", "aim", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		target = point,
		normal = normal,
		radius = s.Radius,
		dir = dir,
		aimTime = s.AimTime,
		flight = s.FlightTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.AimTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	Kit.send("HeavensLance", "throw", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		start = root.Position + Vector3.new(0, 2.5, 0) + dir * 0.5,
		target = point,
		flight = s.FlightTime,
		arc = s.ArcHeight,
	})
	task.wait(s.FlightTime)
	-- (the spear is already flying: it strikes even if the caster fell)
	local hits = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local off = vRoot.Position - point
			local flat = Vector3.new(off.X, 0, off.Z)
			if flat.Magnitude <= s.Radius and off.Y > -6 and off.Y < s.HitHeight then
				local away = if flat.Magnitude > 0.5 then flat.Unit else dir
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = point - away,
					dir = away,
					point = vRoot.Position,
					damage = s.Damage,
				})
				if outcome == "hit" then
					table.insert(hits, victim)
				end
			end
		end
	end
	Kit.send("HeavensLance", "strike", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = point, -- (ArenaBreak breaks the arena within radius of point)
		normal = normal,
		radius = s.Radius,
		dir = dir,
		victims = hits,
		stay = s.LeftoverStay,
	})
end

return HeavensLance
