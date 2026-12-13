-- Form "LaserOrb" (Rare Technique, Beam + Orb, cast in Arcane; Wizard Combo Spells §5 row 14):
-- "A floating orb that fires short beams around it."
-- After the charge the orb floats from the palm along the aim (flat, Hover studs over the ground) at Speed studs/s
-- for up to Range studs, stopping short of walls. There it hangs for Duration seconds and every Every seconds fires
-- Beams short beams (BeamLength studs) out around it, evenly spread and turning Turn degrees each pulse, like a
-- lighthouse. A beam stops at walls; everyone it touches (within BeamRadius) is hit once per pulse.
-- Every screen draws it (client Fx/LaserOrb.luau, "SpellStep" launch / pulse / fade).
-- Option EndBlast {Radius, Damage, EdgeForce, Knock} (Epic Spinning Fire Orb): when its time is up the orb bursts,
-- hitting everyone within Radius (TechniqueKit.slamArea); "fade" then carries blast = Radius and victims.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)

local LaserOrb = {}

function LaserOrb.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local spell = ctx.spell
	local params = Kit.params()
	local from: Vector3 = ctx.origin
	local dir = Kit.aimDir(ctx)
	local aimDist = Vector3.new(ctx.aim.X - from.X, 0, ctx.aim.Z - from.Z).Magnitude
	local dist = math.clamp(aimDist, 6, spell.Range)
	local wall = workspace:Spherecast(from, 1.2, dir * dist, params)
	local reach = if wall then math.max(wall.Distance - 1.5, 1) else dist
	local park = from + dir * reach
	local g = Kit.ground(park, params, 4, 20)
	if g then
		park = Vector3.new(park.X, g.Y + spell.Hover, park.Z)
	end
	local travel = reach / spell.Speed
	local pulses = math.max(math.floor(spell.Duration / spell.Every + 1e-3), 1)
	local phase = math.atan2(dir.X, dir.Z)

	Kit.send("LaserOrb", "launch", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		from = from,
		park = park,
		travel = travel,
		duration = spell.Duration,
	})
	task.wait(travel)

	local turn = math.rad(spell.Turn)
	for i = 0, pulses - 1 do
		local ends: { Vector3 } = {}
		local struck: { Model } = {}
		local hitThisPulse: { [Model]: boolean } = {}
		for b = 0, spell.Beams - 1 do
			local a = phase + i * turn + b * (2 * math.pi / spell.Beams)
			local d = Vector3.new(math.sin(a), 0, math.cos(a))
			local r = workspace:Raycast(park, d * spell.BeamLength, params)
			local stop = if r then r.Position else park + d * spell.BeamLength
			table.insert(ends, stop)
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and not hitThisPulse[victim] and Targets.root(victim)
				if vRoot then
					-- bodies are tall: measure flat, and allow a body's height up or down
					local vp = vRoot.Position
					local flatD = Kit.toSegment(
						Vector3.new(vp.X, 0, vp.Z),
						Vector3.new(park.X, 0, park.Z),
						Vector3.new(stop.X, 0, stop.Z)
					)
					if flatD <= spell.BeamRadius and math.abs(vp.Y - park.Y) <= 3.5 then
						hitThisPulse[victim] = true
						local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = park,
							dir = d,
							point = Vector3.new(vp.X, park.Y, vp.Z),
						})
						if outcome == "hit" then
							table.insert(struck, victim)
						end
					end
				end
			end
		end
		Kit.send("LaserOrb", "pulse", {
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			index = i,
			park = park,
			ends = ends,
			victims = struck,
		})
		task.wait(spell.Every)
	end

	local eb = spell.EndBlast
	local blasted = nil
	if eb then
		blasted = Kit.slamArea(ctx, park, eb.Radius, eb.EdgeForce or 0.5, { damage = eb.Damage, knock = eb.Knock })
	end
	Kit.send("LaserOrb", "fade", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		park = park,
		blast = if eb then eb.Radius else nil,
		victims = blasted,
	})
end

return LaserOrb
