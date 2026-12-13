-- Magnet Beam look (Epic wave 4, Lightning + Earth + Beam: "straight beam held ~1.5 s, made of Magnet"; Pull).
-- Server: Forms/Beam.luau with option FieldLine (Forms/MagnetField.line, SpellStep "line": when the beam ends its
-- field line stays on the ground under it and drags anyone near sideways onto it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Magnet's pieces (Fx/MagnetKit.luau); its own shape: a stream of current
-- that drags the ground's iron along with it, and leaves its field lying on the floor like a seam.
--
-- In plain words, phase by phase:
--   charge   (pose "MagnetBeam": both hands held apart, fingers clawed, pulling inward) a lodestone pulls itself
--            together between the palms, arcs jumping palm to palm.
--   fire     a star at the hands, then the full-length beam at once: a thin white core in a pale current rim and a
--            soft halo (readable on the dark floor), two hair-thin arcs twisting round it, iron grit racing along it
--            and filings streaming in over the floor toward the line under it; where it lands sparks and grit, a
--            held body flashes cobalt (once a second).
--   stop     the beam thins and is gone, the hands drop a spray of grit.
--   line     ("line", the new behaviour) along the floor under where it was, a thin soft field arc lies like a seam
--            (fading at both ends) for FieldLine.Time s: filings stream in to it from both sides, stones skid onto
--            it, crackles run along it; bodies near it are dragged onto it (Fx/Pull draws the drag on them).
--   hit      grit bursts off the body, it flashes cobalt, a few thin crackles.
--
-- Built on BeamRig (Fx/Beam.luau Own). Interface: charge (Charge.luau OWN), cast (Beam.luau Own), line (SpellStep),
-- hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MagnetKit)

local MagnetBeam = {}

local function between(ch: Model, spellId: string): Vector3?
	local p = Common.castPoint(ch, spellId)
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if p and root then
		return p - root.CFrame.LookVector * 0.6
	end
	return p
end

-- ===== charge =====

function MagnetBeam.charge(data, windUp: number)
	return MK.heldCharge(data, windUp, {
		both = true,
		size = 1.1,
		point = function(ch: Model): Vector3?
			return between(ch, data.spell)
		end,
	})
end

-- ===== the beam =====

function MagnetBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local arcs = {}
	local startPart, endPart, endAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local floorFilings, floorDisc
	local nextHit, nextArc = 0, 0
	local budget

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
			-- the white core, the pale current rim, the soft halo
			for _, w in ipairs({
				{ 0.2, MK.WHITE, 0, 1, nil },
				{ 0.7, el.Secondary, 0.45, 0.8, nil },
				{ 2.6, el.Light, 0.8, 0.5, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.8, w[1] * 1.1
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			-- two hair-thin arcs twisting round it (re-bent every few frames: it reads as current, not a laser)
			for i = 1, 2 do
				local list = MK.fieldArc(a0, a1, el, { width = 0.04, halo = 4, alpha = 0.25, parent = startPart })
				for _, b in ipairs(list) do
					b.Segments = 24
				end
				arcs[i] = list
			end
			local jetAtt = Instance.new("Attachment")
			jetAtt.Parent = startPart
			local len = (e - s).Magnitude
			table.insert( -- iron grit racing along it
				emitters,
				Common.emitter(jetAtt, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(MK.GRIT, MK.IRON),
					LightEmission = 0.1,
					LightInfluence = 0.5,
					Rate = 70 * math.max(budget.lod, 0.4),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(5, 5),
					Speed = NumberRange.new(60, 85),
					Size = Common.nseq({ { 0, 0.22 }, { 1, 0.1 } }),
					Lifetime = NumberRange.new(math.clamp(len / 75, 0.1, 0.7)),
				})
			)
			table.insert( -- glints of current riding it
				emitters,
				Common.emitter(jetAtt, {
					Texture = Common.Tex.Spark4,
					Color = Common.seq(MK.WHITE, el.Secondary),
					LightEmission = 1,
					Rate = 14 * math.max(budget.lod, 0.4),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(3, 3),
					Speed = NumberRange.new(70, 90),
					Size = Common.nseq({ { 0, 0.4 }, { 0.5, 0.7 }, { 1, 0 } }),
					Lifetime = NumberRange.new(math.clamp(len / 80, 0.1, 0.7)),
				})
			)
			table.insert( -- where it lands: grit thrown out
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(MK.GRIT, MK.IRON),
					LightInfluence = 0.6,
					Rate = 0,
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(60, 60),
					Speed = NumberRange.new(8, 16),
					Acceleration = Vector3.new(0, -35, 0),
					Size = Common.nseq({ { 0, 0.22 }, { 1, 0.08 } }),
					Lifetime = NumberRange.new(0.4, 0.7),
				})
			)
			-- filings streaming in over the floor toward the line under it (a disc under its middle)
			local mid = s:Lerp(e, 0.5)
			local g, gn = FR.ground(mid, 8)
			floorFilings, floorDisc = MK.filings(g, gn, math.min(len * 0.5, 12), 3, budget.lod, 60)
			budget:take("emitters", #emitters + 1)
			endLight = if budget:take("lights", 1) > 0 then Common.light(endPart, el.Light, 10, 1) else nil
			Kit.starFlash(s, el.Core, 4, 2)
			Shock.spark(s, 1.4, 2, el.Primary)
			MK.grit(s, Kit.budget.count(12, budget.lod), (e - s).Unit, 24)
			Kit.floorLight(s, el.Light, 9, 1.2, 0.4, { budget = budget })
			if hit then
				Kit.starFlash(e + n * 0.5, el.Core, 3, 2, { pop = false })
			end
			Common.sound("BeamFire", s)
			Common.sound("ZapStrike", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local flick = 0.9 + math.random() * 0.2
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.8 * flick
				b.beam.Width1 = b.width * 1.1 * flick
			end
			if t >= nextArc then
				nextArc = t + 0.05
				for i, list in ipairs(arcs) do
					local c = (math.random() - 0.5) * 2.4 * (if i == 1 then 1 else -1)
					for _, b in ipairs(list) do
						b.CurveSize0 = c
						b.CurveSize1 = -c * (0.5 + math.random())
					end
				end
			end
			if floorDisc and floorDisc.Parent then
				local g = FR.ground(s:Lerp(e, 0.5), 8)
				floorDisc.CFrame = CFrame.new(g + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			local victim = hit and hit.Instance and hit.Instance:FindFirstAncestorOfClass("Model")
			nextHit -= dt
			if hit and nextHit <= 0 then
				nextHit = 0.08
				local em = emitters[#emitters]
				if em then
					em:Emit(Kit.budget.count(4, budget.lod))
				end
				MK.crackle(e, 0.8, el)
			end
			if victim and victim:FindFirstChildOfClass("Humanoid") then
				FR.overlay(victim, el.Primary)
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
			if floorFilings then
				floorFilings.Enabled = false
			end
			for _, b in ipairs(beams) do
				Kit.fade(b.beam, 0.15)
			end
			for _, list in ipairs(arcs) do
				Kit.fade(list, 0.1)
			end
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 2)
			Common.cleanup(endPart, 2)
			MK.grit(s, 8)
			-- (the field line comes from the server: line below)
		end,
	})
end

-- ===== the field line left on the floor (Forms/MagnetField.line, SpellStep "line") =====

function MagnetBeam.line(data)
	local el = Common.element(data.spell)
	local a: Vector3 = data.from
	local b: Vector3 = data.to
	local time: number = data.time or 2.2
	local reach: number = data.reach or 7
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = d.Magnitude
	if len < 1 then
		return
	end
	local dir = d.Unit
	local side = dir:Cross(Vector3.yAxis)
	local mid = (a + b) / 2 + Vector3.new(0, 0.15, 0)
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	local frame = CFrame.lookAt(mid, mid + dir)
	-- the seam: a thin soft field arc lying along the floor, fading at both ends
	local holder = Common.part({ Size = Vector3.new(0.2, 0.2, len), CFrame = frame, Transparency = 1 })
	Common.cleanup(holder, time + 1.5)
	local s0 = Instance.new("Attachment")
	s0.Position = Vector3.new(0, 0, len / 2)
	s0.Parent = holder
	local s1 = Instance.new("Attachment")
	s1.Position = Vector3.new(0, 0, -len / 2)
	s1.Parent = holder
	local seam = MK.fieldArc(s0, s1, el, { width = 0.07, halo = 5, alpha = 0.3, bend = 0, parent = holder })
	-- filings streaming in to it from both sides (thin emitting strips either side of the seam)
	local strips = {}
	for _, sgn in ipairs({ 1, -1 }) do
		local strip = Common.part({
			Size = Vector3.new(0.1, 0.1, len),
			CFrame = frame + side * sgn * reach * 0.85,
			Transparency = 1,
		})
		Common.cleanup(strip, time + 1.5)
		table.insert(
			strips,
			Common.emitter(strip, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 3.5 }, { 1, 2 } }),
				Color = Common.seq(MK.GRIT:Lerp(el.Secondary, 0.3), MK.IRON),
				LightEmission = 0.15,
				LightInfluence = 0.5,
				Size = Common.nseq({ { 0, 0.09 }, { 1, 0.05 } }),
				EmissionDirection = if sgn > 0 then Enum.NormalId.Left else Enum.NormalId.Right,
				SpreadAngle = Vector2.new(6, 0),
				Speed = NumberRange.new(reach * 1.1, reach * 1.4),
				Lifetime = NumberRange.new(0.55, 0.7),
				Rate = math.clamp(len * 3, 20, 80) * math.max(budget.lod, 0.3),
			})
		)
	end
	budget:take("emitters", 2)
	Kit.starFlash(mid + Vector3.new(0, 0.6, 0), el.Primary, 3, 2, { pop = false, streak = false })
	Common.sound("ZapCharge", mid)
	local nextC = 0
	Kit.every(function(_dt, t)
		if t > time or not holder.Parent then
			return false
		end
		if t >= nextC then
			nextC = t + 0.1
			local p = a:Lerp(b, math.random()) + Vector3.new(0, 0.15, 0)
			Shock.fork(
				p,
				p + dir * (1 + math.random() * 2) * (if math.random() < 0.5 then 1 else -1),
				0.06,
				MK.WHITE,
				0.1,
				0.06,
				true
			)
			if math.random() < 0.5 then
				local sgn = if math.random() < 0.5 then 1 else -1 -- a stone skidding in onto the seam
				local from = p + side * sgn * reach * (0.4 + math.random() * 0.5)
				Mesh.play("Rock" .. math.random(1, 4), {
					cf = CFrame.new(from) * Mesh.randomTurn(),
					scale = 0.08 + math.random() * 0.08,
					vel = (p - from) / 0.4,
					spin = MK.randomUnit() * 8,
					time = 0.4,
					hold = 0.75,
					color = MK.IRON,
					material = Enum.Material.Slate,
				})
			end
		end
		return true
	end)
	task.delay(time, function()
		for _, em in ipairs(strips) do
			em.Enabled = false
		end
		Kit.fade(seam, 0.3)
	end)
end

-- ===== a struck body =====

function MagnetBeam.hit(point: Vector3, el, data)
	MK.hit(point, el, data)
end

return MagnetBeam
