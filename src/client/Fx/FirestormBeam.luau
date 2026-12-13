-- Firestorm Beam look (Epic wave 1, Fire + Wind + Beam = a Beam made of Firestorm, Wizard Combo Spells §6; Knockback +
-- Burn). Server: Forms/Beam.luau with option Chain (whoever the beam holds: the fire wind spills off them and leaps on
-- to the nearest bodies, Forms/Chain.luau; SpellStep fx "FirestormBeam" step "jump"). Colours: Config
-- Elements.Firestorm; shared family pieces in Fx/FirestormKit.luau. Reads as Firestorm (twisting fire, grey ash,
-- wind that pushes) but is its own spell (W-038): a roaring jet of fire wind corkscrewing out of the palm.
--
-- In plain words, phase by phase:
--   charge   (pose "FirestormBeam": the right palm drawn back by the shoulder, the left hand braced forward) a small
--            fire whirl spins up on the right palm, ash and embers drawn in, a warm floor light growing.
--   fire     frame one: an orange star and a cone of flame at the palm, the full-length beam at once. The beam is a
--            thin white-hot core in an orange rim and a wide soft glow, wrapped in thin see-through ribbons of flame that
--            corkscrew down it (Trails on a helix, no coil mesh); flame and ash stream down it. Where
--            it lands: flame bursting and rolling off the surface, ash blown outward, sparks, a scorch; a held body
--            flashes deep orange (once a second).
--   spill    every Chain.Every s (server): fire wind leaps off the held body in an arc of flame to the nearest
--            bodies, one after another, each struck in a puff of flame and blown outward.
--   stop     the ribbons burn out, the last flames gust off the palm.
-- Built on BeamRig (Fx/Beam.luau Own). Interface: charge (Charge.luau OWN), cast (Beam.luau Own), jump (SpellStep),
-- hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FirestormKit)

local FirestormBeam = {}

local WHITE = Color3.new(1, 1, 1)

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

function FirestormBeam.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, { size = 1.2 })
end

function FirestormBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local coils = {}
	local startPart, endPart, endAtt, endLight, streamAtt
	local emitters: { ParticleEmitter } = {}
	local roll = 0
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
			-- the white-hot core, the orange rim, the wide soft glow (visible on the dark floor)
			for _, w in ipairs({
				{ 0.22, WHITE, 0, 1, nil },
				{ 0.8, el.Primary, 0.45, 1, nil },
				{ 3, el.Light, 0.85, 0.7, Common.Tex.Glow },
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
			-- thin see-through ribbons of flame corkscrewing down it (Trails riding a helix from the palm out; no
			-- coil meshes: counter-turning coils read as a wire lattice, review 2026-12-10)
			for i = 1, if budget.lod >= 0.5 then 2 else 1 do
				local r0 = Instance.new("Attachment")
				r0.Parent = startPart
				local r1 = Instance.new("Attachment")
				r1.Parent = startPart
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = r0, r1
				tr.Lifetime = 0.14
				tr.MinLength = 0.05
				tr.FaceCamera = false
				tr.LightEmission = 1
				tr.Texture = Common.Tex.Swoosh
				tr.TextureMode = Enum.TextureMode.Stretch
				tr.Color = Common.seq(el.Secondary, el.Primary)
				tr.Transparency = Common.nseq({ { 0, 1 }, { 0.1, 0.5 }, { 0.6, 0.7 }, { 1, 1 } })
				tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.4 } })
				tr.Parent = startPart
				table.insert(coils, { a0 = r0, a1 = r1, trail = tr, phase = (i - 1) / 2, last = 2 })
			end
			-- flame and ash streaming down the beam from the palm
			streamAtt = Instance.new("Attachment")
			streamAtt.Parent = startPart
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					FR.flame({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 50 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(5, 5),
						Speed = NumberRange.new(45, 60),
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 0.2 }, { 0.7, 0.4 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.25, 0.4),
						LightEmission = 0.45,
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					streamAtt,
					FK.ash({
						Rate = 18 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(8, 8),
						Speed = NumberRange.new(35, 50),
						Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
						Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.35, 0.5),
						RotSpeed = NumberRange.new(-200, 200),
					})
				)
			)
			-- where it lands: flame rolling off the surface, ash blown outward
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FR.burst({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 16,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(70, 70),
						Speed = NumberRange.new(6, 12),
						Acceleration = Vector3.new(0, 8, 0),
						Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
						Lifetime = NumberRange.new(0.3, 0.45),
						LightEmission = 0.5,
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FK.ash({
						Rate = 10 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(80, 80),
						Speed = NumberRange.new(8, 14),
						Drag = 2,
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
						Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.5, 0.8),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = Common.nseq({ { 0, 2.6 }, { 1, 2.2 } }),
					Rate = 40,
					Color = Common.seq(el.Core, el.Primary),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
					Speed = NumberRange.new(14, 30),
					SpreadAngle = Vector2.new(75, 75),
					EmissionDirection = Enum.NormalId.Front,
					Acceleration = Vector3.new(0, -30, 0),
					Drag = 3,
					Lifetime = NumberRange.new(0.2, 0.4),
				})
			)
			budget:take("emitters", 5)
			endLight = if budget.lod > 0.3 then Common.light(endPart, el.Light, 10, 1.2) else nil
			Kit.starFlash(s, el.Primary, 5, 2, { core = el.Core })
			local _, mz = Common.anchor(CFrame.lookAt(s, e), 1.2)
			Kit.flipBurst(mz, "FireBurstHD", 4, {
				Color = Common.seq(el.Secondary, el.Primary),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(12, 20),
				Drag = 6,
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
				Lifetime = NumberRange.new(0.25, 0.35),
			}, { budget = budget })
			Kit.floorLight(s, el.Light, 10, 1.5, 0.4, { budget = budget })
			if hit then
				Kit.sparks(e, 18, { el = el, dir = n, spread = 70, speed = { 20, 45 }, gravity = 40, budget = budget })
			end
			Common.sound("BeamFire", s)
			Common.sound("FlameCast", s)
			Common.sound("GustCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			roll += dt
			local len = (e - s).Magnitude
			local flick = 0.85 + math.random() * 0.3
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.7 * flick
				b.beam.Width1 = b.width * flick
			end
			-- the ribbons: racing down the beam on a helix, a little wider toward the far end (the wind spreads)
			local grow = math.min(t / 0.08, 1)
			for _, c in ipairs(coils) do
				local k = (t * 2.2 + c.phase) % 1
				local d = k * math.max(len - 0.5, 0.5)
				local r = (0.45 + 0.35 * k) * (0.6 + 0.4 * grow)
				local a = d * 0.55 + roll * 9 + c.phase * math.pi * 2
				local dir = Vector3.new(math.cos(a), math.sin(a), 0)
				c.a0.Position = dir * r + Vector3.new(0, 0, -d)
				c.a1.Position = dir * (r + 0.35) + Vector3.new(0, 0, -d)
				if k < c.last then -- back at the palm: a new ribbon (no streak back up the beam)
					c.trail:Clear()
				end
				c.last = k
			end
			local spread = if len > 1 then math.clamp(len / 55, 0.1, 1) else 0.1
			if streamAtt then
				for i = 1, 2 do
					local em = emitters[i]
					if em then
						em.Lifetime = NumberRange.new(spread * 0.75, spread * 0.9)
					end
				end
			end
			if endLight then
				endLight.Brightness = (if hit then 1.3 else 0.6) * flick
			end
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary)
			end
			-- flame bursting where it lands, a scorch on the ground
			nextSplash -= dt
			if nextSplash <= 0 then
				nextSplash = 0.16
				Kit.flipBurst(e + n * 0.4, "FireBurstHD", 1, {
					Color = Common.seq(el.Secondary, el.Primary),
					Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
					Speed = NumberRange.new(4, 8),
					Acceleration = Vector3.new(0, 8, 0),
					Lifetime = NumberRange.new(0.3, 0.4),
				}, { budget = budget })
			end
			if hit and not victim then
				nextBurn -= dt
				if nextBurn <= 0 and (not lastBurn or (e - lastBurn).Magnitude > 1.5) then
					nextBurn = 0.15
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
			for _, c in ipairs(coils) do
				c.trail.Enabled = false -- the ribbons burn out where they are
			end
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			local _, att = Common.anchor(CFrame.new(s), 1.5)
			Common.burst(att, 3, FK.ash({ Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(0.4, 0.7) }))
		end,
	})
