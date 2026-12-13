-- Lava Beam look (Epic wave 1, Earth + Fire + Beam: "straight beam held ~1.5 s, made of Lava"; Strong Burn).
-- Server: Forms/Beam.luau with option Molten (molten rock drips off the beam onto the ground under it: a strip of
-- lava that burns whoever stands in it, Forms/MoltenTrail.luau; SpellStep fx "LavaBeam" step "molten"). Lava's
-- palette and pieces (Fx/Lava.luau, Fx/LavaWall.luau, shared Fx/MoltenKit.luau), its own shape: Flame Beam is a jet
-- of fire; Lava Beam is a pouring, sagging stream of molten rock under a skin of dark crust flakes, raining drops.
--
-- In plain words, phase by phase:
--   charge   (pose "LavaBeam": both hands brought together at the chest, palms forward, the body leaning back)
--            magma gathers between the palms into a glob that swells and bubbles, drops falling off it, heat smoke;
--            a red floor light grows.
--   fire     frame one: a hard star at the hands and the full-length stream at once. The stream is a white-hot thin
--            core inside a molten orange rim and a wide soft red halo, sagging a little like poured liquid and
--            rippling; dark crust flakes and bright drops race along it; drops rain off its whole length to the
--            floor and smoke rises off it. Where it lands: lava splashes every few frames with fire and sparks, a
--            magma scar on the ground; a held body flashes molten orange (once a second).
--   molten   (the server's Molten) under the stream, the dripping lava spreads into a strip on the ground from in
--            front of the caster to where the stream ends, crusting over, bubbling and smoking for Molten.Time s,
--            then cooling to black.
--   stop     the stream thins and breaks into falling drops, a last splash at the hands.
--
-- Built on BeamRig (Fx/Beam.luau Own). Interface: LavaBeam.charge (Charge.luau OWN), cast (Beam.luau Own), molten
-- (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Kit = require(script.Parent.Kit)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MoltenKit)

local LavaBeam = {}

local WHITE = Color3.new(1, 1, 1)

-- an attachment frame at p whose X axis points along `axis` (a Beam bends toward its attachments' X axes)
local function axisFrame(p: Vector3, axis: Vector3, along: Vector3): CFrame
	local y = along - axis * along:Dot(axis)
	if y.Magnitude < 1e-3 then
		y = if math.abs(axis.X) < 0.9 then Vector3.xAxis else Vector3.zAxis
		y = y - axis * y:Dot(axis)
	end
	return CFrame.fromMatrix(p, axis, y.Unit)
end

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

-- ===== charge: magma gathers between the palms =====

function LavaBeam.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local core = MK.glob(p0, 0.12, el, MK.RED_HOT)
	local att = Instance.new("Attachment")
	att.Parent = core
	local drips = Common.emitter(att, MK.drops(el, { Rate = 10 * lod }))
	local smoke = Common.emitter(
		att,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	local light = Kit.floorLight(p0, el.Light, 10, 1.6, 0.35, { grow = windUp })
	Kit.starFlash(p0, el.Secondary, 1.5, 2, { pop = false, streak = false })
	Common.sound("BeamCharge", core)
	Common.sound("FlameCast", core)
	local nextBubble = 0.08
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = 0.12 + 0.45 * e
		local p = Common.castPoint(char, data.spell)
		if p then
			MK.placeGlob(core, CFrame.new(p) * CFrame.Angles(t * 2, t * 3, 0), r * (1 + math.sin(t * 25) * 0.06))
			if t >= nextBubble then
				nextBubble = t + 0.1 + math.random() * 0.06
				MK.bubble(p + MK.randomUnit() * r, 0.3 + e * 0.3, el, lod)
			end
		end
		drips.Rate = (8 + 24 * e) * lod
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		smoke.Enabled = false
		local p = core.Position
		MK.dropGlob(core)
		if cancelled then
			Kit.popLight(light, true)
			Common.burst(att, 10, MK.drops(el, { Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) }))
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== the stream =====

function LavaBeam.cast(data)
	local el = Common.element(data.spell)
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, endAtt, flow, endLight, a0, a1
	local emitters: { ParticleEmitter } = {}
	local nextSplash, nextScar = 0.12, 0
	local lastScar: Vector3? = nil
	local budget

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(e) })
			a0 = Instance.new("Attachment")
			a0.Parent = startPart
			a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			-- the white-hot core, the molten rim, a dark crust skin just outside it, the wide soft red halo
			for _, w in ipairs({
				{ 0.35, WHITE, 0, 1, nil },
				{ 1.1, el.Secondary, 0.2, 1, nil },
				{ 1.6, el.Dark, 0.55, 0, nil },
				{ 3.6, el.Primary, 0.8, 0.8, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 16
				b.Width0, b.Width1 = w[1] * 0.75, w[1]
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				b.ZOffset = if w[2] == el.Dark then -0.1 else 0
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			-- crust flakes and bright drops racing along the stream from the hands
			local along = Instance.new("Attachment")
			along.Parent = startPart
			table.insert(
				emitters,
				Common.emitter(
					along,
					MK.drops(el, {
						Rate = 70 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(5, 5),
						Speed = NumberRange.new(45, 60),
						Acceleration = Vector3.new(0, -20, 0),
						Lifetime = NumberRange.new(0.3, 0.5),
					})
				)
			)
			table.insert(
				emitters,
				Common.emitter(along, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(el.Dark),
					LightEmission = 0,
					Rate = 30 * math.max(budget.lod, 0.4),
					Size = Common.nseq({ { 0, 0.4 }, { 1, 0.25 } }),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(6, 6),
					Speed = NumberRange.new(40, 55),
					Acceleration = Vector3.new(0, -15, 0),
					Lifetime = NumberRange.new(0.3, 0.5),
				})
			)
			-- drops raining off the whole length and smoke rising off it (a box stretched along the stream)
			flow = Common.part({ Size = Vector3.new(0.8, 0.8, 1), Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			table.insert(
				emitters,
				Common.emitter(
					flow,
					MK.drops(el, {
						Shape = Enum.ParticleEmitterShape.Box,
						Rate = 50 * math.max(budget.lod, 0.4),
						Speed = NumberRange.new(0, 1),
						Size = Common.nseq({ { 0, 0.35 }, { 1, 0.16 } }),
						Acceleration = Vector3.new(0, -60, 0),
						Lifetime = NumberRange.new(0.5, 0.8),
					})
				)
			)
			if budget.lod > 0.3 then
				table.insert(
					emitters,
					Common.emitter(
						flow,
						FR.smoke(el.Dark, {
							Shape = Enum.ParticleEmitterShape.Box,
							Rate = 14,
							EmissionDirection = Enum.NormalId.Top,
							Speed = NumberRange.new(2, 4),
							Acceleration = Vector3.new(0, 3, 0),
							Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
							Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
							Lifetime = NumberRange.new(0.6, 0.9),
						})
					)
				)
			end
			-- fire roaring where it lands
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FR.flame({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 30,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(50, 50),
						Speed = NumberRange.new(3, 6),
						Acceleration = Vector3.new(0, 5, 0),
						Size = Common.nseq({ { 0, 1.5 }, { 0.5, 2.2 }, { 1, 0.4 } }),
						Lifetime = NumberRange.new(0.25, 0.4),
						LightEmission = 0.45,
					})
				)
			)
			endLight = if budget.lod > 0.3 then Common.light(endPart, el.Light, 10, 1.2) else nil
			Kit.starFlash(s, el.Secondary, 4.5, 3)
			Kit.floorLight(s, el.Light, 10, 1.5, 0.4, { budget = budget })
			task.delay(0.035, function()
				MK.splash(e, n, 0.8, el, budget)
			end)
			if hit then
				Kit.sparks(e, 16, { el = el, dir = n, spread = 70, speed = { 20, 40 }, gravity = 60, budget = budget })
			end
			Common.sound("BeamFire", s)
			Common.sound("FlameCast", s)
			Common.sound("SplashCast", e)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local len = (e - s).Magnitude
			flow.Size = Vector3.new(0.8, 0.8, math.max(len - 1, 0.5))
			flow.CFrame = CFrame.lookAt(s:Lerp(e, 0.5), e)
			-- it sags a little like poured liquid and ripples along its length
			-- (the start bends toward "down", the end comes in from "up": a gentle sag in the middle)
			local sag = math.min(len * 0.04, 1.8)
			local ripple = math.sin(t * 14) * 0.15
			local fwd = if len > 0.1 then (e - s) / len else Vector3.zAxis
			a0.WorldCFrame = axisFrame(s, -Vector3.yAxis, fwd)
			a1.WorldCFrame = axisFrame(e, Vector3.yAxis, fwd)
			for i, b in ipairs(beams) do
				local wob = 0.9 + 0.15 * math.sin(t * 11 + i)
				b.beam.Width0 = b.width * 0.75 * wob
				b.beam.Width1 = b.width * wob
				b.beam.CurveSize0 = sag + ripple
				b.beam.CurveSize1 = sag - ripple
			end
			if endLight then
				endLight.Brightness = 1.1 + math.sin(t * 17) * 0.2
			end
			-- lava splashing where it lands
			nextSplash -= dt
			if nextSplash <= 0 then
				nextSplash = 0.2
				local _, a = Common.anchor(CFrame.lookAt(e + n * 0.3, e + n * 2), 1.2)
				Common.burst(
					a,
					Kit.budget.count(8, budget.lod),
					MK.drops(el, {
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(60, 60),
						Speed = NumberRange.new(10, 20),
					})
				)
				Kit.starFlash(e + n * 0.3, el.Secondary, 2 + math.random(), 2, { pop = false, streak = false })
			end
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary, 0.45)
			elseif hit then
				nextScar -= dt
				if nextScar <= 0 and (not lastScar or (e - lastScar).Magnitude > 2) then
					nextScar = 0.2
					lastScar = e
					Kit.groundMark("magma", e + n, n, 3, { el = el, budget = budget, coolTime = 2 })
				end
			end
			if t < 0.05 then
				Common.shake(0.2, 0.12, s, 30)
			end
		end,
		stop = function(s, e, _n, fired)
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			-- the stream thins and breaks into falling drops
			local list = {}
			for _, b in ipairs(beams) do
				table.insert(list, b.beam)
			end
			Kit.fade(list, 0.2)
			if budget then
				local len = (e - s).Magnitude
				local mid = Common.part({
					Size = Vector3.new(0.6, 0.6, math.max(len, 1)),
					Transparency = 1,
					CFrame = CFrame.lookAt(s:Lerp(e, 0.5), e),
				})
				Common.cleanup(mid, 1.2)
				Common.burst(
					mid,
					Kit.budget.count(math.floor(len * 0.8), budget.lod),
					MK.drops(el, {
						Shape = Enum.ParticleEmitterShape.Box,
						Speed = NumberRange.new(0, 2),
						Acceleration = Vector3.new(0, -60, 0),
						Lifetime = NumberRange.new(0.5, 0.8),
					})
				)
			end
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 1.5)
			Common.cleanup(endPart, 1.5)
			if flow then
				Common.cleanup(flow, 1.2)
			end
			Kit.starFlash(s, el.Secondary, 2, 2, { pop = false, streak = false })
		end,
	})
end

-- ===== SpellStep "molten": the strip of lava the drips leave on the ground (server Forms/MoltenTrail.lay) =====

function LavaBeam.molten(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local budget = Kit.budget.new(a:Lerp(b, 0.5), Kit.isMine(data.caster))
	MK.strip(a, b, data.width or 3.5, data.time or 3, data.grow or 0.6, el, budget)
end

-- ===== a struck body: the stream's own hold is drawn by cast; this is the tick's splash =====

function LavaBeam.hit(point: Vector3, el, data)
	MK.hit(point, el, data, 0.8)
end

return LavaBeam
