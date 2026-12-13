-- Option "Mist" and the frostbite ramp (Epic wave 3: the Frostbite family = Frost + Shadow + a Form). Frostbite's own
-- behaviour ("a cold dark mist that hurts more the longer you stay", Wizard Combo Spells §4 row 12) carried into each
-- Form's shape, with the Rare's own mechanic (Forms/IceField.luau, Field "Mist"): each bite does
-- Damage + Ramp x (bites already taken in a row), at most MaxDamage, with the spell's effects (Slow, Blind) through
-- HitService. Getting away resets the count. Never the caster (W-046); downed, domed and blocking bodies are handled
-- in HitService; a downed (ragdolled) or underground body is not bitten at all.
--
-- A mist zone (Config Mist = { Shape, ..., Duration, Every, Damage, Ramp, MaxDamage }), by Mist.Shape:
--   cling  (Bolt)  a small cloud clings to the struck body and moves with it (on the ground it stays on the spot);
--                  every Every s it bites everyone within Radius of it, the struck body too
--   cloud  (Orb)   where the orb burst a round mist (Radius) stands, like the Rare
--   aura   (Slam)  the cold hangs round the CASTER and moves with him: anyone within Radius of him is bitten
--   bank   (Wall)  where the wall crashed, a bank of mist the wall's width and Depth deep keeps rolling forward at
--                  Drift studs/s, biting whoever it rolls over
--   strip  (Dash)  the dash's path stays a strip of mist Width wide
-- And the same ramp on a Form's own hits (no zone):
--   Beam option Ramp   each tick the beam holds the SAME body bites harder (spell Damage + Ramp x ticks held)
--   Rain option Ramp   each drop that hits a body bites harder the longer it has stood in the circle
--   Reel option Bite   (Hook) while a body is reeled in, every Bite.Every s the cold line bites it, harder each time
-- Every screen draws it through "SpellStep" (client Fx/<spell id>.luau): mist(data) when a zone forms, and
-- bite(data) for every tick / hit that bit someone: hits = { { victim, level, damage } } (level = bites in a row, so
-- the frost on the body can grow). Every number is in Config.Spells.List.<spell>, all PLACEHOLDER (W-015).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local HitService = require(script.Parent.Parent.HitService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local FrostbiteMist = {}

-- The Rare's ramp: Damage + Ramp x n (n = bites already taken in a row), at most MaxDamage. `m` is any table with
-- Damage / Ramp / MaxDamage (a Mist table, a Reel.Bite table, or the spell itself for Beam / Rain).
function FrostbiteMist.ramp(m, n: number): number
	return math.min(m.Damage + (m.Ramp or 0) * n, m.MaxDamage or math.huge)
end

-- can this body be bitten now? (never the caster; not downed, not underground, alive)
local function biteable(victim: Model, caster: Model): boolean
	return victim ~= caster
		and Targets.isAlive(victim)
		and not victim:GetAttribute("Burrowed")
		and not victim:GetAttribute("Ragdolled")
end

function FrostbiteMist.send(ctx, step: string, data)
	data.caster = ctx.caster
	data.spell = ctx.spellId
	TechniqueKit.send(ctx.spellId, step, data)
end

-- One ramped bite on a body. stayed: the cast's counter (bites in a row per body). Adds a hit to `struck` when it
-- really bit. No shove: the cold bites, it doesn't push.
local function biteOne(ctx, victim: Model, from: Vector3, m, stayed, struck): string?
	local vRoot = Targets.root(victim)
	if not vRoot then
		return nil
	end
	local n = stayed[victim] or 0
	local damage = FrostbiteMist.ramp(m, n)
	local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
		from = from,
		point = vRoot.Position,
		damage = damage,
		noKnock = true,
	})
	if outcome == "hit" then
		stayed[victim] = n + 1
		table.insert(struck, { victim = victim, level = n + 1, damage = damage })
	end
	return outcome
end

