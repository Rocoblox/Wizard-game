-- Glacier Beam look (Epic wave 3, Frost + Earth + Beam: "straight beam held ~1.5 s, made of Glacier"; Launch, Slow).
-- Server: Forms/Beam.luau with option Spikes (new): when the beam ends, a row of glacier spikes bursts up along the
-- ground under it, racing out from the caster (Forms/GlacierSpikes.luau, SpellStep "spikes"). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Glacier's palette and pieces (Fx/GlacierKit.luau), its own shape: a
-- freezing torrent of ice blasted from both palms that frosts the ground under it as it goes, and then the ground
-- along the whole line answers with a ROW of glacier spikes.
--
-- In plain words, phase by phase:
--   charge   (pose "GlacierBeam": palms facing each other in front of the chest) a chunk of glacier ice forms between
--            the hands, cold motes drawn in, mist sinking off it.
--   fire     frame one: a star and a burst of ice chips at the hands, the full-length beam at once: a white core in a
--            pale ice-blue rim and a wide soft halo (readable on the dark floor), ice chips and glints racing along
--            it, a thin cold mist peeling off it (see-through). Where it lands: ice chips thrown out, frost and a
--            frozen crust spreading; a held body flashes glacier blue (once a second). The ground under the beam
--            frosts over bit by bit (the warning for what comes next).
--   stop     the beam thins and is gone, a last spray of chips at the hands. Then (the new behaviour) the frost line
--            trembles and a row of glacier spikes bursts up along it one cluster after another, racing out from the
--            caster, leaning forward, rock and dirt thrown up at every foot; bodies on the line are launched. The
--            row stands ~1 s with cold mist off it, then bursts in the order it rose.
--   hit      ice chips and frost burst off the body; it flashes glacier blue.
--
-- Built on BeamRig (Fx/Beam.luau Own). Interface: charge (Charge.luau OWN), cast (Beam.luau Own), spikes (SpellStep),
-- hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local GK = require(script.Parent.GlacierKit)

local GlacierBeam = {}

local WHITE = Color3.new(1, 1, 1)

-- ===== charge: a chunk of glacier ice between the palms =====

function GlacierBeam.charge(data, windUp: number)
	return GK.heldCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return GK.between(ch, data.spell)
		end,
		size = 1.4,
		from = 0.35,
	})
end

-- ===== the beam =====

