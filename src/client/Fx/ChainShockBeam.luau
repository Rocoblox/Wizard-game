-- Chain Shock Beam look (Epic, Lightning + Water + Beam: "straight beam held ~1.5 s, made of Chain Shock"; Shock,
-- chains). Server: Forms/Beam.luau with option Chain (whoever the beam holds is a conductor: every Chain.Every s
-- lightning jumps from them to the bodies near them, Forms/Chain.luau; SpellStep fx "ChainShockBeam" step "jump").
-- Epic pilot brief (Docs/VfxReference/EPIC_PILOT_BRIEF.md). Chain Shock's palette and pieces (aqua current, pale
-- spray, white core, deep-water dark; ChainShock.link / ChainShock.body), but its own shape: Chain Shock is one
-- strike that hops; Chain Shock Beam is a held torrent of charged water with current running inside it.
--
-- In plain words, phase by phase:
--   charge   (pose "ChainShockBeam": the right arm thrust straight out, palm open, the left hand braced under the
--            right forearm) a ball of charged water on the palm (Chain Shock's charge): droplets drawn in and
--            orbiting, current crawling up the arm and snapping off the fingers.
--   fire     frame one: an aqua star and an electric starburst at the palm, the full-length beam at once. The beam
--            is a thin white-hot core inside an aqua rim and a wide soft aqua halo, with three jagged aqua channels
--            twisting round it (re-drawn every 2 frames) and water spray streaming along it and dripping off it.
--            Where it lands: a splash of water every few frames, a crackling star, sparks, a wet burn; a held body
--            flashes aqua (once a second) with current crawling over it.
--   chain    every Chain.Every s (server): from the held body a forked aqua channel jumps to the nearest bodies,
--            one after the other (ChainShock.link), each splashing water as it is struck (ChainShock.body), so you
--            see the current spread out of the beam's victim.
--   stop     the channels stutter twice and are gone, the last water falls, a puff of spray at the palm.
-- Built on BeamRig (Fx/Beam.luau Own). Interface: ChainShockBeam.charge (Charge.luau OWN), cast (Beam.luau Own),
-- jump (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local ChainShock = require(script.Parent.ChainShock)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local Water = require(script.Parent.Water)

local ChainShockBeam = {}

local CHANNELS = 3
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
			local a = phase + k * 6
			local swirl = (side * math.cos(a) + up * math.sin(a)) * amp * 0.6
			local jag = (side * (math.random() * 2 - 1) + up * (math.random() * 2 - 1)) * amp * 0.5
			pt = s + d * k + (swirl + jag) * env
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

-- Charge.luau OWN: Chain Shock's ball of charged water on the palm
function ChainShockBeam.charge(data, windUp: number)
	return ChainShock.charge(data, windUp)
end

function ChainShockBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local channels = {}
	local beams = {}
	local startPart, endPart, endAtt, sprayAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local redraw, phase = 0, 0
	local nextArm, nextSplash, nextSpark, nextBurn = 0, 0.1, 0.05, 0
	local lastBurn: Vector3? = nil
	local budget

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			for i = 1, CHANNELS do
				table.insert(
					channels,
					newChannel(if i == 1 then el.Core else el.Primary, if i == 1 then 0.12 else 0.09)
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
			-- the white-hot core, the aqua rim, the wide soft halo
			for _, w in ipairs({
				{ 0.2, WHITE, 0, 1, nil },
				{ 0.7, el.Primary, 0.55, 1, nil },
				{ 2.6, el.Secondary, 0.86, 0.7, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.8, w[1]
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			-- water spray streaming along the beam from the palm (a stretched emitter moved with it)
			sprayAtt = Instance.new("Attachment")
			sprayAtt.Parent = startPart
			table.insert(
				emitters,
				Common.emitter(sprayAtt, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.6,
					Rate = 60 * math.max(budget.lod, 0.4),
					Size = Common.nseq({ { 0, 0.18 }, { 1, 0.08 } }),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(6, 6),
					Speed = NumberRange.new(40, 60),
					Acceleration = Vector3.new(0, -30, 0),
					Lifetime = NumberRange.new(0.3, 0.5),
				})
			)
			endLight = if budget.lod > 0.3 then Common.light(endPart, el.Light, 9, 1) else nil
			table.insert(
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.StarFlash4 or Common.Tex.Starburst,
					Rate = 26,
					Color = Common.seq(WHITE, el.Primary),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 2.2 }, { 1, 1 } }),
					Rotation = NumberRange.new(-20, 20),
					Lifetime = NumberRange.new(0.04, 0.06),
				})
			)
			table.insert(
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.Square,
					Orientation = Enum.ParticleOrientation.VelocityParallel,
					Squash = Common.nseq({ { 0, 2.6 }, { 1, 2.2 } }),
					Rate = 50,
					Color = Common.seq(WHITE, el.Primary),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
					Speed = NumberRange.new(14, 28),
					SpreadAngle = Vector2.new(75, 75),
					EmissionDirection = Enum.NormalId.Front,
					Acceleration = Vector3.new(0, -45, 0),
					Drag = 3,
					Lifetime = NumberRange.new(0.2, 0.4),
				})
			)
			Kit.starFlash(s, el.Primary, 4.5, 3)
			Shock.spark(s, 1.6, 2, el.Primary)
			Kit.floorLight(s, el.Light, 10, 1.5, 0.4, { budget = budget })
			task.delay(0.035, function()
				Water.splash(e + n * 0.3, 3, el, { Size = Common.nseq({ { 0, 2.5 }, { 1, 4 } }) }, budget)
			end)
			if hit then
				Kit.sparks(e, 18, { el = el, dir = n, spread = 70, speed = { 20, 45 }, gravity = 55, budget = budget })
			end
			Common.sound("ZapStrike", e)
			Common.sound("BeamFire", s)
			Common.sound("SplashCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			redraw -= dt
			phase += dt * 8
			if redraw <= 0 then
				redraw = REDRAW
				for i, ch in ipairs(channels) do
					layChannel(
						ch,
						s,
						e,
						if i == 1 then 0.3 else 0.8 + (i - 2) * 0.3,
						phase + i * 2.1,
						if i == 1 then 0 else 0.12
					)
				end
			end
			local flick = 0.75 + math.random() * 0.5
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.8 * flick
				b.beam.Width1 = b.width * flick
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			nextArm -= dt
			if nextArm <= 0 then
				nextArm = 0.06
				Shock.armArc(data.caster, "Right")
			end
			nextSpark -= dt
			if nextSpark <= 0 then
				nextSpark = 0.1 + math.random() * 0.06
				Shock.spark(e + n * 0.3, 1.4 + math.random(), 2, el.Primary)
			end
			-- water splashing where it lands
			nextSplash -= dt
			if nextSplash <= 0 then
				nextSplash = 0.18
				Water.splash(e + n * 0.2, 1, el, { Size = Common.nseq({ { 0, 1.8 }, { 1, 3 } }) }, budget)
				Water.drops(e, 6, el, { Speed = NumberRange.new(6, 14) }, budget)
			end
			-- a held body flashes aqua (once a second: FR.overlay) with current over it
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary)
			elseif hit then
				nextBurn -= dt
				if nextBurn <= 0 and (not lastBurn or (e - lastBurn).Magnitude > 1.5) then
					nextBurn = 0.15
					lastBurn = e
					Shock.burn(e, n, 2.5 + math.random(), el, { cool = 0.6, life = 2.5 })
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
			Shock.spark(s, 1.2, 2, el.Primary)
			Water.drops(s, 8, el, { Speed = NumberRange.new(2, 6) })
		end,
	})
end

-- SpellStep "jump" (Forms/Chain.luau via the Beam's Chain option): one link from the held body to the next
function ChainShockBeam.jump(data)
	ChainShock.jump(data)
end

-- BodyHit: the beam's own tick is drawn by cast (the held body); this adds the struck-body splash for jumps
function ChainShockBeam.hit(_point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary)
end

return ChainShockBeam
