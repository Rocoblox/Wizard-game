-- Crystal Shock Beam look (Epic wave 2, Beam + Frost + Lightning: "straight beam held ~1.5 s, made of Crystal Shock";
-- Slow, Shock). Server: Forms/Beam.luau with option Crystals (Forms/ShockCrystals.luau, Shape "line": on its first
-- moment a row of shock crystals erupts along the ground under the beam and stands after it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal Shock's palette and pieces (Fx/CrystalShockKit.luau), its own
-- shape: a held beam of cold current from the open palm, jagged arcs coiling round a white core, frost spraying off
-- where it lands, and the ground under it bursting into a row of charged quartz.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockBeam": the right arm drawn back, palm open at the shoulder, the left hand on the right
--            forearm) a quartz point grows on the palm; current crawls up the forearm.
--   fire     (the right arm thrust straight out, the left still bracing it) a white + gold star at the palm and a
--            thin electric ring; the beam: a white core, an ice-blue line, a wide soft cyan halo (visible on the dark
--            floor), jagged blue-white arcs coiling round it every frame, glitter falling off it; where it lands a
--            gold-white spark, frost spraying out, ice chips, a cold light. The row of crystals punches up along the
--            ground under it one after another (the server's Crystals), current running up inside them.
--   end      the beam thins out, a last spark at the palm; the crystals hum and pop one by one later.
--   hit      the held body flashes electric blue with current crawling over it (once a second at most).
--
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Beam.luau Own), crystals / touch (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local CSK = require(script.Parent.CrystalShockKit)

local CrystalShockBeam = {}

local WHITE = CSK.WHITE
local ARC = CSK.ARC

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

-- ===== charge =====

function CrystalShockBeam.charge(data, windUp: number)
	return CSK.palmCharge(data, windUp, { length = 1, side = 3 })
end

-- ===== the beam =====

function CrystalShockBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, endAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local nextArc, nextSpray, nextMark = 0, 0, 0
	local lastMark: Vector3? = nil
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
			-- the white core, the ice-blue line, the wide soft cyan halo
			for _, w in ipairs({
				{ 0.24, WHITE, 0, 1, nil },
				{ 0.7, ARC, 0.35, 1, nil },
				{ 3.4, el.Primary, 0.72, 0.8, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1], w[1]
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			-- glitter falling off the beam near the hand
			local jet = Instance.new("Attachment")
			jet.Parent = startPart
			table.insert(
				emitters,
				Common.emitter(
					jet,
					Frost.glitterProps({
						Rate = 30 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(4, 4),
						Speed = NumberRange.new(30, 50),
						Acceleration = Vector3.new(0, -10, 0),
						Lifetime = NumberRange.new(0.3, 0.6),
					})
				)
			)
			-- frost spraying out where it lands
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					Frost.mist({
						Rate = 10 * math.max(budget.lod, 0.4),
						Speed = NumberRange.new(4, 8),
						Drag = 3,
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
						Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.4, 0.6),
					})
				)
			)
			budget:take("emitters", #emitters)
			endLight = if budget:take("lights", 1) > 0 then Common.light(endPart, el.Light, 12, 1.2) else nil
			Kit.starFlash(s, WHITE, 2.6, 2, { pop = false })
			Kit.starFlash(s, el.Secondary, 4, 2)
			Shock.ring(s, (e - s).Unit, 0.4, 2.8, 0.18, { color = el.Secondary })
			Kit.floorLight(s, el.Light, 9, 1.3, 0.4, { budget = budget })
			if hit then
				Shock.spark(e + n * 0.4, 2.4, 2, ARC)
			end
			Common.sound("BeamFire", s)
			Common.sound("ZapStrike", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local flick = 0.85 + math.random() * 0.3
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * flick
				b.beam.Width1 = b.width * flick * 1.1
			end
			if endLight then
				endLight.Brightness = (if hit then 1.4 else 0.5) * flick
			end
			-- jagged arcs coiling round the beam
			nextArc -= dt
			local len = (e - s).Magnitude
			if nextArc <= 0 and len > 2 then
				nextArc = 0.035
				local d = (e - s).Unit
				local k0 = math.random() * 0.7
				local k1 = math.min(k0 + 0.1 + math.random() * 0.25, 1)
				local a = s + d * len * k0 + CSK.randomUnit() * 0.5
				local b = s + d * len * k1 + CSK.randomUnit() * 0.5
				Common.arc(a, b, WHITE, 0.05, 0.05, nil, 4)
				Common.arc(a, b, ARC, 0.14, 0.05, nil, 4)
			end
			nextSpray -= dt
			if hit and nextSpray <= 0 then
				nextSpray = 0.1
				Shock.spark(e + n * 0.3, 1.6 + math.random(), 1, ARC)
				Kit.sparks(
					e + n * 0.3,
					4,
					{ el = el, core = WHITE, color = el.Secondary, dir = n, spread = 70, budget = budget }
				)
				local _, att = Common.anchor(CFrame.lookAt(e + n * 0.3, e + n * 2), 1)
				Frost.chips(att, Kit.budget.count(4, budget.lod), {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(70, 70),
					Speed = NumberRange.new(6, 14),
				})
			end
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				CSK.overlay(victim, el)
			elseif hit then
				nextMark -= dt
				if nextMark <= 0 and (not lastMark or (e - lastMark).Magnitude > 2) then
					nextMark = 0.2
					lastMark = e
					Kit.groundMark("frost", e, n, 3, { el = el, life = 3, budget = budget })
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
			Shock.spark(s, 1.4, 2, ARC)
		end,
	})
end

-- ===== the row of crystals, a struck body =====

CrystalShockBeam.crystals = CSK.field
CrystalShockBeam.touch = CSK.touch

function CrystalShockBeam.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockBeam
