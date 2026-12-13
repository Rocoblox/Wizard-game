-- Lightning Beam look (Lightning + Beam, Source "RightHand", pose "LightningBeam": the arm locked straight out, the
-- free hand clamped on the wrist). Phase C pass (2026-12-10) to the reel bar: a torrent of raw lightning out of the
-- open palm, white-hot cores, blue-white current, gold where it bites, dark smoke next to it, small lights.
--
--   charge   current gathers in the palm (Shock.palm, via Charge.luau OWN): white-hot point, blue-white halo,
--            sparks sucked in, arcs crawling up the arm and snapping off the fingers, a gold glint.
--   fire     frame one: a 3-frame gold star and a 3D starburst at the palm, the full-length beam at once, the
--            electric splash where it lands. Several jagged channels pour out of the palm and twist round each
--            other to the target, re-drawn every 2 frames so it never holds still, round a thin white-hot core in a
--            blue-white glow. Arcs crawl up the caster's arm, side branches lick out, and now and then one strikes
--            the ground below (a forked tendril, a 2-frame star, a burn). Where it hits: a flickering star, a
--            starburst every few frames, gold sparks spraying, dark smoke rising, Lichtenberg burns that glow and
--            cool to dark as it sweeps; a body in the beam flashes storm-yellow. One small flickering light.
--   stop     the channels stutter twice and are gone, a last starburst and a dark puff at the palm.
-- Built on BeamRig (Fx/Beam.luau Own).

local Common = require(script.Parent.Common)
local ElementFx = require(script.Parent.ElementFx)
local Mesh = require(script.Parent.Mesh)
local BeamRig = require(script.Parent.BeamRig)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)

local LightningBeam = {}

local flip = ElementFx.flip
local CHANNELS = 4 -- jagged channels twisting round each other
local SEGS = 12 -- corners per channel
local REDRAW = 0.035 -- seconds between re-drawing the channels (about every 2 frames)
local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC

-- One jagged channel: SEGS thin neon parts kept and moved (cheaper than making new ones each frame).
local function newChannel(color: Color3, width: number)
	local parts = table.create(SEGS)
	for i = 1, SEGS do
		parts[i] = Common.part({ Size = Vector3.new(width, width, 1), Color = color, Transparency = 1 })
	end
	return { parts = parts, width = width }
end

-- Lay a channel from s to e: corners pushed off the line by `amp` (0 at the ends), twisted round it by `phase`.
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
			local swirl = (side * math.cos(a) + up * math.sin(a)) * amp * 0.55
			local jag = (side * (math.random() * 2 - 1) + up * (math.random() * 2 - 1)) * amp * 0.6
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

local function hideChannel(ch)
	for _, p in ipairs(ch.parts) do
		p.Transparency = 1
	end
end

-- A branch striking the ground below the beam: a forked bolt, flash, sparks, a small scorch.
local function groundStrike(from: Vector3, el)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder }
	local out = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 6
	local hit = workspace:Raycast(from, Vector3.new(0, -12, 0) + out, params)
	if not hit then
		return
	end
	local p, n = hit.Position, hit.Normal
	local len = (p - from).Magnitude
	if len < 1 then
		return
	end
	local mid = (from + p) / 2
	local strike = Mesh.play("ArcTendril", {
		cf = CFrame.lookAt(mid, p) * CFrame.Angles(math.pi / 2, 0, math.random() * math.pi * 2),
		scale = Vector3.new(1.1, len / 4.26, 1.1),
		time = 0.09,
		color = el.Core,
		alpha = { 0, 0.4 },
		hold = 0.6,
		cut = true,
	})
	if not strike then
		Common.arc(from, p, el.Core, 0.08, 0.08, len * 0.2, 5)
	end
	Common.arc(from, p, el.Secondary, 0.04, 0.06, len * 0.25, 4)
	Kit.starFlash(p + n * 0.3, ARC, 2, 2, { pop = false, streak = false })
	Kit.sparks(p, 8, { el = el, dir = n, spread = 70, speed = { 10, 22 }, gravity = 40, life = { 0.15, 0.35 } })
	Shock.burn(p, n, 2 + math.random(), el, { cool = 0.5, life = 2.5 })
