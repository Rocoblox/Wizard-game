-- Form "BounceBomb" (Rare Technique, Slam + Orb, cast in Arcane; Wizard Combo Spells §5 row 9):
-- "An orb that bounces and slams the ground each bounce."
-- After the charge the orb is lobbed from the palm along the aim (flat). It lands FirstHop studs ahead, then
-- bounces on Bounces - 1 more times, HopLength studs apart, each hop taking HopTime seconds and rising HopHeight
-- studs. Every landing is a small slam: everyone within Radius (flat) is hit and thrown up (EdgeForce at the edge),
-- at most MaxHitsEach times per cast. A wall in the way or a drop ends it early: it slams where it stops.
-- The server works the whole path out at the release, so every screen draws the same bounces
-- (client Fx/BounceBomb.luau, "SpellStep" throw / bounce).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Kit = require(script.Parent.TechniqueKit)

local BounceBomb = {}

function BounceBomb.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local spell = ctx.spell
	local dir = Kit.aimDir(ctx)
	local params = Kit.params()
	local from = ctx.origin

	-- work out the landings
	local landings: { Vector3 } = {}
	local normals: { Vector3 } = {}
	local prev = from
	for i = 1, spell.Bounces do
		local hop = if i == 1 then spell.FirstHop else spell.HopLength
		local last = false
		local low = if i == 1 then prev else prev + Vector3.new(0, 1.5, 0)
		local wall = workspace:Spherecast(low, 0.8, dir * hop, params)
		local reach = hop
		if wall then
			reach = math.max(wall.Distance - 1, 0.5)
			last = true
		end
		local flatAt = prev + dir * reach
		local g, n = Kit.ground(flatAt, params, 4, 40)
		if not g then
			-- off an edge: it drops and bursts in the air where the hop ends
			g, n = Vector3.new(flatAt.X, prev.Y - 6, flatAt.Z), Vector3.yAxis
			last = true
		end
		table.insert(landings, g :: Vector3)
		table.insert(normals, n :: Vector3)
		prev = g :: Vector3
		if last then
			break
		end
	end

	Kit.send("BounceBomb", "throw", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		from = from,
		landings = landings,
		normals = normals,
		hopTime = spell.HopTime,
		height = spell.HopHeight,
		radius = spell.Radius,
	})

	local hits: { [Model]: number } = {}
	for i, at in ipairs(landings) do
		task.wait(spell.HopTime) -- (the bomb keeps bouncing even if its caster falls: it is already thrown)
		-- option Grow (Epic Bouncing Fireball): each bounce is bigger than the last
		local radius = spell.Radius * (1 + (spell.Grow or 0) * (i - 1))
		local victims = Kit.slamArea(ctx, at, radius, spell.EdgeForce, { hits = hits, maxHits = spell.MaxHitsEach })
		Kit.send("BounceBomb", "bounce", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			index = i,
			last = i == #landings,
			point = at,
			normal = normals[i],
			radius = radius,
			victims = victims,
		})
	end
end

return BounceBomb
