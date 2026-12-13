-- Option "Crystals" (Epic wave 2: the Crystal Shock family = Frost + Lightning + a Form). Crystal Shock's own
-- behaviour ("ice crystals pop up and shock anyone who touches them", Wizard Combo Spells §4 row 8) carried into
-- each Form's shape: after the spell's own hit, charged ice crystals stand for Crystals.Duration s and anyone who
-- touches one takes Crystals.TouchDamage + the spell's effects (Slow, Shock) through HitService, at most once every
-- Crystals.TouchEvery s per body (shared by every crystal of the cast), and is jolted off it (Crystals.Knock).
-- Never the caster (W-046); downed / domed bodies are shielded in HitService. The crystals are only drawn, not solid.
-- Where they stand depends on the Form (Crystals.Shape, set by the hook that calls in):
--   cluster  (Bolt)  a small cluster where it strikes         ring     (Slam)  a ring round the caster
--   line     (Beam)  a row along the ground under the beam    scatter  (Orb)   shards thrown out round the blast
--   row      (Wall)  a row where the wall shattered           drop     (Rain)  one where each shard lands
--   body     (Hook)  crystals grown on the caught body: touching THAT body shocks you (it is never shocked by them)
--   trail    (Dash)  crystals springing up along the path behind the caster
-- Every screen draws them through "SpellStep": Fx/<spell id>.luau crystals(data) when they rise and touch(data) for
-- each shock (the shared look is Fx/CrystalShockKit.luau).
-- Config: Crystals = { Count, Reach, Duration, TouchDamage, TouchEvery, Knock, Spread?, Ring?, Spacing?, Delay? }

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local HitService = require(script.Parent.Parent.HitService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local ShockCrystals = {}

local nextId = 0

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- the ground under p (nil when there's none near: no crystals hanging in the air)
local function drop(p: Vector3, params: RaycastParams): Vector3?
	local g = TechniqueKit.ground(p, params, 6, 14)
	return g
end

local function grounded(points: { Vector3 }, max: number?): { Vector3 }
	local params = TechniqueKit.params()
	local out = {}
	for _, p in ipairs(points) do
		local g = drop(p, params)
		if g then
			table.insert(out, g)
			if max and #out >= max then
				break
			end
		end
	end
	return out
end

-- Plant crystals at `spots` (already on the ground) and keep them shocking whoever touches them.
-- opts: kind (the look's layout), follow (a body they grow on: Shape "body"), from (where seeds fly from),
-- struck (a body just hit by the spell itself: its first touch waits a full TouchEvery)
function ShockCrystals.plant(ctx, spots: { Vector3 }, opts: any?)
	local o = opts or {}
	local c = ctx.spell.Crystals
	if not c or (#spots == 0 and not o.follow) then
		return
	end
	local caster: Model = ctx.caster
	nextId += 1
	local id = nextId
	local last: { [Model]: number } = ctx.crystalLast or {}
	ctx.crystalLast = last -- shared by every crystal of the cast (Rain plants one per drop)
	if o.struck then
		last[o.struck] = os.clock()
	end
	local follow: Model? = o.follow
	TechniqueKit.send(ctx.spellId, "crystals", {
		caster = caster,
		spell = ctx.spellId,
		id = id,
		kind = o.kind or c.Shape or "cluster",
		spots = spots,
		follow = follow,
		from = o.from,
		duration = c.Duration,
		reach = c.Reach,
	})
	local untilT = os.clock() + c.Duration
	task.spawn(function()
		while os.clock() < untilT do
			task.wait(0.1)
			local fRoot = follow and Targets.root(follow)
			if follow and (not fRoot or not Targets.isAlive(follow)) then
				break -- the body they grew on is gone
			end
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= caster
					and victim ~= follow
					and not victim:GetAttribute("Burrowed")
					and Targets.isAlive(victim)
					and Targets.root(victim)
				if vRoot and os.clock() - (last[victim] or -99) >= c.TouchEvery then
					local at: Vector3? = nil
					if fRoot then
						if (vRoot.Position - fRoot.Position).Magnitude <= c.Reach then
							at = fRoot.Position
						end
					else
						for _, s in ipairs(spots) do
							local off = vRoot.Position - s
							if flat(off).Magnitude <= c.Reach and off.Y > -2.5 and off.Y < 7 then
								at = s
								break
							end
						end
					end
					if at then
						last[victim] = os.clock()
						local away = flat(vRoot.Position - at)
						local outcome = HitService.hit(caster, victim, ctx.spellId, {
							from = at,
							dir = if away.Magnitude > 0.1 then away else Vector3.xAxis,
							point = vRoot.Position,
							damage = c.TouchDamage,
							knock = c.Knock,
						})
						TechniqueKit.send(ctx.spellId, "touch", {
							caster = caster,
							spell = ctx.spellId,
							id = id,
							crystal = at,
							victim = victim,
							outcome = outcome,
						})
					end
				end
			end
		end
	end)
end

-- ===== the Form hooks =====

-- Bolt Form (Bolt, Orb, Hook): where it strikes. A caught body (Hook, Pull) grows crystals on itself; an orb that
-- explodes throws shards out round the blast; a bolt leaves a small cluster.
function ShockCrystals.fromBolt(ctx, point: Vector3, _normal: Vector3, victim: Model?, outcome: string?)
	local spell = ctx.spell
	local c = spell.Crystals
	if spell.Pull then
		if victim and outcome == "hit" then
			ShockCrystals.plant(ctx, {}, { kind = "body", follow = victim })
		end
		return
	end
	local count = c.Count or 3
	local spread = c.Spread or 2.6
	local pts = { point }
	local a0 = math.random() * math.pi * 2
	local ring = if spell.Explode then count else count - 1
	for i = 1, ring do
		local a = a0 + i / ring * math.pi * 2 + (math.random() - 0.5) * 0.5
		local r = spread * (0.7 + math.random() * 0.4)
		table.insert(pts, point + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
	end
	if spell.Explode then
		table.remove(pts, 1) -- the blast's middle stays clear: shards land round it
	end
	ShockCrystals.plant(ctx, grounded(pts, count), {
		kind = if spell.Explode then "scatter" else "cluster",
		from = point,
		struck = if victim and outcome == "hit" then victim else nil,
	})
end

-- Slam Form: a ring of crystals punches up round the caster at Crystals.Ring studs (after Crystals.Delay s).
function ShockCrystals.ring(ctx, center: Vector3)
	local c = ctx.spell.Crystals
	task.wait(c.Delay or 0)
	local pts = {}
	local a0 = math.random() * math.pi * 2
	for i = 1, c.Count do
		local a = a0 + i / c.Count * math.pi * 2
		table.insert(pts, center + Vector3.new(math.cos(a), 0, math.sin(a)) * c.Ring)
	end
	ShockCrystals.plant(ctx, grounded(pts), { kind = "ring", from = center })
end

-- Beam / Dash: a row of crystals on the ground from a to b, Crystals.Spacing apart, a little to either side.
function ShockCrystals.line(ctx, a: Vector3, b: Vector3, kind: string?)
	local c = ctx.spell.Crystals
	local along = flat(b - a)
	local len = along.Magnitude
	if len < 1 then
		return
	end
	local dir = along.Unit
	local side = dir:Cross(Vector3.yAxis)
	local n = math.clamp(math.floor(len / c.Spacing) + 1, 1, c.Count)
	local pts = {}
	for i = 1, n do
		local k = if n == 1 then 0.5 else (i - 1) / (n - 1)
		local p = a:Lerp(b, k) + side * ((if i % 2 == 0 then 1 else -1) * (0.4 + math.random() * 0.6))
		table.insert(pts, p)
	end
	ShockCrystals.plant(ctx, grounded(pts), { kind = kind or "line", from = a })
end

-- Wall Form: a row of crystals standing where the wall shattered (its foot, across its width).
function ShockCrystals.row(ctx, cf: CFrame, size: Vector3)
	local c = ctx.spell.Crystals
	task.wait(c.Delay or 0)
	local pts = {}
	for i = 1, c.Count do
		local x = ((i - 0.5) / c.Count - 0.5) * size.X * 0.9
		local z = (math.random() - 0.5) * size.Z
		table.insert(pts, (cf * CFrame.new(x, 0, z)).Position)
	end
	ShockCrystals.plant(ctx, grounded(pts), { kind = "row", from = cf.Position })
end

-- Rain Form: one crystal where a shard lands (whoever the shard itself hits isn't shocked by it straight away).
function ShockCrystals.drop(ctx, at: Vector3)
	local last = ctx.crystalLast or {}
	ctx.crystalLast = last
	local r = ctx.spell.DropRadius or 4
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and flat(vRoot.Position - at).Magnitude <= r then
			last[victim] = os.clock()
		end
	end
	ShockCrystals.plant(ctx, grounded({ at }), { kind = "drop" })
end

return ShockCrystals