end

-- SpellStep "jump" (Forms/Chain.luau via the Beam's Chain option): an arc of fire wind leaping off one body on to
-- the next, which is struck in a puff of flame and blown outward
function FirestormBeam.jump(data)
	local el = Common.element(data.spell)
	local from: Vector3, to: Vector3 = data.from, data.to
	if not from or not to then
		return
	end
	local budget = Kit.budget.new(to, Kit.isMine(data.caster, data.victim))
	local d = to - from
	local mid = from:Lerp(to, 0.5) + Vector3.new(0, math.min(d.Magnitude * 0.25, 4), 0)
	local jobs = {}
	local steps = 9
	for i = 1, steps do
		local k = i / steps
		local p = from:Lerp(mid, k):Lerp(mid:Lerp(to, k), k) -- a soft arc
		jobs[i] = { at = p, n = 1 }
	end
	Kit.emitMany(
		FR.burst({
			Color = Common.seq(el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 2.6 } }),
			Speed = NumberRange.new(1, 3),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			LightEmission = 0.5,
		}),
		jobs,
		{ lanes = 2, budget = budget }
	)
	-- a crescent of fire wind sweeping on to the victim
	local dir = if d.Magnitude > 0.1 then d.Unit else Vector3.zAxis
	Kit.slash(CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, 0, math.rad(90)), {
		el = el,
		size = math.clamp(d.Magnitude * 0.7, 4, 9),
		time = 0.2,
		sweep = 1.3,
	})
	Kit.starFlash(to, el.Primary, 3, 2, { pop = false })
	Common.sound("GustCast", to)
end

-- BodyHit: the beam's held body (every tick: drawn at most twice a second) and the bodies the fire wind leaps to
local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function FirestormBeam.hit(point: Vector3, el, data)
	local victim = data and data.victim
	if victim then
		local now = os.clock()
		if now - (lastHit[victim] or -10) < 0.45 then
			return
		end
		lastHit[victim] = now
	end
	FK.hit(point, el, data, 0.8)
end

return FirestormBeam
