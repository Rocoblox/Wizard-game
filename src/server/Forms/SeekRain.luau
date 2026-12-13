-- Rain option "Seek" (Epic pilot 2026-12-10: Storm Rain = Lightning + Wind + Rain, "Falls on the aimed spot after a
-- warning, made of Storm"). Not a Form of its own: Forms/Rain.luau hands a spell with Seek here after its charge.
--
-- In plain words: like every Rain, a circle on the aimed spot is marked for Warning seconds (a storm cloud boils up
-- over it, so it can be dodged), then Drops strikes come down one after another, DropGap seconds apart. The Storm's
-- own behaviour (a thundercloud that hunts its target) is carried into the Rain's shape: each strike has a
-- Seek.Chance to lock onto the body nearest its planned spot that is still inside the circle (landing within
-- Seek.Reach studs of it) instead of a random spot. Leave the circle and the storm can't follow you.
-- One body is hit by at most MaxHitsEach strikes (Shock's own immunity stops a stun-lock anyway).
-- Every screen draws the warning from "RainCast" (drops = {}) and each strike from SpellStep step "strike"
-- (client Fx/<spell id>.luau); the last strike is followed by step "fade". The server decides every hit.
-- Numbers: Config Spells (Seek = { Chance, Reach }), all PLACEHOLDER.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local Pillar = require(script.Parent.Pillar)

local SeekRain = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- the body (never the caster) nearest `at` whose root is inside the circle and that can still be struck
local function prey(ctx, center: Vector3, at: Vector3, hits: { [Model]: number }): BasePart?
	local spell = ctx.spell
	local best, bestD = nil, math.huge
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and (hits[victim] or 0) < spell.MaxHitsEach and not victim:GetAttribute("Ragdolled") then
			local o = vRoot.Position - center
			if flat(o).Magnitude <= spell.Radius + 1 and o.Y > -3 and o.Y < 9 then
				local d = flat(vRoot.Position - at).Magnitude
				if d < bestD then
					best, bestD = vRoot, d
				end
			end
		end
	end
	return best
end

-- Called by Rain.cast after the charge (the charge has already been waited for).
function SeekRain.run(ctx)
	local spell = ctx.spell
	local s = spell.Seek
	local point = Pillar.spot(ctx)
	Remotes.SpellFx:FireAllClients("RainCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = point,
		drops = {},
		warning = spell.Warning,
		gap = spell.DropGap,
		fall = spell.FallTime,
		seq = ctx.seq,
		seek = true,
	})
	task.wait(spell.Warning)
	local rng = Random.new()
	local hits: { [Model]: number } = {}
	for i = 1, spell.Drops do
		if i > 1 then
			task.wait(spell.DropGap)
		end
		local a = rng:NextNumber(0, math.pi * 2)
		local r = spell.Radius * math.sqrt(rng:NextNumber(0, 1))
		local at = point + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local seeking = false
		if rng:NextNumber() < s.Chance then
			local target = prey(ctx, point, at, hits)
			if target then
				local b = rng:NextNumber(0, math.pi * 2)
				local off = Vector3.new(math.cos(b), 0, math.sin(b)) * rng:NextNumber(0, s.Reach)
				at = Vector3.new(target.Position.X, point.Y, target.Position.Z) + off
				seeking = true
			end
		end
		if spell.FallTime > 0 then
			task.wait(spell.FallTime)
		end
		local struck = {}
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and (hits[victim] or 0) < spell.MaxHitsEach then
				local o = vRoot.Position - at
				if flat(o).Magnitude <= spell.DropRadius and o.Y > -2 and o.Y < 9 then
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = at + Vector3.new(0, 10, 0),
						dir = if flat(o).Magnitude > 0.2 then flat(o) else flat(vRoot.Position - point),
						point = vRoot.Position,
					})
					if outcome == "hit" then
						hits[victim] = (hits[victim] or 0) + 1
					end
					table.insert(struck, { victim = victim, outcome = outcome })
				end
			end
		end
		Remotes.SpellFx:FireAllClients("SpellStep", {
			spell = ctx.spellId,
			fx = ctx.spellId,
			step = "strike",
			caster = ctx.caster,
			point = at,
			center = point,
			radius = spell.DropRadius,
			index = i,
			last = i == spell.Drops,
			seeking = seeking,
			hits = struck,
		})
	end
	task.wait(0.3)
	Remotes.SpellFx:FireAllClients(
		"SpellStep",
		{ spell = ctx.spellId, fx = ctx.spellId, step = "fade", caster = ctx.caster, center = point }
	)
end

return SeekRain
