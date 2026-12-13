-- Plasma Beam look (Epic wave 1, Beam + Fire + Lightning: "straight beam held ~1.5 s, made of Plasma"; Burn, Shock).
-- Server: Forms/Beam.luau with option Chain (whoever the beam holds crackles: every Chain.Every s an arc of plasma
-- leaps off them to one body near them, Forms/Chain.luau; SpellStep step "jump"). Brief:
-- Docs/VfxReference/EPIC_WAVES_BRIEF.md. Plasma's palette and pieces (Fx/PlasmaKit.luau), its own shape: not a thrown
-- ball or lance but a held jet of white-hot plasma, amber fire roaring along it and arcs twisting round it.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaBeam": the right arm thrust out, palm forward, the left hand gripping the right wrist)
--            a plasma ball grows in the right palm (Plasma's charge), arcs snap to both hands, current crawls up the
--            arm, sparks are drawn in.
--   fire     frame one: a white star and an electric starburst at the palm, the full-length beam at once: a thin
--            white-hot core inside an amber rim and a wide soft amber halo (readable on the dark floor), two jagged
--            pale-yellow channels coiling round it (re-drawn every 2 frames), amber fire tongues streaming along it,
--            soot wisps. Where it lands: a molten splash: a flickering star, fire licking up, sparks, a glowing
--            scorch dragged over the ground; a held body flashes amber (once a second) with arcs crawling over it.
--   jump     (the new behaviour, every Chain.Every s) a forked arc of plasma leaps from the held body to the nearest
--            other body, which bursts into a lick of flame and sparks.
--   stop     the channels stutter twice and are gone, the fire dies off the beam, a puff of soot at the palm.
-- Built on BeamRig (Fx/Beam.luau Own). Interface: PlasmaBeam.charge (Charge.luau OWN), cast (Beam.luau Own), jump
-- (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local PK = require(script.Parent.PlasmaKit)

local PlasmaBeam = {}

local CHANNELS = 2
local SEGS = 12
local REDRAW = 0.035
local WHITE = Color3.new(1, 1, 1)

local function newChannel(color: Color3, width: number)
	local parts = table.create(SEGS)
	for i = 1, SEGS do
		parts[i] = Common.part({ Size = Vector3.new(width, width, 1), Color = color, Transparency = 1 })
	end
	return { parts = parts, width = width }
end

-- a jagged channel coiling round the line s -> e
local function layChannel(ch, s: Vector3, e: Vector3, amp: number, phase: number, alpha: number)
	local d = e - s
	local len = d.Magnitude
	if len < 0.5 then
		return
	end
	local fwd = d / len
	local side = fwd:Cross(Vector3.yAxis)
	if side.Magnitude < 1e-3 then
		side = fwd:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local up = side:Cross(fwd).Unit
	local prev = s
	for i = 1, SEGS do
		local k = i / SEGS
		local pt
		if i == SEGS then
			pt = e
		else
			local env = math.min(k * 4, 1) * math.min((1 - k) * 6, 1)
			local a = phase + k * 7
			local coil = (side * math.cos(a) + up * math.sin(a)) * amp * 0.7
			local jag = (side * (math.random() * 2 - 1) + up * (math.random() * 2 - 1)) * amp * 0.35
			pt = s + d * k + (coil + jag) * env
		end
		local seg = ch.parts[i]
		local sl = (pt - prev).Magnitude
		local w = ch.width * (0.75 + math.random() * 0.5)
		seg.Size = Vector3.new(w, w, sl + w * 0.6)
		seg.CFrame = CFrame.lookAt((prev + pt) / 2, pt)
		seg.Transparency = alpha + math.random() * 0.15
		prev = pt
	end
end

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

-- Charge.luau OWN: the plasma ball in the right palm, arcs snapping to both hands (the left grips the wrist)
function PlasmaBeam.charge(data, windUp: number)
	return PK.palmCharge(data, windUp, { r1 = 0.55, hands = { "RightHand", "LeftHand" }, arms = { "Right", "Left" } })
end

function PlasmaBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local channels = {}
	local beams = {}
	local startPart, endPart, endAtt, flowAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local redraw, phase = 0, 0
	local nextArm, nextSpark, nextBurn = 0, 0.05, 0
	local lastBurn: Vector3? = nil
	local budget

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			for i = 1, CHANNELS do
				table.insert(
					channels,
					newChannel(if i == 1 then el.Core else el.Secondary, if i == 1 then 0.12 else 0.1)
				)
			end
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(e) })
			local a0 = Instance.new("Attachment")
			a0.Parent = startPart
			local a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			-- the white-hot core, the amber rim, the wide soft halo
			for _, w in ipairs({
				{ 0.28, WHITE, 0, 1, nil },
				{ 0.85, el.Secondary, 0.45, 1, nil },
				{ 1.6, el.Primary, 0.6, 0.8, nil },
				{ 3.4, el.Primary, 0.84, 0.7, Common.Tex.Glow },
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
			-- amber fire tongues streaming along the beam from the palm
			flowAtt = Instance.new("Attachment")
			flowAtt.Parent = startPart
			table.insert(
				emitters,
				Common.emitter(
					flowAtt,
					FR.flame({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 70 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(3, 3),
						Speed = NumberRange.new(45, 60),
						Orientation = Enum.ParticleOrientation.VelocityParallel,
						Squash = Common.nseq({ { 0, 1.5 }, { 1, 2.5 } }),
						RotSpeed = NumberRange.new(0),
						Rotation = NumberRange.new(-5, 5),
						Size = Common.nseq({ { 0, 0.9 }, { 0.5, 1.3 }, { 1, 0.4 } }),
						Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.25, 0.4),
						LightEmission = 0.45,
					})
				)
			)
			if budget.lod > 0.3 then
				table.insert(
					emitters,
					Common.emitter(
						flowAtt,
						FR.smoke(el.Dark, {
							Rate = 14,
							EmissionDirection = Enum.NormalId.Front,
							SpreadAngle = Vector2.new(6, 6),
							Speed = NumberRange.new(20, 30),
							Drag = 2,
							Acceleration = Vector3.new(0, 4, 0),
							Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
							Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
							Lifetime = NumberRange.new(0.6, 0.9),
						})
					)
				)
			end
			endLight = if budget.lod > 0.3 then Common.light(endPart, el.Light, 10, 1.2) else nil
			-- the molten splash where it lands: a flickering star, fire licking up, sparks
			table.insert(
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.StarFlash4 or Common.Tex.Starburst,
					Rate = 26,
					Color = Common.seq(WHITE, el.Secondary),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 2.6 }, { 1, 1.2 } }),
					Rotation = NumberRange.new(-20, 20),
					Lifetime = NumberRange.new(0.04, 0.06),
				})
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FR.flame({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 30,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(50, 50),
						Speed = NumberRange.new(4, 9),
						Acceleration = Vector3.new(0, 8, 0),
						Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.3, 0.45),
						LightEmission = 0.45,
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FR.streaks(Common.seq(WHITE, el.Secondary, el.Primary), {
						Rate = 50,
						Speed = NumberRange.new(14, 30),
						SpreadAngle = Vector2.new(75, 75),
						EmissionDirection = Enum.NormalId.Front,
						Acceleration = Vector3.new(0, -45, 0),
						Drag = 3,
						Lifetime = NumberRange.new(0.2, 0.4),
					})
				)
			)
			budget:take("emitters", #emitters)
			Kit.starFlash(s, el.Core, 4.5, 3)
			Shock.spark(s, 1.6, 2, el.Secondary)
			Kit.floorLight(s, el.Light, 10, 1.5, 0.4, { budget = budget })
			task.delay(0.035, function()
				Kit.flipBurst(e + n * 0.5, "FireBurstHD", 3, {
					Color = ColorSequence.new(WHITE, Color3.fromRGB(255, 200, 150)),
					Size = Common.nseq({ { 0, 2.5 }, { 1, 4.5 } }),
					Speed = NumberRange.new(4, 10),
					Lifetime = NumberRange.new(0.3, 0.45),
					LightEmission = 0.5,
				}, { budget = budget })
			end)
			if hit then
				Kit.sparks(e, 18, { el = el, dir = n, spread = 70, speed = { 20, 45 }, gravity = 55, budget = budget })
			end
			Common.sound("ZapStrike", e)
			Common.sound("BeamFire", s)
			Common.sound("FlameCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			redraw -= dt
			phase += dt * 9
			if redraw <= 0 then
				redraw = REDRAW
				for i, ch in ipairs(channels) do
					layChannel(ch, s, e, if i == 1 then 0.45 else 0.85, phase + i * math.pi, if i == 1 then 0 else 0.1)
				end
			end
			local flick = 0.8 + math.random() * 0.4
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.7 * flick
				b.beam.Width1 = b.width * flick
			end
			if endLight then
				endLight.Brightness = (if hit then 1.3 else 0.6) * flick
			end
			nextArm -= dt
			if nextArm <= 0 then
				nextArm = 0.07
				Shock.armArc(data.caster, "Right")
			end
			nextSpark -= dt
			if nextSpark <= 0 then
				nextSpark = 0.1 + math.random() * 0.06
				Shock.spark(e + n * 0.3, 1.3 + math.random(), 2, el.Secondary)
			end
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary)
				if math.random() < 0.3 then
					local torso = Shock.torsoOf(victim)
					if torso then
						PK.crackle(torso.Position + PK.randomUnit() * 1.2, torso.Position + PK.randomUnit() * 1.5, el)
					end
				end
			elseif hit then -- a glowing scorch dragged over the ground
				nextBurn -= dt
				if nextBurn <= 0 and (not lastBurn or (e - lastBurn).Magnitude > 1.5) then
					nextBurn = 0.15
					lastBurn = e
					Shock.burn(e, n, 2.5 + math.random(), el, { cool = 0.7, life = 2.5 })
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
			task.spawn(function()
				for blink = 1, 3 do
					for _, ch in ipairs(channels) do
						for _, p in ipairs(ch.parts) do
							p.Transparency = if blink == 2 then 1 else 0.3 + blink * 0.2
						end
					end
					for _, b in ipairs(beams) do
						b.beam.Enabled = blink ~= 2
						b.beam.Width0 *= 0.6
						b.beam.Width1 *= 0.6
					end
					task.wait(0.04)
				end
				for _, ch in ipairs(channels) do
					for _, p in ipairs(ch.parts) do
						p:Destroy()
					end
				end
				for _, b in ipairs(beams) do
					b.beam:Destroy()
				end
			end)
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			Shock.spark(s, 1.2, 2, el.Secondary)
			local _, puff = Common.anchor(CFrame.new(s), 1.5)
			Common.burst(
				puff,
				3,
				FR.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
		end,
	})
end

-- SpellStep "jump" (Forms/Chain.luau via the Beam's Chain option): an arc of plasma leaps from the held body to
-- the next one
function PlasmaBeam.jump(data)
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local to: Vector3 = data.to
	if not from or not to then
		return
	end
	local fromTorso = data.fromBody and Shock.torsoOf(data.fromBody)
	local toTorso = data.victim and Shock.torsoOf(data.victim)
	local a = if fromTorso then fromTorso.Position else from
	local b = if toTorso then toTorso.Position else to
	Shock.channel(a, b, { width = 0.5, time = 0.22, every = 0.055, sheath = 1.4, rim = el.Secondary })
	Kit.starFlash(a, el.Secondary, 2.6, 2, { pop = false, streak = false })
	Shock.spark(b, 1.8, 2, el.Secondary)
	if data.outcome == "hit" then
		PK.body(data.victim, b, el)
	end
	Common.sound("ZapStrike", b)
end

-- BodyHit: the beam's own tick (the held body) and the jumps
function PlasmaBeam.hit(_point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary)
end

return PlasmaBeam