-- Run a zone until `untilT`: every m.Every s, everyone `inside(pos, center)` is bitten. center() gives where the
-- zone is now (nil: it is gone). The first bite comes one Every after it forms (the spell's own hit came first).
local function run(ctx, m, center: () -> Vector3?, inside: (Vector3, Vector3) -> boolean, untilT: number)
	local stayed: { [Model]: number } = {}
	while true do
		task.wait(m.Every)
		if os.clock() > untilT + 0.05 then
			break
		end
		local c = center()
		if not c then
			break
		end
		local seen: { [Model]: boolean } = {}
		local struck = {}
		for _, victim in ipairs(Targets.all()) do
			local vRoot = Targets.root(victim)
			if vRoot and biteable(victim, ctx.caster) and inside(vRoot.Position, c) then
				seen[victim] = true
				biteOne(ctx, victim, c, m, stayed, struck)
			end
		end
		for victim in pairs(stayed) do
			if not seen[victim] then
				stayed[victim] = nil -- got out: the count starts again
			end
		end
		if #struck > 0 then
			FrostbiteMist.send(ctx, "bite", { point = c, hits = struck, maxDamage = m.MaxDamage })
		end
	end
end

-- a round zone round `c` (c = about hip height): Radius flat, Height tall (half above, half below)
local function round(m)
	local r, h = m.Radius or 6, (m.Height or 8) * 0.5
	return function(pos: Vector3, c: Vector3): boolean
		local o = pos - c
		return Vector3.new(o.X, 0, o.Z).Magnitude <= r and math.abs(o.Y) <= h
	end
end

-- the ground under p, raised to about hip height (where a body's root is)
local function hip(p: Vector3): Vector3
	local g = TechniqueKit.ground(p, TechniqueKit.params(), 4, 14)
	return (g or p) + Vector3.new(0, 3, 0)
end

-- ===== Bolt (cling / cloud) =====

-- From Forms/Bolt.luau when a bolt with Mist strikes (point, normal: where; victim: the body it struck, or nil;
-- outcome: HitService's answer, "explode" for an Orb). Shape "cling" follows a struck body; otherwise (a miss, or
-- Shape "cloud") the mist stands on the ground where it struck.
function FrostbiteMist.fromBolt(ctx, point: Vector3, _normal: Vector3, victim: Model?, outcome: string?)
	local m = ctx.spell.Mist
	if not m or outcome == "blocked" or outcome == "shielded" then
		return
	end
	local untilT = os.clock() + m.Duration
	if m.Shape == "cling" and victim and outcome == "hit" then
		FrostbiteMist.send(ctx, "mist", {
			shape = "cling",
			victim = victim,
			point = point,
			radius = m.Radius,
			height = m.Height,
			duration = m.Duration,
		})
		run(ctx, m, function()
			local r = Targets.isAlive(victim) and Targets.root(victim)
			return if r then r.Position else nil
		end, round(m), untilT)
		return
	end
	local c = hip(point)
	FrostbiteMist.send(ctx, "mist", {
		shape = if m.Shape == "cling" then "spot" else "cloud",
		point = c - Vector3.new(0, 3, 0),
		radius = m.Radius,
		height = m.Height,
		duration = m.Duration,
	})
	run(ctx, m, function()
		return c
	end, round(m), untilT)
end

-- ===== Slam (aura) =====

-- From Forms/Slam.luau after the slam: the cold clings to the caster for Duration s.
function FrostbiteMist.aura(ctx)
	local m = ctx.spell.Mist
	if not m then
		return
	end
	FrostbiteMist.send(ctx, "mist", {
		shape = "aura",
		radius = m.Radius,
		height = m.Height,
		duration = m.Duration,
	})
	run(ctx, m, function()
		local r = Targets.isAlive(ctx.caster) and Targets.root(ctx.caster)
		return if r then r.Position else nil
	end, round(m), os.clock() + m.Duration)
end

-- ===== Wall (bank) =====

-- From Forms/Wall.luau's crash (cf / size: the wall's last frame and size). Waits for the fall itself, then the
-- bank forms on the strip in front of where the wall stood and rolls forward.
function FrostbiteMist.fromWall(ctx, cf: CFrame, size: Vector3)
	local m = ctx.spell.Mist
	local crash = ctx.spell.Crash
	if not m then
		return
	end
	task.wait(crash and crash.Fall or 0.25)
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
	local depth: number = m.Depth or 6
	local foot = (cf * CFrame.new(0, -size.Y / 2, 0)).Position
	local start = foot + look * (size.Z / 2 + depth / 2)
	local g = TechniqueKit.ground(start, TechniqueKit.params(), 4, 14)
	start = g or start
	local frame = CFrame.lookAt(start, start + look)
	local drift: number = m.Drift or 0
	local width = size.X
	local height = m.Height or 7
	local t0 = os.clock()
	FrostbiteMist.send(ctx, "mist", {
		shape = "bank",
		cframe = frame,
		width = width,
		depth = depth,
		drift = drift,
		height = height,
		duration = m.Duration,
	})
	local function now(): Vector3
		return frame.Position + look * drift * (os.clock() - t0)
	end
	run(ctx, m, function()
		return now()
	end, function(pos: Vector3, c: Vector3): boolean
		local p = CFrame.lookAt(c, c + look):PointToObjectSpace(pos)
		return math.abs(p.X) <= width / 2 and math.abs(p.Z) <= depth / 2 and p.Y > -3 and p.Y < height
	end, os.clock() + m.Duration)
end

-- ===== Dash (strip) =====

-- From Forms/Dash.luau when the dash ends: the path from a to b stays a strip of mist.
function FrostbiteMist.strip(ctx, a: Vector3, b: Vector3)
	local m = ctx.spell.Mist
	if not m or (b - a).Magnitude < 2 then
		return
	end
	local params = TechniqueKit.params()
	local ga = TechniqueKit.ground(a, params, 4, 14) or (a - Vector3.new(0, 3, 0))
	local gb = TechniqueKit.ground(b, params, 4, 14) or (b - Vector3.new(0, 3, 0))
	local half = (m.Width or 5) / 2
	local height = m.Height or 7
	FrostbiteMist.send(ctx, "mist", {
		shape = "strip",
		a = ga,
		b = gb,
		width = m.Width,
		height = height,
		duration = m.Duration,
	})
	local mid = ga:Lerp(gb, 0.5)
	run(ctx, m, function()
		return mid
	end, function(pos: Vector3, _c: Vector3): boolean
		local foot = Vector3.new(pos.X, ga.Y, pos.Z)
		local flatB = Vector3.new(gb.X, ga.Y, gb.Z)
		return TechniqueKit.toSegment(foot, ga, flatB) <= half
			and pos.Y > math.min(ga.Y, gb.Y) - 2
			and pos.Y < math.max(ga.Y, gb.Y) + height
	end, os.clock() + m.Duration)
end

-- ===== Beam (Ramp) =====

-- From Forms/Beam.luau before a tick hits `victim` (nil: the beam is on no body this tick). Returns the damage for
-- this tick on that body: spell.Damage + spell.Ramp x (ticks it has already held that same body).
function FrostbiteMist.beamDamage(ctx, victim: Model?): number?
	if not victim or ctx.rampOn ~= victim then
		ctx.rampOn, ctx.rampN = victim, 0
	end
	return if victim then FrostbiteMist.ramp(ctx.spell, ctx.rampN or 0) else nil
end

-- ...and after the hit: a real hit grows the count and every screen sees the bite; anything else breaks it.
function FrostbiteMist.beamHit(ctx, victim: Model, outcome: string?, damage: number, point: Vector3)
	if outcome ~= "hit" then
		ctx.rampOn, ctx.rampN = nil, 0
		return
	end
	ctx.rampN = (ctx.rampN or 0) + 1
	FrostbiteMist.send(ctx, "bite", {
		point = point,
		hits = { { victim = victim, level = ctx.rampN, damage = damage } },
		maxDamage = ctx.spell.MaxDamage,
	})
end

-- ===== Rain (Ramp) =====

-- From Forms/Rain.luau when a drop lands at `at` (point: the circle's centre; stay: the cast's counter, how many
-- drops each body has stood in the circle for; hits: drops that hit each body, for MaxHitsEach). Counts who is
-- standing in the circle now, then hits everyone near the drop for the ramped damage.
function FrostbiteMist.rainDrop(ctx, at: Vector3, point: Vector3, stay: { [Model]: number }, hits: { [Model]: number })
	local spell = ctx.spell
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		local o = vRoot and (vRoot.Position - point)
		if o and Vector3.new(o.X, 0, o.Z).Magnitude <= spell.Radius and o.Y > -3 and o.Y < 9 then
			stay[victim] = (stay[victim] or 0) + 1
		else
			stay[victim] = nil -- left the circle: the count starts again
		end
	end
	local struck = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and (hits[victim] or 0) < spell.MaxHitsEach then
			local o = vRoot.Position - at
			if Vector3.new(o.X, 0, o.Z).Magnitude <= spell.DropRadius and o.Y > -2 and o.Y < 7 then
				hits[victim] = (hits[victim] or 0) + 1
				local n = math.max((stay[victim] or 1) - 1, 0)
				local damage = FrostbiteMist.ramp(spell, n)
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = at + Vector3.new(0, 10, 0),
					dir = Vector3.new(o.X, 0, o.Z),
					point = vRoot.Position,
					damage = damage,
				})
				if outcome == "hit" then
					table.insert(struck, { victim = victim, level = n + 1, damage = damage })
				end
			end
		end
	end
	if #struck > 0 then
		FrostbiteMist.send(ctx, "bite", { point = at, hits = struck, maxDamage = spell.MaxDamage })
	end
end

-- ===== Hook (Reel.Bite) =====

-- From Forms/Reel.luau while it drags `victim` (state: { n = bites so far }). One ramped bite, no shove.
function FrostbiteMist.reelBite(ctx, victim: Model, state, from: Vector3)
	local b = ctx.spell.Reel and ctx.spell.Reel.Bite
	if not b or not biteable(victim, ctx.caster) then
		return
	end
	local struck = {}
	local stayed = { [victim] = state.n }
	if biteOne(ctx, victim, from, b, stayed, struck) == "hit" then
		state.n = stayed[victim]
		FrostbiteMist.send(ctx, "bite", { point = from, hits = struck, maxDamage = b.MaxDamage })
	end
end

return FrostbiteMist
