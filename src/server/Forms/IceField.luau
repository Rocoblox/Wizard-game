-- Form "IceField" (Rare, the Frost Reactions, Wizard Combo Spells §4): a frost hazard that stands on the aimed spot
-- for a while. The spot is the aim, no further than Range, dropped onto the ground (Pillar.spot). Three kinds, by the
-- spell's Field (every number in Config.Spells.List.<spell>, all PLACEHOLDER, W-015):
--   "Crystals" (Crystal Shock: "ice crystals pop up and shock anyone who touches them"): after Warning s a cluster of
--              Crystals crystals bursts out within Radius (the server picks where, so every screen draws them in the
--              same places). Whoever stands within CrystalReach of one when they burst takes Damage; for Duration s
--              anyone who touches one takes TouchDamage, at most once every TouchEvery s per person.
--   "Storm"    (Blizzard: "a snowstorm area that slows heavily"): after Warning s, for Duration s, everyone inside the
--              Radius x Height cylinder takes Damage every TickEvery s (with the Effect: Strong Slow).
--   "Mist"     (Frostbite: "a cold dark mist that hurts more the longer you stay"): like Storm, but each tick does
--              Damage + Ramp x (ticks already stayed in a row), at most MaxDamage; stepping out resets the count.
-- Every hit goes through HitService (it applies Effect and ExtraEffects); never the caster; knocked-down bodies are
-- shielded there (W-028). The field is only drawn: client Fx/<spell id>.luau through the "SpellStep" message
-- (TechniqueKit.send): cast(data) at the release, burst(data) when the crystals burst (with the bodies hit),
-- touch(data) for every crystal shock, tick(data) for every storm / mist tick that hit someone. Nothing in it is
-- solid.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Pillar = require(script.Parent.Pillar)
local TechniqueKit = require(script.Parent.TechniqueKit)
local WindCarry = require(script.Parent.WindCarry)

local IceField = {}

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function inside(point: Vector3, radius: number, height: number, pos: Vector3): boolean
	local o = pos - point
	return Vector3.new(o.X, 0, o.Z).Magnitude <= radius and o.Y > -3 and o.Y < height
end

-- Bodies that can be hit now (not the caster, alive, not underground).
local function others(caster: Model): { Model }
	local out = {}
	for _, victim in ipairs(Targets.all()) do
		if victim ~= caster and Targets.isAlive(victim) and not victim:GetAttribute("Burrowed") then
			table.insert(out, victim)
		end
	end
	return out
end

-- Where the crystals stand: one near the middle, the rest spread round it (not too close to each other), each
-- dropped onto the ground. Returns their foot points.
local function crystalSpots(point: Vector3, spell): { Vector3 }
	local spots = { point }
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	for _, t in ipairs(Targets.all()) do
		table.insert(ignore, t)
	end
	params.FilterDescendantsInstances = ignore
	local tries = 0
	while #spots < spell.Crystals and tries < 60 do
		tries += 1
		local a = math.random() * math.pi * 2
		local r = spell.Radius * (0.35 + 0.65 * math.sqrt(math.random()))
		local p = point + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local ok = true
		for _, s in ipairs(spots) do
			if flatDist(s, p) < spell.CrystalReach * 1.1 then
				ok = false
				break
			end
		end
		if ok then
			local hit = workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), params)
			table.insert(spots, if hit then hit.Position else p)
		end
	end
	return spots
end

local function crystals(ctx, point: Vector3, spots: { Vector3 })
	local spell = ctx.spell
	local function touching(pos: Vector3): Vector3?
		for _, s in ipairs(spots) do
			local o = pos - s
			if Vector3.new(o.X, 0, o.Z).Magnitude <= spell.CrystalReach and o.Y > -2.5 and o.Y < 7 then
				return s
			end
		end
		return nil
	end
	-- the burst: whoever stands on a crystal takes the full hit
	local last: { [Model]: number } = {}
	local struck: { Model } = {}
	for _, victim in ipairs(others(ctx.caster)) do
		local vRoot = Targets.root(victim)
		local s = vRoot and touching(vRoot.Position)
		if s and vRoot then
			last[victim] = os.clock()
			local outcome = HitService.hit(
				ctx.caster,
				victim,
				ctx.spellId,
				{ from = s - Vector3.new(0, 1, 0), point = vRoot.Position }
			)
			if outcome == "hit" then
				table.insert(struck, victim)
			end
		end
	end
	TechniqueKit.send(ctx.spellId, "burst", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = point,
		crystals = spots,
		victims = struck,
	})
	-- while they stand: touching one shocks you
	local untilT = os.clock() + spell.Duration
	while os.clock() < untilT do
		task.wait(0.1)
		for _, victim in ipairs(others(ctx.caster)) do
			local vRoot = Targets.root(victim)
			local s = vRoot and touching(vRoot.Position)
			if s and vRoot and os.clock() - (last[victim] or -99) >= spell.TouchEvery then
				last[victim] = os.clock()
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = s,
					point = vRoot.Position,
					damage = spell.TouchDamage,
				})
				TechniqueKit.send(ctx.spellId, "touch", {
					caster = ctx.caster,
					spell = ctx.spellId,
					point = point,
					crystal = s,
					victim = victim,
					outcome = outcome,
				})
			end
		end
	end
end

local function area(ctx, point: Vector3)
	local spell = ctx.spell
	local height = spell.Height or 10
	local stayed: { [Model]: number } = {} -- ticks in a row each body has been inside (Mist)
	local untilT = os.clock() + spell.Duration
	while os.clock() < untilT do
		local seen: { [Model]: boolean } = {}
		local struck: { any } = {}
		for _, victim in ipairs(others(ctx.caster)) do
			local vRoot = Targets.root(victim)
			if
				vRoot
				and inside(point, spell.Radius, height, vRoot.Position)
				and not victim:GetAttribute("Ragdolled") -- (down or carried: the tick would only flash its shield)
			then
				seen[victim] = true
				local n = stayed[victim] or 0
				local damage = spell.Damage
				if spell.Ramp then
					damage = math.min(spell.Damage + spell.Ramp * n, spell.MaxDamage or math.huge)
				end
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = point,
					point = vRoot.Position,
					damage = damage,
				})
				if outcome == "hit" then
					if spell.Carry then -- Blizzard: swept up into the storm, limp (Forms/WindCarry.luau)
						WindCarry.carry(victim, point, spell.Carry)
					end
					stayed[victim] = n + 1
					-- every screen shows who the storm / mist is biting (and how deep the frostbite has got)
					table.insert(struck, { victim = victim, level = n + 1, damage = damage })
				end
			end
		end
		if #struck > 0 then
			TechniqueKit.send(ctx.spellId, "tick", {
				caster = ctx.caster,
				spell = ctx.spellId,
				point = point,
				hits = struck,
				maxDamage = spell.MaxDamage,
			})
		end
		for victim in pairs(stayed) do
			if not seen[victim] then
				stayed[victim] = nil -- stepped out: the count starts again
			end
		end
		task.wait(spell.TickEvery)
	end
end

function IceField.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point, normal = Pillar.spot(ctx)
	local spots = if spell.Field == "Crystals" then crystalSpots(point, spell) else nil
	TechniqueKit.send(ctx.spellId, "cast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		origin = ctx.origin,
		point = point,
		normal = normal,
		warning = spell.Warning,
		duration = spell.Duration,
		crystals = spots,
		seq = ctx.seq,
	})
	task.wait(spell.Warning)
	if spots then
		crystals(ctx, point, spots)
	else
		area(ctx, point)
	end
end

return IceField
