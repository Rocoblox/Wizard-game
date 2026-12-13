-- Form "Prism" (Rare: Frost + Light, Wizard Combo Spells §4 row 13: "an ice crystal that splits into several light
-- beams"; effects Slow + Heal). Every number is in Config.Spells.List.Prism (all PLACEHOLDER, W-015).
--
--   1. After the charge (CastCharge, W-037) a crystal is flung from the palm and hangs Distance studs ahead along
--      the aim (closer if a wall is in the way), reaching its spot in Travel s.
--   2. Light gathers in it for Warning s (so it can be dodged).
--   3. It splits the light into Beams beams fanned FanAngle degrees wide (round the vertical, centred on the aim)
--      that fire for BeamTime s. Each beam ends at the first wall within BeamRange.
--   4. Ticks times over BeamTime (the first at once) every beam hits the first body along it (within BeamRadius
--      of the beam, plus half a body); one body is hit at most once per tick even if two beams cross it.
--      HitService applies Damage, the Effect (Heal: the CASTER gets a small share back, W-034) and ExtraEffects
--      (Slow). Never the caster. The caster can move meanwhile; the crystal stays where it hangs.
-- The crystal and beams are only drawn (client Fx/Prism.luau through "SpellStep": cast, fire, tick, stop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local TechniqueKit = require(script.Parent.TechniqueKit)

local Prism = {}

local BODY_HALF = 1.2 -- studs added to BeamRadius: a beam touching the side of a body counts

-- The beam directions: Beams spread evenly over FanAngle round the vertical, centred on `dir`.
local function fan(dir: Vector3, n: number, width: number): { Vector3 }
	local out = {}
	for i = 1, n do
		local a = if n > 1 then math.rad(-width / 2 + width * (i - 1) / (n - 1)) else 0
		table.insert(out, (CFrame.Angles(0, a, 0) * dir).Unit)
	end
	return out
end

-- Where each beam ends: the first wall or ground along it, else BeamRange.
local function ends(from: Vector3, dirs: { Vector3 }, range: number, params: RaycastParams): { Vector3 }
	local out = {}
	for i, d in ipairs(dirs) do
		local hit = workspace:Raycast(from, d * range, params)
		out[i] = if hit then hit.Position else from + d * range
	end
	return out
end

function Prism.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		return
	end
	local spell = ctx.spell
	local root: BasePart = ctx.root
	-- the palm now (the caster may have turned during the charge)
	local origin = CastPoint.origin(root, ctx.aim, ctx.spellId)
	local dir = ctx.aim - origin
	if dir.Magnitude < 1 then
		dir = root.CFrame.LookVector
	end
	dir = dir.Unit
	-- never straight up or down: the fan has to spread sideways
	if math.abs(dir.Y) > 0.85 then
		dir = (Vector3.new(dir.X, 0, dir.Z) + Vector3.new(0, math.sign(dir.Y) * 0.85, 0)).Unit
	end
	local params = TechniqueKit.params({ ctx.caster })
	-- the crystal's spot: Distance ahead, or just short of a wall
	local distance = spell.Distance
	local wall = workspace:Raycast(origin, dir * distance, params)
	if wall then
		distance = math.max((wall.Position - origin).Magnitude - 1.5, 1.5)
	end
	local crystal = origin + dir * distance
	local dirs = fan(dir, spell.Beams, spell.FanAngle)
	TechniqueKit.send("Prism", "cast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		origin = origin,
		point = crystal,
		dir = dir,
		dirs = dirs,
		travel = spell.Travel,
		warning = spell.Warning,
		beamTime = spell.BeamTime,
	})
	task.wait(spell.Travel + spell.Warning)
	local beamEnds = ends(crystal, dirs, spell.BeamRange, params)
	TechniqueKit.send("Prism", "fire", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = crystal,
		ends = beamEnds,
		beamTime = spell.BeamTime,
	})
	local ticks = math.max(spell.Ticks, 1)
	local gap = spell.BeamTime / ticks
	local reach = spell.BeamRadius + BODY_HALF
	for _ = 1, ticks do
		local hitThisTick: { [Model]: boolean } = {}
		local hits = {}
		for b, endPos in ipairs(beamEnds) do
			-- the first body along this beam
			local seg = endPos - crystal
			local len = seg.Magnitude
			local unit = if len > 1e-3 then seg / len else dirs[b]
			local best: Model?, bestT, bestPoint = nil, math.huge, nil
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
				if vRoot then
					local rel = vRoot.Position - crystal
					local t = rel:Dot(unit)
					if t > 0 and t <= len + BODY_HALF and t < bestT then
						local closest = crystal + unit * t
						if (vRoot.Position - closest).Magnitude <= reach then
							best, bestT, bestPoint = victim, t, closest
						end
					end
				end
			end
			if best and not hitThisTick[best] then
				hitThisTick[best] = true
				local vRoot = Targets.root(best)
				local outcome = HitService.hit(ctx.caster, best, ctx.spellId, {
					from = crystal,
					dir = unit,
					point = if vRoot then vRoot.Position else bestPoint,
				})
				if outcome == "hit" then
					table.insert(hits, { victim = best, point = bestPoint, beam = b })
				end
			end
		end
		if #hits > 0 then
			TechniqueKit.send(
				"Prism",
				"tick",
				{ caster = ctx.caster, spell = ctx.spellId, point = crystal, hits = hits }
			)
		end
		task.wait(gap)
	end
	TechniqueKit.send("Prism", "stop", { caster = ctx.caster, spell = ctx.spellId, point = crystal })
end

return Prism
