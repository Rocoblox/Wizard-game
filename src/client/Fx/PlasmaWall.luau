-- Plasma Wall look (Epic wave 1, Fire + Lightning + Wall: "wall that stops spells and players, made of Plasma"; Burn,
-- Shock). Server: Forms/Wall.luau (WallUp, then WallCrash with Crash.Burst: the wall detonates where it stops,
-- W-046). Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md. Plasma's palette and pieces (Fx/PlasmaKit.luau), its own
-- shape: not a curtain of flame (Fire Wall) nor a slab of rock (Lava Wall): a standing storm of plasma, columns of
-- lightning re-striking between a white-hot seam on the ground and a crackling top edge, amber fire roaring up
-- through them, that walks forward and then collapses into itself and blows up.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaWall": a wide stance, both palms pressed down at the ground, then flung up) a plasma
--            ball on each palm; on the ground where the wall will rise a white-hot seam splits open from the
--            middle out to both ends, arcs leaping along it and small scorches flickering.
--   rise     a hard star at the base; on frame one the wall stands: a white-hot seam along the ground, columns of
--            pale-yellow lightning re-striking up its whole height every few frames, amber fire rolling up through
--            them, only a very faint, uneven amber haze between them (soft glow blobs fading out to the edges; no
--            sheet, no box outline: review 2026-12-10, the old 0.82 sheet read as a solid orange slab), arcs crawling
--            along its top edge, sparks and soot rising off it, a warm light.
--   advance  it walks forward (WallMove), leaving a line of star scorches on the ground behind it; anyone it runs
--            into flashes amber with arcs crawling over them.
--   crash    (the new behaviour, Crash.Burst) the instant it stops, the lightning columns squeeze toward the
--            middle and the fire is sucked in (Crash.Fall s), then it DETONATES: a big plasma blast at its centre
--            and two smaller ones at its ends, a short world dim, a flat electric ring racing out to the burst's
--            reach, forks over the ground, droplets, smoke and a scorched star.
--   hit      a struck body: arcs crawl over it with a lick of flame; it flashes amber (once a second).
--
-- Interface: PlasmaWall.charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau
-- Own), PlasmaWall.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local WallMove = require(script.Parent.WallMove)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)
local PK = require(script.Parent.PlasmaKit)

local PlasmaWall = {}

local randomUnit = PK.randomUnit

-- ===== charge: the seam splitting open where the wall will rise =====

function PlasmaWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance
	local g = Ground.find(center + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local pos = if g then g.position else center - Vector3.new(0, 3, 0)
	local normal = if g then g.normal else Vector3.yAxis
	local cf = CFrame.lookAt(pos, pos + look)
	local w = spell.Width
	local done = false

	-- the white-hot seam growing from the middle out to both ends, cooling to amber
	local seam = Common.part({
		Size = Vector3.new(0.3, 0.12, 0.35),
		CFrame = cf * CFrame.new(0, 0.07, 0),
		Color = el.Core,
	})
	Common.tween(seam, windUp, { Size = Vector3.new(w, 0.12, 0.45) }, Enum.EasingStyle.Linear)
	Common.tween(seam, windUp, { Color = el.Secondary }, Enum.EasingStyle.Linear)
	Common.cleanup(seam, windUp + 0.4)
	local light = Kit.floorLight(pos, el.Light, w * 0.9, 1.8, 0.4, { grow = windUp })
	-- a plasma ball on each palm
	local right = PK.palmCharge(data, windUp, { r1 = 0.4, arms = { "Right" }, light = false })
	local left = PK.palmCharge(data, windUp, {
		point = function()
			return FR.leftPalm(char, 0.3)
		end,
		r1 = 0.4,
		hands = { "LeftHand" },
		arms = { "Left" },
		light = false,
		sound = "WallUp",
	})
	local t0 = os.clock()
	local nextArc = 0
	Kit.every(function()
		if done then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		if os.clock() >= nextArc then -- arcs leaping along the seam, small scorches flickering
			nextArc = os.clock() + 0.06
			local half = w * 0.5 * math.max(k, 0.15)
			local x0 = (math.random() * 2 - 1) * half
			local x1 = math.clamp(x0 + (math.random() * 2 - 1) * 3, -half, half)
			local a = (cf * CFrame.new(x0, 0.25, 0)).Position
			local b = (cf * CFrame.new(x1, 0.25 + math.random() * 1.2 * k, 0)).Position
			PK.arc(a, b, el, 0.25, 0.08, true)
			if math.random() < 0.35 then
				Shock.burn(a, normal, 1.2, el, { cool = 0.3, life = 1.2 })
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			if right then
				right.stop(cancelled)
			end
			if left then
				left.stop(cancelled)
			end
			if cancelled then
				Kit.popLight(light, true)
				Kit.fade(seam, 0.25, { thin = "X" })
			end
		end,
	}
end

-- ===== the wall =====

function PlasmaWall.up(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = budget.lod
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position
	local parts: { BasePart } = {}
	local emitters: { ParticleEmitter } = {}
	local function keep(p: BasePart?, onGround: boolean?): BasePart?
		if p then
			m.add(p, onGround)
			Common.cleanup(p, life)
			table.insert(parts, p)
		end
		return p
	end

	-- frame one: a hard star at the base, a flash along the seam
	Kit.starFlash(basePos + Vector3.new(0, 1.5, 0), el.Core, 9, 3)
	Shock.spark(basePos + Vector3.new(0, 1, 0), 2.4, 2, el.Secondary)
	Common.sound("WallUp", basePos)
	Common.sound("ZapStrike", basePos)
	Common.shake(0.25, 0.2, basePos, 35)

	-- an invisible frame in the wall's plane (holds the light and the faint haze; never drawn: a flat sheet read as a
	-- solid orange box, review 2026-12-10)
	local sheet = keep(Common.part({
		Size = Vector3.new(w * 0.98, h * 0.95, 0.15),
		CFrame = cf,
		Transparency = 1,
	})) :: BasePart
	-- the faint, uneven amber haze between the columns: a few soft glow blobs drifting up, kept off the edges (the
	-- box is narrower than the wall) and fading in and out, so there is never an outline
	local hazeBox = keep(Common.part({
		Size = Vector3.new(w * 0.7, h * 0.6, 0.3),
		CFrame = cf * CFrame.new(0, -h * 0.05, 0),
		Transparency = 1,
	})) :: BasePart
	table.insert(
		emitters,
		Common.emitter(hazeBox, {
			Shape = Enum.ParticleEmitterShape.Box,
			Texture = Common.Tex.Glow,
			LockedToPart = true,
			Rate = math.clamp(w * h * 0.025, 3, 8),
			Color = Common.seq(el.Secondary, el.Primary),
			LightEmission = 1,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(0.5, 2),
			Size = Common.nseq({ { 0, 2.5 }, { 0.5, 4.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.35, 0.86 }, { 0.65, 0.88 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
			Rotation = NumberRange.new(0, 360),
			ZOffset = -1,
		})
	)
	-- the white-hot seam on the ground (a thin accent)
	keep(Common.part({
		Size = Vector3.new(w, 0.22, 0.4),
		CFrame = cf * CFrame.new(0, -h / 2 + 0.11, 0),
		Color = el.Core,
	}))
	-- fire rolling up through it, from emitters along the base
	local flames = math.clamp(math.floor(w / 3), 3, 6)
	for i = 1, flames do
		local x = ((i - 0.5) / flames - 0.5) * w
		local holder = keep(Common.part({
			Size = Vector3.new(w / flames, 0.2, 0.6),
			CFrame = cf * CFrame.new(x, -h / 2 + 0.3, 0),
			Transparency = 1,
		})) :: BasePart
		local att = Instance.new("Attachment")
		att.Parent = holder
		table.insert(
			emitters,
			Common.emitter(
				att,
				FR.flame({
					Color = Common.seq(el.Secondary, el.Primary),
					Rate = 22 * math.max(lod, 0.5),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(8, 8),
					Shape = Enum.ParticleEmitterShape.Box,
					Speed = NumberRange.new(h * 0.9, h * 1.3),
					Drag = 1.2,
					Size = Common.nseq({ { 0, 2.6 }, { 0.5, 3.2 }, { 1, 1 } }),
					Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.85),
					LightEmission = 0.45,
				})
			)
		)
	end
	-- sparks and soot rising off the top
	local top = keep(Common.part({
		Size = Vector3.new(w, 0.2, 0.3),
		CFrame = cf * CFrame.new(0, h / 2, 0),
		Transparency = 1,
	})) :: BasePart
	local topAtt = Instance.new("Attachment")
	topAtt.Parent = top
	table.insert(
		emitters,
		Common.emitter(
			topAtt,
			FR.streaks(Common.seq(el.Core, el.Secondary, el.Primary), {
				Rate = 30 * lod,
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(40, 40),
				Speed = NumberRange.new(8, 16),
				Acceleration = Vector3.new(0, -20, 0),
				Lifetime = NumberRange.new(0.3, 0.5),
			})
		)
	)
	if lod > 0.3 then
		table.insert(
			emitters,
			Common.emitter(
				topAtt,
				FR.smoke(el.Dark, {
					Rate = 10,
					Shape = Enum.ParticleEmitterShape.Box,
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.9, 1.3),
				})
			)
		)
	end
	budget:take("emitters", #emitters)
	local light = if lod > 0.3 then Common.light(sheet, el.Light, math.max(w, h) * 0.9, 1.4) else nil

	-- the lightning columns: re-struck up the wall's whole height every few frames, from the drawn (leaning) frame
	local columns = math.clamp(math.floor(w / 2.4), 4, 7)
	local squeeze = 1 -- 1 = full width; the crash pulls it to 0
	local t0 = os.clock()
	local nextStrike, nextTop, nextScorch = 0, 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local age = now - t0
		if age > duration + 4 then
			conn:Disconnect()
			return
		end
		local v = m.vis()
		nextStrike -= dt
		if nextStrike <= 0 then
			nextStrike = 0.06
			local n = if lod >= 0.5 then 2 else 1
			for _ = 1, n do
				local i = math.random(1, columns)
				local x = ((i - 0.5) / columns - 0.5) * w * squeeze + (math.random() - 0.5) * 1.2
				local a = (v * CFrame.new(x, -h / 2 + 0.2, 0)).Position
				local b = (v * CFrame.new(x + (math.random() - 0.5) * 2.5 * squeeze, h / 2, 0)).Position
				PK.arc(a, b, el, 0.4, 0.11)
			end
		end
		nextTop -= dt
		if nextTop <= 0 then -- arcs crawling along the top edge
			nextTop = 0.08
			local x0 = (math.random() - 0.5) * w * squeeze
			local x1 = x0 + (math.random() - 0.5) * 4
			PK.crackle(
				(v * CFrame.new(x0, h / 2, 0)).Position,
				(v * CFrame.new(x1, h / 2 + math.random() * 0.8, 0)).Position,
				el,
				0.07,
				0.07
			)
		end
		if light then
			light.Brightness = 1.1 + math.random() * 0.6
		end
		nextScorch -= dt
		if nextScorch <= 0 and m.moving() and not m.crashing then -- star scorches left behind as it walks
			nextScorch = 0.15
			local at = m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, 0.8)
			Shock.burn(at.Position + Vector3.yAxis, Vector3.yAxis, 2 + math.random(), el, { cool = 0.6, life = 2.5 })
		end
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local fall = math.max(d.fall or 0.2, 0.1)
		local burst: number = d.burst or (spell.Crash and spell.Crash.Burst) or math.max(w, h)
		local final: CFrame = d.cframe or m.cf()
		m.stop()
		-- the collapse: the columns squeeze toward the middle, the fire and the haze are sucked in
		local c0 = os.clock()
		Kit.every(function()
			local k = math.clamp((os.clock() - c0) / fall, 0, 1)
			squeeze = 1 - 0.85 * k * k
			if sheet.Parent then
				sheet.Size = Vector3.new(w * 0.98 * squeeze, h * 0.95 * (1 - 0.3 * k), 0.15)
			end
			return k < 1
		end)
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		local mid = (final * CFrame.new(0, 0, 0)).Position
		for _ = 1, if lod >= 0.5 then 6 else 3 do
			local side = if math.random() < 0.5 then -1 else 1
			local from = (final * CFrame.new(side * w * 0.5, (math.random() - 0.5) * h, 0)).Position
			PK.arc(from, mid, el, 0.35, fall)
		end
		Common.sound("ZapCharge", mid)
		task.delay(fall, function()
			conn:Disconnect()
			for _, p in ipairs(parts) do
				p:Destroy()
			end
			if light then
				light:Destroy()
			end
			-- the detonation: one big blast at the centre, two smaller at the ends
			local g = Ground.find(mid, Vector3.yAxis, h)
			local gp = if g then g.position else (final * CFrame.new(0, -h / 2, 0)).Position
			local gn = if g then g.normal else Vector3.yAxis
			local b = PK.blast(gp + gn * 1.5, gn, el, {
				radius = burst,
				size = 1.4,
				mine = mine,
				dim = true,
				shake = 0.55,
				scorch = false,
			})
			Shock.ring(gp + gn * 0.15, gn, 2, burst, 0.3, { rim = el.Secondary })
			Shock.burn(gp, gn, 7, el, { cool = 1.2, life = 4, cracks = true })
			for _, sx in ipairs({ -1, 1 }) do
				task.delay(0.05, function()
					local p = (final * CFrame.new(sx * w * 0.35, -h / 2 + 1.5, 0)).Position
					PK.blast(p, gn, el, { radius = burst * 0.5, size = 0.8, budget = b, sound = false, shake = 0.1 })
				end)
			end
			Common.sound("WallBreak", gp)
		end)
	end
	return state
end

-- ===== the crash (server "WallCrash") =====

function PlasmaWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
		return
	end
	-- no wall drawn here (joined late): just the blast
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local p = (cf * CFrame.new(0, -size.Y / 2 + 1.5, 0)).Position
	task.delay(data.fall or 0.2, function()
		PK.blast(p, Vector3.yAxis, el, { radius = data.burst or 10, size = 1.4, mine = Kit.isMine(data.caster) })
	end)
end

-- ===== a struck body =====

function PlasmaWall.hit(point: Vector3, el, data)
	PK.body(data and data.victim, point, el)
	if data and data.victim then
		local torso = Shock.torsoOf(data.victim)
		if torso then
			PK.arc(torso.Position + randomUnit() * 2, torso.Position, el, 0.3, 0.1)
		end
	end
end

return PlasmaWall
