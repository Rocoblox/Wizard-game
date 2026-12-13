-- Shared look pieces for the Steam family of Epics (Epic wave 1, 2026-12-10: Steam Bolt, Steam Slam, Steam Beam,
-- Steam Wall, Steam Rain, Steam Hook, Steam Dash). Steam's palette and recipe come from the Rare Steam and the pilot
-- Steam Orb (Fx/Steam.luau, Fx/SteamOrb.luau): white scalding vapour lit a little by the world, an orange heat glow
-- deep inside it, hissing jets, condensation droplets, dark wet ground. Every spell still draws its own shapes in
-- its own module (W-038); only the recipe and the shared beats live here:
--   SK.vapour(el, props)            the white vapour emitter preset
--   SK.jet(at, dir, el, size, lod)  a hiss of steam spat out in one direction (stretched streak burst)
--   SK.droplets(el, props)          scalding droplets (bright specks falling)
--   SK.pop(center, normal, el, size, budget)   a pressure let go: white star, orange heat flash, vapour dome,
--                                   droplets, a thin steam ring on the ground
--   SK.bank(el, ground, o)          a low bank of burning steam left on the ground (the server's Linger / Spill /
--                                   Trail): round (o.radius) or a strip (o.cf + o.length + o.width); the white fog for
--                                   whoever stands in it (Steam.fogZone), then it thins and lifts away
--   SK.palmCharge(data, windUp, o)  fire in the right palm, frost fed in from the left hand, a knot of steam swelling
--   SK.groundCharge(data, windUp, o) vents hissing open in the ground (cracks glowing orange, steam seeping)
--   SK.hit(point, el, data)         steam bursting off a struck body, which flashes the heat orange (once a second)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local FR = require(script.Parent.FireReactions)
local Steam = require(script.Parent.Steam)

local SK = {}

local ELEMENTS = Common.Config.Spells.Elements
SK.FIRE = ELEMENTS.Fire
SK.FROST = ELEMENTS.Frost
SK.WET = Color3.fromRGB(22, 26, 30) -- the soaked ground

function SK.randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- How opaque Steam's vapour may get, as a share of what each caller asks for (review 2026-12-10: the Steam Epics
-- read as opaque white clouds that hid bodies; steam must stay see-through and never hide players or the caster).
-- Every SK.vapour emitter's Transparency is scaled by this, so a caller's "0.2" becomes about 0.6.
SK.OPACITY = 0.5

-- scale a Transparency sequence so it is never more opaque than SK.OPACITY (1 stays 1)
function SK.thin(seq: NumberSequence, opacity: number?): NumberSequence
	local o = opacity or SK.OPACITY
	local kps = {}
	for _, kp in ipairs(seq.Keypoints) do
		table.insert(kps, NumberSequenceKeypoint.new(kp.Time, 1 - (1 - kp.Value) * o, kp.Envelope))
	end
	return NumberSequence.new(kps)
end

-- white vapour, lit a little by the world and glowing a little by itself (Steam's recipe). Always see-through: the
-- Transparency (the caller's or the default) is thinned by SK.OPACITY.
function SK.vapour(el, props)
	local p = FR.smoke(el.Secondary, {
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.12,
		LightInfluence = 0.35,
		Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.35 }, { 0.7, 0.5 }, { 1, 1 } }),
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Transparency = SK.thin(p.Transparency)
	return p
end

-- scalding droplets: bright specks with a warm rim, falling
function SK.droplets(el, props)
	local p = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, SK.FROST.Secondary),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.07 } }),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.4, 0.7),
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

-- a jet of steam hissing out one way (a stretched vapour streak burst)
function SK.jet(at: Vector3, dir: Vector3, el, size: number, lod: number?)
	local _, att = Common.anchor(CFrame.lookAt(at, at + dir), 1.2)
	Common.burst(att, Kit.budget.count(4, lod or 1), {
		Texture = Common.Tex.SmokeSim or Common.Tex.Smoke,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.2 }, { 1, 1.3 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.2,
		LightInfluence = 0.3,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(8, 8),
		Speed = NumberRange.new(14 * size, 22 * size),
		Drag = 6,
		Size = Common.nseq({ { 0, 0.3 * size }, { 1, 1.2 * size } }),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.22, 0.3),
	})
