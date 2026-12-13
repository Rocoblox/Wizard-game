-- Dark Flame Beam look (Epic wave 2, Fire + Shadow + Beam = a Beam made of Dark Flame, Wizard Combo Spells §6; Long
-- Burn). Server: Forms/Beam.luau with option Chain (the black fire spreads off the body the beam holds and leaps on
-- to the nearest bodies, Forms/Chain.luau; SpellStep fx "DarkFlameBeam" step "jump"). Colours: Config
-- Elements.DarkFlame; family pieces in Fx/DarkFlameKit.luau. Its own shape (W-038): not a cone, a straight torrent of
-- black fire pushed out from between both palms, on a thin pale-violet core so it reads on a dark floor.
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameBeam": both palms cupped together by the right hip, the body coiled) black fire gathers
--            between the palms round a pale violet heart, violet sparks drawn in, a cold violet floor light.
--   fire     frame one: a violet star and a cone of black fire at the palms, the full-length beam at once: a thin
--            pale-violet core, a violet rim, a wide soft violet glow, and black flames on violet streaming down it,
--            thin black smoke curling off the top. Where it lands black fire splashes and rolls off the surface and
--            scorches it; a held body flashes violet (once a second).
--   spread   every Chain.Every s (server): black fire leaps off the held body in an arc to the nearest bodies, one
--            after another; each catches alight in a burst of black fire.
--   stop     the beam thins out; a last puff of black smoke off the palms.
-- Built on BeamRig (Fx/Beam.luau Own). Interface: charge (Charge.luau OWN), cast (Beam.luau Own), jump (SpellStep),
-- hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local FR = require(script.Parent.FireReactions)
local DK = require(script.Parent.DarkFlameKit)

local DarkFlameBeam = {}

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

function DarkFlameBeam.charge(data, windUp: number)
	return DK.charge(data, windUp, { size = 1.3 })
end

function DarkFlameBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, endAtt, streamAtt
	local emitters: { ParticleEmitter } = {}
	local nextSplash, nextBurn = 0.05, 0
	local lastBurn: Vector3? = nil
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
			-- a thin pale-violet core, the violet rim, a wide soft violet glow (visible on the dark floor), and a
			-- dark band just outside the rim (the black fire's shadow)
			for _, w in ipairs({
				{ 0.2, el.Core, 0, 1, nil },
				{ 0.75, el.Secondary, 0.35, 1, nil },
				{ 3.2, el.Primary, 0.8, 0.7, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.7, w[1]
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			-- black fire on violet streaming down the beam from the palms, thin smoke curling off the top
			streamAtt = Instance.new("Attachment")
			streamAtt.Parent = startPart
			local lod = math.max(budget.lod, 0.4)
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					DK.violet(el, {
						Rate = 50 * lod,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(4, 4),
						Speed = NumberRange.new(45, 60),
						Size = Common.nseq({ { 0, 0.9 }, { 1, 2.8 } }),
						Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.4 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.25, 0.4),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					DK.black(el, {
						Rate = 45 * lod,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(4, 4),
						Speed = NumberRange.new(44, 58),
						Size = Common.nseq({ { 0, 0.7 }, { 1, 2.1 } }),
						Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.3 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.25, 0.4),
						ZOffset = 0.3,
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					DK.smoke(el, {
						Rate = if budget.lod > 0.3 then 14 else 0,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(6, 6),
						Speed = NumberRange.new(30, 42),
						Acceleration = Vector3.new(0, 5, 0),
						Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
						Lifetime = NumberRange.new(0.4, 0.6),
						ZOffset = -1,
					})
				)
			)
			-- where it lands: black fire splashing and rolling off the surface, violet streak sparks
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					DK.black(el, {
						Rate = 14,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(70, 70),
						Speed = NumberRange.new(5, 10),
						Acceleration = Vector3.new(0, 8, 0),
						Size = Common.nseq({ { 0, 1.4 }, { 1, 3 } }),
						Lifetime = NumberRange.new(0.3, 0.45),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					DK.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
						Rate = 36,
						Speed = NumberRange.new(14, 30),
						SpreadAngle = Vector2.new(75, 75),
						EmissionDirection = Enum.NormalId.Front,
						Acceleration = Vector3.new(0, -25, 0),
						Drag = 3,
						Lifetime = NumberRange.new(0.2, 0.4),
					})
				)
			)
			budget:take("emitters", 5)
			Kit.starFlash(s, el.Primary, 5, 2, { core = el.Core })
			local _, mz = Common.anchor(CFrame.lookAt(s, e), 1.2)
			DK.flipBurst(
				mz,
				DK.FLAME,
				4,
				DK.black(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(25, 25),
					Speed = NumberRange.new(12, 20),
					Drag = 6,
					Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
					Lifetime = NumberRange.new(0.25, 0.35),
				}),
				{ budget = Kit.budget.new(s, mine) }
			)
			Kit.floorLight(s:Lerp(e, 0.3), el.Light, 14, 1.6, data.beamTime or 1.8, { budget = budget })
			if hit then
				DK.scorch(e, n, 3, el, Kit.budget.new(e, mine), 2)
			end
			Common.sound("BeamFire", s)
			Common.sound("FlameCast", s)
		end,
		step = function(_dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local len = (e - s).Magnitude
			local flick = 0.85 + math.random() * 0.3
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.7 * flick
				b.beam.Width1 = b.width * flick
			end
			-- the flames stream only as far as the beam reaches
			local reach = if len > 1 then math.clamp(len / 52, 0.1, 1) else 0.1
			for i = 1, 3 do
				local em = emitters[i]
				if em then
					em.Lifetime = NumberRange.new(reach * 0.75, reach * 0.9)
				end
			end
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary)
			end
			nextSplash -= _dt
			if nextSplash <= 0 then
				nextSplash = 0.16
				DK.flipBurst(
					e + n * 0.4,
					DK.FLAME,
					1,
					DK.violet(el, {
						Size = Common.nseq({ { 0, 2 }, { 1, 3.8 } }),
						Speed = NumberRange.new(4, 8),
						Acceleration = Vector3.new(0, 8, 0),
						Lifetime = NumberRange.new(0.3, 0.4),
					}),
					{ lod = budget.lod }
				)
			end
			if hit and not victim then
				nextBurn -= _dt
				if nextBurn <= 0 and (not lastBurn or (e - lastBurn).Magnitude > 1.5) then
					nextBurn = 0.2
					lastBurn = e
					Ground.scorch(e, n, 3 + math.random(), 2.5, 0.35)
				end
			end
			if t < 0.05 then
				Common.shake(0.2, 0.1, s, 30)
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
				Kit.fade(b.beam, 0.2)
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			DK.flipBurst(
				s,
				"SmokeRoll",
				2,
				DK.smoke(el, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
		end,
	})
end

-- SpellStep "jump" (Forms/Chain.luau via the Beam's Chain option): black fire leaping off one body in an arc on to
-- the next, which catches alight in a burst of black fire
function DarkFlameBeam.jump(data)
	local el = Common.element(data.spell)
	local from: Vector3, to: Vector3 = data.from, data.to
	if not from or not to then
		return
	end
	local mine = Kit.isMine(data.caster, data.victim)
	local d = to - from
	local mid = from:Lerp(to, 0.5) + Vector3.new(0, math.min(d.Magnitude * 0.3, 4), 0)
	local jobs = {}
	local steps = 10
	for i = 1, steps do
		local k = i / steps
		jobs[i] = { at = from:Lerp(mid, k):Lerp(mid:Lerp(to, k), k), n = 1 } -- a soft arc
	end
	local arc = {
		Size = Common.nseq({ { 0, 1.5 }, { 1, 2.4 } }),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, 4, 0),
		Lifetime = NumberRange.new(0.3, 0.42),
	}
	local b1 = Kit.budget.new(to, mine)
	Kit.emitMany(DK.violet(el, table.clone(arc)), jobs, { lanes = 2, budget = b1 })
	local blackArc = table.clone(arc)
	blackArc.Size = Common.nseq({ { 0, 1.1 }, { 1, 1.8 } })
	blackArc.ZOffset = 0.3
	Kit.emitMany(DK.black(el, blackArc), jobs, { lanes = 2, budget = b1 })
	-- the body it lands on catches alight
	local b2 = Kit.budget.new(to, mine)
	DK.burst(to, Vector3.yAxis, el, b2, { size = 0.7, ring = false, smoke = false })
	Common.sound("FlameCast", to)
end

-- BodyHit: the beam's held body (every tick: drawn at most twice a second) and the bodies the fire leaps to
function DarkFlameBeam.hit(point: Vector3, el, data)
	DK.hit(point, el, data, 0.85)
end

return DarkFlameBeam