function GlacierBeam.cast(data)
	local el, spell = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, endAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local nextChip, nextFrost, nextCrust = 0, 0, 0
	local crusts = 0
	local budget
	local startAt = (spell.Spikes and spell.Spikes.Start) or 5

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(e, e + n) })
			local a0 = Instance.new("Attachment")
			a0.Parent = startPart
			local a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			-- the white core, the pale ice-blue rim, the wide soft halo (visible on the dark floor)
			for _, w in ipairs({
				{ 0.32, WHITE, 0, 1, nil },
				{ 1, el.Secondary, 0.4, 0.8, nil },
				{ 3.4, el.Light, 0.78, 0.5, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.8, w[1] * 1.2
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			local jetAtt = Instance.new("Attachment")
			jetAtt.Parent = startPart
			local len = (e - s).Magnitude
			table.insert( -- ice chips racing along it
				emitters,
				Common.emitter(jetAtt, {
					Texture = Common.Tex.Shard,
					Color = Common.seq(WHITE, Frost.EDGE),
					LightEmission = 0.6,
					LightInfluence = 0.2,
					Rate = 60 * math.max(budget.lod, 0.4),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(4, 4),
					Speed = NumberRange.new(80, 100),
					Size = Common.nseq({ { 0, 0.4 }, { 1, 0.2 } }),
					Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-300, 300),
					Lifetime = NumberRange.new(math.clamp(len / 90, 0.08, 0.6)),
				})
			)
			table.insert( -- glints racing along it
				emitters,
				Common.emitter(jetAtt, {
					Texture = Common.Tex.Spark4,
					Color = Common.seq(WHITE),
					LightEmission = 1,
					Rate = 18 * math.max(budget.lod, 0.4),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(3, 3),
					Speed = NumberRange.new(60, 80),
					Size = Common.nseq({ { 0, 0.5 }, { 0.5, 0.9 }, { 1, 0 } }),
					Lifetime = NumberRange.new(math.clamp(len / 70, 0.1, 0.8)),
				})
			)
			table.insert( -- a thin cold mist peeling off it (see-through)
				emitters,
				Common.emitter(
					jetAtt,
					Frost.mist({
						Rate = 10 * math.max(budget.lod, 0.5),
						LightEmission = 0.25,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(5, 5),
						Speed = NumberRange.new(25, 45),
						Drag = 2,
						Acceleration = Vector3.new(0, -2, 0),
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 0.65 }, { 0.5, 0.8 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.6, 0.9),
					})
				)
			)
			table.insert( -- where it lands: ice chips thrown out
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.Shard,
					Color = Common.seq(Frost.EDGE, Frost.ICE),
					LightEmission = 0.5,
					LightInfluence = 0.3,
					Rate = 0,
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(60, 60),
					Speed = NumberRange.new(8, 16),
					Acceleration = Vector3.new(0, -24, 0),
					Size = Common.nseq({ { 0, 0.45 }, { 1, 0.1 } }),
					Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-200, 200),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
			budget:take("emitters", #emitters)
			endLight = if budget:take("lights", 1) > 0 then Common.light(endPart, el.Light, 10, 1) else nil
			Kit.starFlash(s, el.Core, 4, 2)
			local _, sAtt = Common.anchor(CFrame.lookAt(s, e), 1.5)
			Frost.chips(sAtt, Kit.budget.count(14, budget.lod), {
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(14, 26),
			})
			Kit.floorLight(s, el.Light, 9, 1.3, 0.4, { budget = budget })
			if hit then
				Kit.starFlash(e + n * 0.5, el.Core, 3, 2, { pop = false })
			end
			Common.sound("BeamFire", s)
			Common.sound("ShardCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local flick = 0.9 + math.random() * 0.2
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.8 * flick
				b.beam.Width1 = b.width * 1.2 * flick
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			local victim = hit and Frost.bodyOf(hit.Instance)
			-- chips thrown out where it lands; a held body flashes glacier blue (once a second: FR.overlay)
			nextChip -= dt
			if hit and nextChip <= 0 then
				nextChip = 0.08
				local em = emitters[#emitters]
				if em then
					em:Emit(Kit.budget.count(4, budget.lod))
				end
			end
			if victim then
				FR.overlay(victim, el.Primary)
			elseif hit then
				-- a frozen crust growing where it strikes the ground (a few small shards, frost)
				nextCrust -= dt
				if nextCrust <= 0 and crusts < 4 then
					nextCrust = 0.3
					crusts += 1
					local g, gn = Frost.groundUnder(e + Vector3.new(0, 2, 0), nil, 6)
					local c = GK.spike(
						"CrystalShardC",
						Mesh.along(
							g + Frost.outDir(gn, math.random() * 6.28) * math.random() - gn * 0.2,
							(gn + Frost.outDir(gn, math.random() * 6.28) * 0.6).Unit,
							math.random() * 6
						),
						1.2 + math.random() * 0.8,
						1.3
					)
					if c then
						GK.release({ c }, 1.2 + (4 - crusts) * 0.3, el, g, mine)
					end
					Kit.groundMark("frost", g, gn, 5, { el = el, life = 3, budget = budget })
				end
			end
			-- the ground under the beam frosts over bit by bit (the warning for the row of spikes)
			nextFrost -= dt
			if nextFrost <= 0 then
				nextFrost = 0.18
				local d = e - s
				local flat = Vector3.new(d.X, 0, d.Z)
				if flat.Magnitude > startAt + 1 then
					local k = math.random()
					local p = s + d * (startAt / d.Magnitude + k * (1 - startAt / d.Magnitude))
					local g = Kit.findGround(p, Vector3.yAxis, 7)
					if g then
						Kit.groundMark("frost", g.position, g.normal, 3.5, { el = el, life = 3.2, budget = budget })
					end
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
			Common.cleanup(startPart, 2)
			Common.cleanup(endPart, 2)
			local _, att = Common.anchor(CFrame.new(s), 1.2)
			Frost.chips(att, Kit.budget.count(10, budget.lod), {
				SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(3, 8),
			})
			-- (the row of spikes comes from the server: spikes below)
		end,
	})
end

-- ===== the row of glacier spikes (Forms/GlacierSpikes.luau, SpellStep "spikes") =====

function GlacierBeam.spikes(data)
	GK.row(data)
end

-- ===== a struck body =====

function GlacierBeam.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GlacierBeam