end

-- the soft orange heat glow behind the vapour (LockedToPart when on a moving part)
function SK.heatGlow(att: Instance, el, size: number, rate: number?, locked: boolean?)
	return Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = locked == true,
		Rate = rate or 16,
		Color = Common.seq(el.Light, el.Primary),
		Size = NumberSequence.new(size),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.15),
		ZOffset = -0.4,
	})
end

-- ===== a pressure let go =====

-- size ~ the blast's radius in studs (a small bolt pop is ~4, an orb ~11). Kept small on screen (pilot lesson:
-- impacts about Kit.impact size 1.0-1.4). The vapour is a thin, short-lived puff thrown outward (review 2026-12-10:
-- it must never sit as a white mass over the bodies): few puffs, at most ~3 studs wide, gone in about half a second;
-- the read is the star, the orange heat flash and the sparks.
function SK.pop(center: Vector3, normal: Vector3, el, size: number, budget)
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)
	Kit.starFlash(center, el.Light, size * 0.9, 2)
	Kit.starFlash(center, el.Core, size * 0.5, 2, { streak = false })
	local puff = math.min(size * 0.4, 3)
	Kit.flipBurst(
		att,
		"SmokeRoll",
		math.clamp(math.floor(size * 0.5), 3, 5),
		SK.vapour(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(100, 100),
			Speed = NumberRange.new(size * 1.6, size * 2.4),
			Drag = 4,
			Size = Common.nseq({ { 0, puff * 0.4 }, { 0.5, puff * 0.8 }, { 1, puff } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.5, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			RotSpeed = NumberRange.new(-40, 40),
		}),
		{ budget = budget }
	)
	if not budget or budget:take("emitters", 1) > 0 then -- the orange heat flash at its heart
		Common.burst(att, 2, {
			Texture = Common.Tex.Glow,
			Color = Common.seq(el.Core, el.Primary),
			Brightness = 1.4,
			Size = Common.nseq({ { 0, size * 0.6 }, { 1, size * 0.9 } }),
			Transparency = Common.nseq({ { 0, 0.25 }, { 0.5, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.18),
			ZOffset = 0.5,
		})
	end
	task.delay(0.035, function()
		Kit.sparks(center, math.floor(8 + size * 2), {
			el = el,
			dir = normal,
			spread = 85,
			speed = { 20 + size * 2, 40 + size * 3 },
			life = { 0.2, 0.4 },
			gravity = 60,
			size = 0.16,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		local g = FR.ground(center, 6)
		Mesh.play("RingThin", {
			cf = Mesh.up(g + Vector3.yAxis * 0.2, Vector3.yAxis),
			scale = Vector3.new(size * 0.25, 4, size * 0.25),
			grow = Vector3.new(4, 0.15, 4),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0.15, 1 },
		})
	end)
end

-- ===== a bank of burning steam left on the ground =====

-- o: duration, height, budget, and either radius (a round bank centred on `ground`) or cf (a frame on the ground)
-- + width (studs along its X) + length (studs along its Z) (a strip). o.noFogNear: a point (the caster at the end of a
-- dash) round which no fog is drawn. The server applies the burn (Linger / Spill / Trail); this only draws.
function SK.bank(el, ground: Vector3, o)
	local duration: number = o.duration or 3
	local height: number = o.height or 7
	local budget = o.budget or Kit.budget.new(ground, false)
	local strip = o.cf ~= nil and o.length ~= nil
	local cf: CFrame = if strip then o.cf else CFrame.new(ground)
	local sx: number = if strip then (o.width or 6) else o.radius * 1.2
	local sz: number = if strip then o.length else o.radius * 1.2
	local area = sx * sz
	local long = math.max(sx, sz) -- the strip's length and width, whichever way it lies in cf
	local short = math.min(sx, sz)
	local function along(k: number, y: number): Vector3 -- k = -0.5..0.5 along the long side
		return if sz >= sx then (cf * CFrame.new(0, y, k * sz)).Position else (cf * CFrame.new(k * sx, y, 0)).Position
	end
	-- the dark wet ground
	if strip then
		Ground.scorch(cf.Position, cf.UpVector, long * 0.6, duration + 1.5, 0.55)
		local n = math.clamp(math.floor(long / short + 0.5), 1, 5)
		for i = 1, n do
			local p = along((i - 0.5) / n - 0.5, 0.06)
			Mesh.play("Puddle", {
				cf = Mesh.up(p, cf.UpVector, math.random() * 6),
				scale = Vector3.new(short * 0.45, 0.4, short * 0.45),
				time = duration + 1.5,
				hold = 0.8,
				color = SK.WET,
				material = Enum.Material.SmoothPlastic,
				reflect = 0.25,
				alpha = { 0.3, 1 },
			})
		end
	else
		Mesh.play("Puddle", {
			cf = Mesh.up(ground + Vector3.yAxis * 0.06, Vector3.yAxis, math.random() * 6),
			scale = Vector3.new(o.radius * 0.8, 0.4, o.radius * 0.8),
			time = duration + 1.5,
			hold = 0.8,
			color = SK.WET,
			material = Enum.Material.SmoothPlastic,
			reflect = 0.25,
			alpha = { 0.25, 1 },
		})
	end
	local box = Common.part({
		Size = Vector3.new(sx, height * 0.35, sz),
		CFrame = cf * CFrame.new(0, height * 0.25, 0),
		Transparency = 1,
	})
	Common.cleanup(box, duration + 4)
	local puff = math.clamp(math.sqrt(area) * 0.5, 3, 6)
	-- see-through steam no wider than the gameplay area (pilot lesson: never hide the caster)
	local churn = Common.emitter(
		box,
		SK.vapour(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = math.clamp(area * 0.035, 3, 7) * math.max(budget.lod, 0.5),
			Size = Common.nseq({ { 0, puff * 0.7 }, { 0.5, puff }, { 1, puff * 1.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.6 }, { 0.75, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, 0.8, 0),
			RotSpeed = NumberRange.new(-25, 25),
			Lifetime = NumberRange.new(1.5, 2),
		})
	)
	-- the scalding read: orange heat glowing low in the bank (not the white)
	local heat = Common.emitter(box, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Glow,
		Rate = math.clamp(area * 0.035, 3, 7),
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, puff * 0.6 }, { 1, puff } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.78 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1, 1.4),
		ZOffset = -2,
	})
	budget:take("emitters", 2)
	local tEnd = os.clock() + duration
	-- vents hissing up through it
	task.spawn(function()
		while os.clock() < tEnd - 0.3 do
			local p = (cf * CFrame.new((math.random() - 0.5) * sx * 0.85, 0.3, (math.random() - 0.5) * sz * 0.85)).Position
			Kit.flipBurst(
				p,
				"SmokeRoll",
				3,
				SK.vapour(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(8, 8),
					Speed = NumberRange.new(9, 14),
					Drag = 2,
					Size = Common.nseq({ { 0, 0.5 }, { 1, 2 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				}),
				{ lod = budget.lod }
			)
			task.wait(0.3 + math.random() * 0.2)
		end
	end)
	-- the white fog for this computer's player while inside (Steam's own trick)
	if strip then
		local r = short * 0.55
		local n = math.max(1, math.ceil(long / (r * 1.4)))
		for i = 1, n do
			local p = along((i - 0.5) / n - 0.5, 0)
			if not (o.noFogNear and (p - o.noFogNear).Magnitude < r + 3) then
				Steam.fogZone(p, r, height, duration)
			end
		end
	else
		Steam.fogZone(ground, o.radius, height, duration)
	end
	task.delay(duration, function()
		churn.Enabled = false
		heat.Enabled = false
		Kit.flipBurst(
			cf.Position + Vector3.new(0, height * 0.35, 0),
			"SmokeRoll",
			3,
			SK.vapour(el, {
				Speed = NumberRange.new(2, 4),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, puff }, { 1, puff * 1.4 } }),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}),
			{ lod = budget.lod }
		)
	end)