end

-- Charge.luau OWN: the palm charge (BeamRig's own charge step draws nothing now)
function LightningBeam.charge(data, windUp: number)
	return Shock.palm(data.caster, data.spell, windUp, { scale = 1.2 })
end

-- the body (if any) that owns a part
local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

function LightningBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("ZapCharge", root)
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local nextArm, nextSpark, nextOverlay = 0, 0.1, 0
	local lastVictim: Model? = nil

	-- built when it fires
	local channels = {}
	local core
	local startPart, endPart, endAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local redraw = 0
	local phase = 0
	local nextBranch = 0.1
	local nextStrike = 0.25
	local nextScorch = 0
	local lastScorch: Vector3? = nil

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			local budget = Kit.budget.new(e, mine)
			for i = 1, CHANNELS do
				local c = if i == 1 then el.Core else el.Secondary:Lerp(el.Primary, (i - 2) / 2)
				table.insert(channels, newChannel(c, if i == 1 then 0.16 else 0.1))
			end
			-- the steady white-hot core and the pale glow round it (Beams face the camera)
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(s) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(e) })
			local a0 = Instance.new("Attachment")
			a0.Parent = startPart
			local a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			core = {}
			for _, w in ipairs({
				-- (thin: wide untextured Beams read as a flat glowing box; the jagged channels carry the look)
				{ 0.22, WHITE, 0, 1 },
				{ 0.75, ARC, 0.72, 0.9 },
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
				b.Parent = startPart
				table.insert(core, { beam = b, width = w[1] })
			end
			-- one small light where it bites (three lights washed bodies yellow-white before)
			endLight = if budget.lod > 0.3 then Common.light(endPart, el.Light, 9, 1) else nil
			-- the discharge where it hits: crackling star, spitting sparks, smoke rising off the burn
			table.insert(
				emitters,
				Common.emitter(endAtt, {
					Texture = Common.Tex.StarFlash4 or Common.Tex.Starburst,
					Rate = 30,
					Color = Common.seq(WHITE, ARC),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 2.4 }, { 1, 1 } }),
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
					Rate = 70,
					Color = Common.seq(WHITE, el.Primary),
					LightEmission = 1,
					Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
					Speed = NumberRange.new(14, 30),
					SpreadAngle = Vector2.new(75, 75),
					EmissionDirection = Enum.NormalId.Front,
					Acceleration = Vector3.new(0, -45, 0),
					Drag = 3,
					Lifetime = NumberRange.new(0.2, 0.45),
				})
			)
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					flip(Common.Tex.SmokeSim, {
						Color = Common.seq(Color3.fromRGB(70, 68, 74), el.Dark),
						LightEmission = 0,
						LightInfluence = 0.6,
						Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
						Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
						Rate = 9,
						Speed = NumberRange.new(1, 3),
						Acceleration = Vector3.new(0, 5, 0),
						Lifetime = NumberRange.new(0.8, 1.2),
					})
				)
			)
			-- frame one: a gold star and a starburst at the palm, the splash where it lands
			Kit.starFlash(s, el.Primary, 5, 3)
			Shock.spark(s, 1.8, 2)
			Kit.starFlash(e - (e - s).Unit * 0.5, el.Primary, 4, 2, { pop = false })
			task.delay(0.035, function()
				Shock.splash(e + n * 0.3, 4, budget)
			end)
			if hit then
				Kit.sparks(e, 24, { el = el, dir = n, spread = 70, speed = { 25, 55 }, gravity = 55, budget = budget })
			end
			Common.sound("ZapStrike", e)
			Common.sound("BeamFire", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local len = (e - s).Magnitude
			-- the channels: re-drawn every couple of frames, twisting round the core
			redraw -= dt
			phase += dt * 9
			if redraw <= 0 then
				redraw = REDRAW
				for i, ch in ipairs(channels) do
					local amp = if i == 1 then 0.35 else 0.9 + (i - 2) * 0.35
					layChannel(ch, s, e, amp, phase + i * 1.7, if i == 1 then 0 else 0.15)
				end
			end
			-- the core breathes and stutters
			local flick = 0.7 + math.random() * 0.6
			for _, c in ipairs(core) do
				c.beam.Width0 = c.width * flick
				c.beam.Width1 = c.width * flick * 1.1
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			-- current crawling up the casting arm, a starburst at the bite every few frames
			nextArm -= dt
			if nextArm <= 0 then
				nextArm = 0.05
				Shock.armArc(data.caster, "Right")
			end
			nextSpark -= dt
			if nextSpark <= 0 then
				nextSpark = 0.09 + math.random() * 0.06
				Shock.spark(e + n * 0.3, 1.6 + math.random(), 2)
			end
			-- a body in the beam flashes storm-yellow (kept on while it stays in it)
			local victim = hit and bodyOf(hit.Instance)
			nextOverlay -= dt
			if victim and (victim ~= lastVictim or nextOverlay <= 0) then
				nextOverlay = 0.3
				Kit.hitOverlay(victim, el.Primary, 0.35)
			end
			lastVictim = victim
			-- side branches licking out of the beam
			nextBranch -= dt
			if nextBranch <= 0 then
				nextBranch = 0.04 + math.random() * 0.04
				local at = s:Lerp(e, 0.1 + math.random() * 0.85)
				local out = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
				local tip = at + out * (1.5 + math.random() * 2.5)
				Common.arc(at, tip, ARC, 0.06, 0.07, nil, 4)
				if math.random() < 0.5 then
					Common.arc(
						at:Lerp(tip, 0.5),
						tip + out * 0.8 + Vector3.new(0, -1, 0),
						el.Primary,
						0.04,
						0.06,
						nil,
						3
					)
				end
			end
			-- now and then a branch strikes the ground under the beam
			nextStrike -= dt
			if nextStrike <= 0 and len > 6 then
				nextStrike = 0.18 + math.random() * 0.2
				groundStrike(s:Lerp(e, 0.2 + math.random() * 0.7), el)
			end
			-- scorch where it hits the ground, arcs spitting off the surface
			if hit then
				nextScorch -= dt
				if nextScorch <= 0 then
					nextScorch = 0.12
					for _ = 1, 2 do
						local out = (
							n + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.6
						).Unit
						Shock.fork(e, e + out * (1.5 + math.random() * 2), 0.14, WHITE, 0.05, 0.07)
					end
					if not lastScorch or (e - lastScorch).Magnitude > 1.5 then
						lastScorch = e
						if not bodyOf(hit.Instance) then
							Shock.burn(e, n, 3 + math.random(), el, { cool = 0.7, life = 3 })
						end
					end
				end
			end
			if t < 0.05 then
				Common.shake(0.25, 0.1, s, 30)
			end
		end,
		stop = function(s, _e, _n, fired)
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			-- a last stutter: the channels blink twice and are gone
			task.spawn(function()
				for blink = 1, 3 do
					for _, ch in ipairs(channels) do
						if blink == 2 then
							hideChannel(ch)
						else
							for _, p in ipairs(ch.parts) do
								p.Transparency = 0.3 + blink * 0.2
							end
						end
					end
					for _, c in ipairs(core) do
						c.beam.Enabled = blink ~= 2
						c.beam.Width0 *= 0.6
						c.beam.Width1 *= 0.6
					end
					task.wait(0.04)
				end
				for _, ch in ipairs(channels) do
					for _, p in ipairs(ch.parts) do
						p:Destroy()
					end
				end
				for _, c in ipairs(core) do
					c.beam:Destroy()
				end
			end)
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			-- a last starburst and a dark puff at the palm as the current lets go
			Shock.spark(s, 1.4, 2)
			Kit.flipBurst(s, "SmokeRoll", 3, {
				Color = ColorSequence.new(el.Dark),
				LightEmission = 0,
				LightInfluence = 0.5,
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 3, 0),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		end,
	})
	local _, spell = Common.element(data.spell)
	if root then
		Common.shake(0.12, spell.WindUp + spell.BeamTime, root.Position, 25)
	end
end

return LightningBeam
