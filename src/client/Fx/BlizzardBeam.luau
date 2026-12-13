-- Blizzard Beam look (Epic wave 3, Beam + Frost + Wind: "Straight beam held ~1.5 s, made of Blizzard"; Strong
-- Slow). Server: Forms/Beam.luau with option Drift (snow blown off the beam settles on everyone standing within
-- Drift.Radius studs of it, slowing them too, not just the body it strikes). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Blizzard's palette and pieces (Fx/BlizzardKit.luau); its own shape: not a
-- storm on a spot, a held gale: a narrow white jet of driving snow blasted from the palm, with wind crescents
-- tearing along it and snow blowing off its sides out to the drift's reach.
--
-- In plain words, phase by phase:
--   charge   (pose "BlizzardBeam": the right palm drawn back at the shoulder, the left hand bracing the forearm) a
--            knot of snow whirled together in the right palm.
--   fire     frame one: a white star and a gust at the palm, the full-length jet at once: a thin white core, a pale
--            ice-blue rim and a wide soft halo (visible on the dark floor); dense driven snow streaks racing along
--            it, wind crescents tearing along it every few frames, flakes blowing off its sides and drifting down
--            to the Drift reach, the floor under it combed with wind lines and frosted.
--            Where it lands: snow blasting off the surface, a cold light; a held body flashes ice blue (once a
--            second) with snow bursting off it.
--   stop     the jet thins and is gone, a last puff of flakes at the palm.
-- Built on BeamRig (Fx/Beam.luau Own). Interface: BlizzardBeam.charge (Charge.luau OWN), cast (Beam.luau Own), hit
-- (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Kit = require(script.Parent.Kit)
local Frost = require(script.Parent.Frost)
local Wind = require(script.Parent.Wind)
local BK = require(script.Parent.BlizzardKit)

local BlizzardBeam = {}

function BlizzardBeam.charge(data, windUp: number)
	return BK.palmCharge(data, windUp, { size = 1 })
end

function BlizzardBeam.cast(data)
	local el, spell = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local drift = (spell.Drift and spell.Drift.Radius) or 5
	local beams = {}
	local startPart, endPart, side, jetAtt, endAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local nextCrescent, nextBurst, nextComb, nextFrost = 0.05, 0, 0, 0
	local budget

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(e) })
			local a0 = Instance.new("Attachment")
			a0.Parent = startPart
			local a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			-- the thin white core, the pale ice-blue rim, the wide soft halo
			for _, w in ipairs({
				{ 0.2, BK.WHITE, 0, 1, nil },
				{ 0.7, el.Primary, 0.5, 1, nil },
				{ 3, el.Secondary, 0.82, 0.5, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.7, w[1] * 1.5 -- the gale widens as it goes
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			local len = (e - s).Magnitude
			jetAtt = Instance.new("Attachment")
			jetAtt.Parent = startPart
			-- dense driven snow racing along the jet
			table.insert(
				emitters,
				Common.emitter(
					jetAtt,
					BK.snow(el, {
						Rate = 120 * math.max(budget.lod, 0.4),
						SpreadAngle = Vector2.new(3, 3),
						Speed = NumberRange.new(80, 100),
						Drag = 0,
						Acceleration = Vector3.zero,
						Size = Common.nseq({ { 0, 0.16 }, { 1, 0.1 } }),
						Squash = Common.nseq({ { 0, 3.5 }, { 1, 2 } }),
						Lifetime = NumberRange.new(math.clamp(len / 90, 0.1, 0.65)),
					})
				)
			)
			-- the side: a long invisible box along the jet; flakes blow off it and drift out to the Drift reach
			side = Common.part({
				Size = Vector3.new(0.6, 0.6, math.max(len - 2, 1)),
				CFrame = CFrame.lookAt(s:Lerp(e, 0.5), e),
				Transparency = 1,
			})
			table.insert(
				emitters,
				Common.emitter(
					side,
					BK.flakes(el, {
						Shape = Enum.ParticleEmitterShape.Box,
						Rate = len * 2.2 * math.max(budget.lod, 0.4),
						Speed = NumberRange.new(drift * 0.8, drift * 1.4),
						Drag = 1.5,
						Acceleration = Vector3.new(0, -4, 0),
						Lifetime = NumberRange.new(0.7, 1),
					})
				)
			)
			-- snow blasting off where it lands
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					BK.snow(el, {
						Rate = 0,
						SpreadAngle = Vector2.new(70, 70),
						Speed = NumberRange.new(14, 26),
						Drag = 3,
					})
				)
			)
			budget:take("emitters", #emitters)
			endLight = if budget:take("lights", 1) > 0 then Common.light(endPart, el.Light, 10, 1) else nil
			Kit.starFlash(s, el.Primary, 4, 2, { pop = false })
			BK.gust(s, (e - s).Unit, el, 1.3, budget)
			Kit.floorLight(s, el.Light, 9, 1.3, 0.4, { budget = budget })
			if hit then
				Kit.starFlash(e + n * 0.5, el.Core, 3, 2, { pop = false })
			end
			Common.sound("BeamFire", s)
			Common.sound("GustCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local len = (e - s).Magnitude
			side.Size = Vector3.new(0.6, 0.6, math.max(len - 2, 1))
			side.CFrame = CFrame.lookAt(s:Lerp(e, 0.5), e)
			local flick = 0.85 + math.random() * 0.3
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.7 * flick
				b.beam.Width1 = b.width * 1.5 * flick
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			local d = if len > 1e-3 then (e - s) / len else Vector3.zAxis
			-- wind crescents tearing along the jet
			nextCrescent -= dt
			if nextCrescent <= 0 and len > 3 then
				nextCrescent = 0.09
				local p = s + d * (math.random() * len)
				Wind.crescent(CFrame.lookAt(p, p + d) * CFrame.Angles(0, 0, math.random() * math.pi * 2), {
					el = el,
					size = 2.6,
					time = 0.2,
					sweep = if math.random() < 0.5 then 1.2 else -1.2,
					drift = d * 40,
					color = el.Secondary,
					alpha = 0.4,
					budget = budget,
					minor = true,
				})
			end
			-- snow blasting off the surface where it lands; a held body flashes
			nextBurst -= dt
			if hit and nextBurst <= 0 then
				nextBurst = 0.08
				(emitters[3] :: ParticleEmitter):Emit(Kit.budget.count(4, budget.lod))
			end
			local victim = hit and Frost.bodyOf(hit.Instance)
			if victim then
				BK.overlay(victim)
			end
			-- the floor under it combed by the gale and frosted
			nextComb -= dt
			if nextComb <= 0 and budget.lod >= 0.5 and len > 4 then
				nextComb = 0.15
				local p = s + d * (math.random() * len)
				Wind.streaks(p, d, 1, 5, { life = 0.8, spread = drift * 0.8 })
			end
			nextFrost -= dt
			if nextFrost <= 0 and len > 4 then
				nextFrost = 0.3
				-- the drift: bodies beside the jet flash ice blue too (the server slows them)
				for _, body in ipairs(Wind.victims(s:Lerp(e, 0.5), len / 2 + drift, data.caster)) do
					local br = body:FindFirstChild("HumanoidRootPart") :: BasePart?
					if br then
						local k = math.clamp((br.Position - s):Dot(d), 0, len)
						if (br.Position - (s + d * k)).Magnitude <= drift then
							BK.overlay(body)
						end
					end
				end
				local p = s + d * ((0.3 + math.random() * 0.7) * len)
				local g = Kit.findGround(p, Vector3.yAxis, 10)
				if g then
					Kit.groundMark("frost", g.position, g.normal, drift * 0.9, { el = el, life = 2.5 })
				end
			end
			if t < 0.05 then
				Common.shake(0.15, 0.1, s, 30)
			end
		end,
		stop = function(s, _e, _n, fired)
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			for _, b in ipairs(beams) do
				Kit.fade(b.beam, 0.15)
			end
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			Common.cleanup(side, 1.5)
			local _, att = Common.anchor(CFrame.new(s), 1.2)
			Common.burst(att, Kit.budget.count(8, budget.lod), BK.flakes(el, { Speed = NumberRange.new(3, 6) }))
		end,
	})
end

-- BodyHit: the held body is drawn by cast; this adds snow bursting off it (and the drift's victims)
function BlizzardBeam.hit(point: Vector3, el, data)
	BK.hit(point, el, data)
end

return BlizzardBeam