end

-- ===== charges =====

-- fire in the right palm, frost streaming off the left fingers into it, a knot of steam swelling over the palm.
-- o: size (final radius of the knot, default 0.8), lift (how far above the palm, default 0.25 + radius),
-- squeeze (true: in the last fifth it squeezes small and white, a pressure building), whistle (jets per second).
-- Returns a handle with stop(cancelled) and center() (where the knot is now).
function SK.palmCharge(data, windUp: number, o: any?)
	o = o or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, 0.4)
	if not p0 then
		return nil
	end
	local size: number = o.size or 0.8
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.15,
		CFrame = CFrame.new(p0),
		Color = el.Primary,
		Transparency = 0.25,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local fireAtt = Instance.new("Attachment")
	fireAtt.Parent = heart
	local frostAtt = Instance.new("Attachment")
	frostAtt.Parent = heart
	local ball = Common.emitter(
		att,
		SK.vapour(el, {
			LockedToPart = true,
			Rate = 40,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 1.2 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-160, 160),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	local glow = SK.heatGlow(att, el, 1, 14, true)
	Common.emitter( -- fire in the right palm, under the knot
		fireAtt,
		FR.flame({
			Color = Common.seq(SK.FIRE.Secondary, SK.FIRE.Primary),
			Rate = 22,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.45 }, { 1, 0.1 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.4,
		})
	)
	local frost = Common.emitter( -- frost mist streaming off the left fingers into the knot
		frostAtt,
		Kit.flip("FrostMist", {
			Color = Common.seq(SK.FROST.Secondary, SK.FROST.Primary),
			Rate = 22,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(4, 6),
			Drag = 2,
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.9 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	local specks = Common.emitter(att, { -- condensation drawn in
		Texture = Common.Tex.Specs,
		Color = Common.seq(SK.FROST.Core, el.Secondary),
		LightEmission = 1,
		Rate = 22 * lod,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.02 } }),
		Speed = NumberRange.new(-6, -4),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2),
		LockedToPart = true,
	})
	specks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(p0, el.Light, 1.2, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 9, 1.5, 0.4, { grow = windUp })
	Common.sound("CloudCast", heart)

	local center = p0
	local jetGap = 1 / (o.whistle or 7)
	local nextJet = 0.12
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local palm = FR.palm(char, data.spell, 0.3)
		if not palm then
			return true
		end
		local r = (0.25 + 0.75 * e) * size
		if o.squeeze and k > 0.8 then -- the pressure building: it squeezes small and white-hot
			r *= 1 - (k - 0.8) * 2.5
		end
		center = palm + Vector3.new(0, o.lift or (0.25 + r), 0)
		heart.CFrame = CFrame.new(center)
		heart.Size = Vector3.one * (0.15 + 0.4 * e) * size * (1 + math.sin(t * 30) * 0.08)
		heart.Color = if o.squeeze and k > 0.8 then el.Core else el.Primary
		ball.Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 2.4 } })
		ball.Rate = 40 + 40 * e
		glow.Size = NumberSequence.new((1 + 2.2 * e) * size)
		fireAtt.WorldPosition = palm
		local lp = FR.leftPalm(char, 0.25)
		if lp then
			frostAtt.WorldCFrame = CFrame.lookAt(lp, center)
		else
			frost.Enabled = false
		end
		if t >= nextJet then -- a hiss of steam spat out of the swelling knot
			nextJet = t + jetGap * (0.8 + math.random() * 0.4)
			local out = SK.randomUnit()
			SK.jet(center + out * r, out, el, (0.35 + 0.4 * e) * size, lod)
		end
		return true
	end)

	local handle = {}
	function handle.center(): Vector3
		return center
	end
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d == ball or d == glow or d == specks then
					d:Clear()
				end
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
		if cancelled then
			Kit.popLight(light, true)
			Kit.flipBurst(
				p,
				"SmokeRoll",
				4,
				SK.vapour(el, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- vents hissing open in the ground: thin orange-glowing cracks, steam seeping and spurting up out of them,
-- droplets spat, a warm floor light growing. o.points(): the vent positions (on the ground; called once),
-- o.light: where the floor light sits. Returns a handle with stop(cancelled).
function SK.groundCharge(data, windUp: number, o)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local pts: { Vector3 } = o.points()
	if #pts == 0 then
		return nil
	end
	local lod = Kit.budget.lod(pts[1], Kit.isMine(char, nil))
	local done = false
	local seeps: { ParticleEmitter } = {}
	for i, p in ipairs(pts) do
		local g = Ground.find(p + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
		local gp = if g then g.position else p
		local gn = if g then g.normal else Vector3.yAxis
		Ground.crack(gp, gn, o.crack or 2.2, {
			glow = el.Primary,
			glowCore = el.Light,
			glowTime = windUp + 0.4,
			life = windUp + 2,
		})
		if i <= 6 or lod >= 1 then
			local _, att = Common.anchor(CFrame.lookAt(gp + gn * 0.2, gp + gn * 2), windUp + 1.5)
			table.insert(
				seeps,
				Common.emitter(
					att,
					SK.vapour(el, {
						Rate = 6 * math.max(lod, 0.5),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(15, 15),
						Speed = NumberRange.new(2, 5),
						Acceleration = Vector3.new(0, 2, 0),
						Size = Common.nseq({ { 0, 0.5 }, { 1, 2.2 } }),
						Lifetime = NumberRange.new(0.6, 0.9),
					})
				)
			)
		end
	end
	local light = Kit.floorLight(o.light or pts[1], el.Light, o.lightRange or 12, 1.6, 0.4, { grow = windUp })
	Common.sound("CloudCast", o.light or pts[1])
	Common.shake(0.08, windUp, o.light or pts[1], 30)
	-- spurts: one vent at a time coughs a short jet straight up, faster as the charge builds
	local t0 = os.clock()
	task.spawn(function()
		while not done and os.clock() - t0 < windUp do
			local k = (os.clock() - t0) / math.max(windUp, 0.05)
			local p = pts[math.random(1, #pts)]
			SK.jet(p + Vector3.new(0, 0.3, 0), Vector3.yAxis, el, 0.5 + k * 0.6, lod)
			if math.random() < 0.5 then
				local _, att = Common.anchor(CFrame.new(p + Vector3.new(0, 0.4, 0)), 1)
				Common.burst(att, Kit.budget.count(4, lod), SK.droplets(el, { Speed = NumberRange.new(4, 9) }))
			end
			task.wait(0.12 - k * 0.06)
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		for _, e in ipairs(seeps) do
			e.Enabled = false
		end
		if cancelled then
			Kit.popLight(light, true)
			Common.sound("CastFizzle", o.light or pts[1])
		else
			Kit.popLight(light)
		end
	end
	return handle
end

-- ===== a struck body =====

function SK.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(nil, data and data.victim))
	Kit.flipBurst(
		point,
		"SmokeRoll",
		3,
		SK.vapour(el, {
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
			Lifetime = NumberRange.new(0.35, 0.55),
		}),
		{ budget = budget }
	)
	Kit.sparks(point, 8, { el = el, speed = { 14, 28 }, gravity = 40, life = { 0.15, 0.3 }, budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return SK
