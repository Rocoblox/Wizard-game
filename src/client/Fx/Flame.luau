-- Flame Burst look (Form "Stream", Source "RightHand", Element Fire; VFX overhaul Phase C, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: a flamethrower out of the open right palm.
-- Also the shared fire helpers every Fire spell module uses (Flame.fire / loop / embers / smoke / blade /
-- overlay...), so the Fire spells all burn the same way as the approved Fireball.
--
-- In plain words, phase by phase:
--   charge   a flame catches in the open right palm: a 2-frame spark, then a small white-hot tongue of fire
--            that swells, streak sparks sucked into the palm, embers and a thin soot wisp rising off it, a small
--            warm light under the hand (Flame.charge, called by Fx/Charge.luau).
--   release  a star flash at the palm, a fan of thin flame blades (Blender "FlameBlade") flung forward, a thin
--            ring snapping out round the wrist and a spray of streak sparks.
--   pour     for StreamTime seconds a roaring cone of real fire (FireBurstHD flipbooks): white-hot and tight at
--            the palm, big rolling orange flames further out, thin flame blades lashing out through the cone and
--            thinning away, streak sparks and embers flying past the end, dark soot rolling off the top (drawn
--            behind the fire), a flickering light running down the cone; the ground it passes is scorched and the
--            far end is left with a glowing magma burn.
--   end      the flame chokes off at the palm in a puff of soot; embers keep drifting for a second.
--   hit      each tick, flames lick up the struck body, a small star and sparks, the body flashes fire orange.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Flame = {}

-- ===== shared fire helpers (used by FlameRing, BlazeOrb, FireWall, FireWhip, FlameBeam, BlazeDash) =====

local FIRE = Common.Config.Spells.Elements.Fire
Flame.SMOKE_GREY = Color3.fromRGB(70, 62, 58) -- smoke turns from soot to grey as it rises
-- fire tints over a particle's life (the flipbooks are near-white: colour only on the rim, look rule 1)
Flame.COOL = Common.seq(FIRE.Secondary, FIRE.Primary) -- flames: yellow-orange to deep orange
Flame.HOT = Common.seq(FIRE.Core, FIRE.Secondary) -- the white-hot inner flames
Flame.OWN = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 190, 150)) -- big blasts: the sheet's own colours
Flame.BLAST = ColorSequence.new({ -- a hot mass: white-hot, then yellow, orange, and a dark red as it dies
	ColorSequenceKeypoint.new(0, FIRE.Core),
	ColorSequenceKeypoint.new(0.2, FIRE.Secondary),
	ColorSequenceKeypoint.new(0.6, FIRE.Primary),
	ColorSequenceKeypoint.new(1, FIRE.Primary:Lerp(FIRE.Dark, 0.55)),
})

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- a burst of real fire (FireBurstHD: flares, licks up in tongues, burns out), yellow-orange by default
function Flame.fire(props)
	return Kit.flip("FireBurstHD", merge({ Color = Flame.COOL }, props))
end

-- a steady looping tongue of fire (FireLoop: torches, a flame held in the hand)
function Flame.loop(props)
	return Kit.flip("FireLoop", merge({ Color = Flame.COOL }, props))
end

-- glowing embers (EmberSpecks), white-hot to orange
function Flame.embers(el, props)
	local base = Kit.flip("EmberSpecks", {
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.16 }, { 0.6, 0.1 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(0),
	})
	if not Kit.hasFlip("EmberSpecks") then -- the fallback (Specs) is a single dot: no flipbook grid
		base.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		base.FlipbookMode = nil
	end
	return merge(base, props)
end

-- rolling smoke (SmokeRoll), unlit-ish, in `color` (el.Dark = soot)
function Flame.smoke(color: Color3, props)
	return Kit.flip(
		"SmokeRoll",
		merge({
			Color = ColorSequence.new(color),
			LightEmission = 0,
			LightInfluence = 0.55,
		}, props)
	)
end

-- stretched streak sparks as a continuous emitter (props override)
function Flame.streaks(el, props)
	return merge({
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.8 } }),
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
		Speed = NumberRange.new(5, 14),
		Drag = 2,
		Lifetime = NumberRange.new(0.3, 0.6),
	}, props)
end

-- One thin, sharp flame blade (Blender "FlameBlade", a flat S-bent tongue with a needle tip): its root at
-- `root`, pointing along `dir`, full size on frame one, then it fades by getting THINNER (and a little longer)
-- while it flies. A white-hot inner copy goes first, the orange rim after it.
-- o: len (studs, default 3), width (default len * 0.45), vel (Vector3), drag, time (default 0.2), roll
-- (radians round dir, default random), alpha (start transparency of the rim, default 0.25), hot (false = no
-- white core copy), colorTo (default el.Primary), follow (function() -> CFrame?).
function Flame.blade(root: Vector3, dir: Vector3, el, o)
	o = o or {}
	if not Mesh.has("FlameBlade") then
		return nil
	end
	local len = o.len or 3
	local width = o.width or len * 0.45
	local time = o.time or 0.2
	local roll = o.roll or math.random() * math.pi * 2
	local d = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.yAxis
	local cf = Mesh.along(root + d * len * 0.5, d, roll)
	local a0 = o.alpha or 0.25
	local rim = Mesh.play("FlameBlade", {
		cf = cf,
		follow = o.follow,
		scale = Vector3.new(width / 0.97, len / 2, 1),
		grow = Vector3.new(0.12, 1.25, 1),
		growEase = "in",
		vel = o.vel,
		drag = o.drag,
		time = time,
		hold = 0.25,
		color = el.Secondary,
		colorTo = o.colorTo or el.Primary,
		alpha = { a0, 1 },
	})
	if o.hot ~= false then
		Mesh.play("FlameBlade", {
			cf = cf * CFrame.new(0, -len * 0.08, 0),
			follow = o.follow,
			scale = Vector3.new(width * 0.42 / 0.97, len * 0.8 / 2, 1.4),
			grow = Vector3.new(0.1, 1.2, 1),
			growEase = "in",
			vel = o.vel,
			drag = o.drag,
			time = time * 0.6,
			hold = 0.2,
			color = el.Core,
			colorTo = el.Secondary,
			alpha = { math.max(a0 - 0.1, 0), 1 },
		})
	end
	return rim
end

-- ===== the hit overlay (look rule 8) =====

local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

-- The struck body flashes fire orange (at most every `gap` seconds per body, for ticking spells).
function Flame.overlay(victim: Instance?, el, gap: number?)
	if not victim or not victim:IsA("Model") then
		return
	end
	local now = os.clock()
	if now - (lastOverlay[victim] or -1) < (gap or 0.25) then
		return
	end
	lastOverlay[victim] = now
	Kit.hitOverlay(victim, el.Primary)
end

-- Every body (but the caster) within `radius` of `center` flashes (area spells: the server's message has no list).
function Flame.overlayAround(center: Vector3, radius: number, caster: Instance?, el, gap: number?)
	for _, body in ipairs(Targets.all()) do
		if body ~= caster then
			local r = Targets.root(body)
			if r and (r.Position - center).Magnitude <= radius then
				Flame.overlay(body, el, gap)
			end
		end
	end
end

-- The body closest to `point` (within `reach` studs) flashes: for hits that only tell us where.
function Flame.overlayNear(point: Vector3, el, reach: number?, gap: number?)
	local best, bestD = nil, reach or 4
	for _, body in ipairs(Targets.all()) do
		local r = Targets.root(body)
		if r then
			local d = (r.Position - point).Magnitude
			if d < bestD then
				best, bestD = body, d
			end
		end
	end
	Flame.overlay(best, el, gap)
end

-- The body a raycast/spherecast hit belongs to, if any.
function Flame.bodyOf(part: Instance?): Model?
	return Targets.fromPart(part)
end

-- ===== Flame Burst =====

-- the palm point: just past the open right palm (the spell's Source), kept at least at chest-ish height
local function palmOf(char: Model, spellId: string): Vector3?
	return Common.castPoint(char, spellId)
end

local function groundParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { Instance } = { Common.Folder }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(list, plr.Character)
		end
	end
	params.FilterDescendantsInstances = list
	return params
end

-- charge: a flame catches in the open palm (Fx/Charge.luau OWN calls this with the spell's WindUp)
function Flame.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = palmOf(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false

	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.12,
		CFrame = CFrame.new(p0),
		Color = el.Core,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local up = Instance.new("Attachment")
	up.Parent = heart

	-- the tongue of fire standing in the palm (looping flame), with a hotter white core inside it
	local tongue = Common.emitter(
		up,
		Flame.loop({
			LockedToPart = true,
			Rate = 40,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(8, 8),
			Speed = NumberRange.new(0.5, 1),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 0.7 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.16, 0.22),
			Rotation = NumberRange.new(-8, 8),
			RotSpeed = NumberRange.new(0),
			LightEmission = 0.3,
			Brightness = 1.2,
		})
	)
	local inner = Common.emitter(
		att,
		Flame.loop({
			LockedToPart = true,
			Color = Flame.HOT,
			Rate = 30,
			Size = NumberSequence.new(0.3),
			Speed = NumberRange.new(0),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.2 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.16),
			Rotation = NumberRange.new(-6, 6),
			RotSpeed = NumberRange.new(0),
			LightEmission = 0.6,
			Brightness = 1.5,
			ZOffset = 0.2,
		})
	)
	-- streak sparks sucked into the palm (the readable wind-up)
	local pull = Common.emitter(
		att,
		Flame.streaks(el, {
			Rate = 30 * lod,
			Color = Flame.HOT,
			Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
			Speed = NumberRange.new(-11, -8),
			Drag = 0,
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.13),
			LockedToPart = true,
		})
	)
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local embers = Common.emitter(
		up,
		Flame.embers(el, {
			Rate = 18 * lod,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(40, 40),
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 1.5,
			Lifetime = NumberRange.new(0.4, 0.7),
		})
	)
	local wisp = Common.emitter(
		up,
		Flame.smoke(el.Dark, { -- the dark neighbour: a thin soot wisp
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 1.1 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.45, 0.65),
		})
	)
	local light: PointLight? = if lod > 0.3 then Common.light(heart, el.Light, 4, 0.2) else nil
	Kit.starFlash(p0, el.Secondary, 1.4, 2, { pop = false, streak = false })
	Common.sound("FlameCast", heart)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not char.Parent then
			return
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local p = palmOf(char, data.spell)
		if not p then
			return
		end
		local flicker = 1 + (math.random() - 0.5) * 0.15
		heart.CFrame = CFrame.new(p)
		heart.Size = Vector3.one * (0.12 + 0.22 * e) * flicker
		up.WorldCFrame = CFrame.new(p + Vector3.new(0, 0.15 + 0.2 * e, 0))
		tongue.Size = Common.nseq({ { 0, 0.4 + 0.7 * e }, { 1, 0.6 + 1.1 * e } })
		inner.Size = NumberSequence.new(0.3 + 0.4 * e)
		pull.Rate = (20 + 60 * k) * lod
		if light then
			light.Range = 4 + 4 * e
			light.Brightness = (0.2 + 0.7 * e) * flicker
		end
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d ~= embers and d ~= wisp then
					d:Clear()
				end
			end
		end
		heart.Transparency = 1
		if light then
			light.Enabled = false
		end
		Common.cleanup(heart, 1)
		if cancelled then -- the flame chokes out in the palm
			Kit.sparks(p, 10, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod })
			Common.burst(
				att,
				3,
				Flame.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
		-- released: the pour takes over on the same frame (Flame.cast)
	end
	return handle
end

-- the release frame at the palm
local function release(tip: Vector3, dir: Vector3, el, lod: number)
	Kit.starFlash(tip, el.Primary, 5, 2)
	local cf = CFrame.lookAt(tip, tip + dir)
	for i = 1, 4 do -- a fan of thin flame blades flung forward
		local yaw = (i - 2.5) * 0.22 + (math.random() - 0.5) * 0.1
		local d = (cf * CFrame.Angles(math.random() * 0.2 - 0.05, yaw, 0)).LookVector
		Flame.blade(tip, d, el, {
			len = 3 + math.random() * 1.5,
			width = 1.1,
			vel = d * (34 + math.random() * 12),
			drag = 3,
			time = 0.2,
			alpha = 0.15,
		})
	end
	Mesh.play("RingThin", { -- a thin ring snapping out round the wrist
		cf = Mesh.up(tip, dir),
		scale = Vector3.new(0.4, 3, 0.4),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.15,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Kit.sparks(tip, 18, { el = el, dir = dir, spread = 22, speed = { 45, 80 }, life = { 0.12, 0.25 }, lod = lod })
end

-- The roaring cone of fire.
local function pour(char: Model, dir: Vector3, el, spell, spellId: string)
	local tip0 = palmOf(char, spellId)
	if not tip0 then
		return
	end
	local mine = Kit.isMine(char, nil)
	local budget = Kit.budget.new(tip0, mine)
	local lod = budget.lod
	local life = spell.StreamTime
	local range = spell.Range
	local half = spell.ConeAngle / 2
	release(tip0, dir, el, lod)

	local mover = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(tip0, tip0 + dir) })
	local att = Instance.new("Attachment")
	att.Parent = mover
	Common.cleanup(mover, life + 2.2)

	-- 1. white-hot young flames right at the palm: small, fast, tight
	local core = Common.emitter(
		att,
		Flame.fire({
			Color = Flame.HOT,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half * 0.25, half * 0.25),
			Speed = NumberRange.new(range * 1.2, range * 1.5),
			Drag = 5,
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 0.5, 2 }, { 1, 2.8 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.7, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.32, 0.4),
			LightEmission = 0.6,
			Brightness = 1.4,
			ZOffset = 0.6,
			Rate = 34 * math.max(lod, 0.5),
		})
	)
	-- 2. the flame body: big rolling real flames widening and rising as they slow (the sheet's own colours)
	local body = Common.emitter(
		att,
		Flame.fire({
			Color = Flame.OWN,
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half * 0.7, half * 0.5),
			Speed = NumberRange.new(range * 1.5, range * 2.1),
			Drag = 2.8,
			Acceleration = Vector3.new(0, 7, 0),
			Size = Common.nseq({ { 0, 1.4 }, { 0.4, 4.8 }, { 1, 7.5 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.78),
			LightEmission = 0.45,
			Brightness = 1.3,
			Rate = 28 * math.max(lod, 0.5),
		})
	)
	-- 3. dark soot rolling off the top and the far end, drawn behind the fire (the dark neighbour)
	local smoke = Common.emitter(
		att,
		Flame.smoke(el.Dark, {
			Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half * 0.8, half * 0.6),
			Speed = NumberRange.new(range * 1.2, range * 1.7),
			Drag = 2.4,
			Acceleration = Vector3.new(0, 7, 0),
			Size = Common.nseq({ { 0, 2 }, { 1, 8 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.4),
			ZOffset = -1.5,
			Rate = if lod > 0.3 then 15 else 0,
		})
	)
	-- 4. streak sparks flying past the end of the cone, and embers drifting up out of it
	local sparks = Common.emitter(
		att,
		Flame.streaks(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half, half * 0.8),
			Speed = NumberRange.new(range * 2.4, range * 3.4),
			Drag = 2.2,
			Acceleration = Vector3.new(0, 8, 0),
			Size = Common.nseq({ { 0, 0.18 }, { 1, 0.03 } }),
			Lifetime = NumberRange.new(0.3, 0.6),
			Rate = 40 * lod,
		})
	)
	local embers = Common.emitter(
		att,
		Flame.embers(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(half, half * 0.8),
			Speed = NumberRange.new(range * 1.2, range * 2),
			Drag = 2.5,
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.7, 1.3),
			Rate = 28 * lod,
		})
	)

	-- burnt ground along the cone as the fire passes, a glowing magma burn where it reaches furthest
	for i, k in ipairs({ 0.3, 0.55, 0.8 }) do
		task.delay(life * 0.15 * i, function()
			local look = Ground.find(tip0 + dir * range * k, Vector3.yAxis, 10)
			if look then
				Ground.scorch(look.position, look.normal, 4 + k * 8)
			end
		end)
	end
	task.delay(life * 0.5, function()
		local g = workspace:Raycast(tip0 + dir * range * 0.72, Vector3.new(0, -10, 0), groundParams())
		if g then
			Kit.groundMark("magma", g.Position, g.Normal, 6, { el = el, budget = budget, coolTime = 1.8 })
		end
	end)

	-- one modest, flickering firelight that runs a little way down the cone (shadowless)
	local glow =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(tip0 + dir * range * 0.3) })
	Common.cleanup(glow, life + 0.8)
	local light: PointLight? = nil
	if budget:take("lights", 1) > 0 then
		light = Common.light(glow, el.Light, 16, 1.6)
	end

	local emitters = { core, body, smoke, sparks, embers }
	local t = 0
	local nextBlade = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local hum = char:FindFirstChildOfClass("Humanoid")
		local stopped = char.Parent == nil or not hum or hum.Health <= 0 or char:GetAttribute("Ragdolled")
		local now = palmOf(char, spellId)
		if now and not stopped then
			mover.CFrame = CFrame.lookAt(now, now + dir)
			glow.CFrame = CFrame.new(now + dir * range * (0.25 + 0.25 * math.min(t / life, 1)))
			-- thin flame blades lashing out through the cone and thinning away
			nextBlade -= dt
			if nextBlade <= 0 and lod > 0.3 then
				nextBlade = 0.055
				local yaw = math.rad((math.random() - 0.5) * half * 1.1)
				local pitch = math.rad((math.random() - 0.4) * half * 0.6)
				local d = (CFrame.lookAt(now, now + dir) * CFrame.Angles(pitch, yaw, 0)).LookVector
				Flame.blade(now + d * 1.5, d, el, {
					len = 3.5 + math.random() * 2.5,
					width = 1.3 + math.random() * 0.6,
					vel = d * (40 + math.random() * 18) + Vector3.new(0, 4, 0),
					drag = 2.5,
					time = 0.24,
					alpha = 0.3,
				})
			end
		end
		if light then
			light.Brightness = 1.4 + math.noise(t * 14, 7) * 0.9
		end
		if t >= life or stopped then
			conn:Disconnect()
			for _, e in ipairs(emitters) do
				e.Enabled = false
			end
			if light then
				Common.tween(light, 0.35, { Brightness = 0 })
			end
			if now then -- the flame chokes off at the palm: a puff of soot, embers drifting
				Common.burst(
					att,
					Kit.budget.count(4, lod),
					Flame.smoke(el.Dark, {
						Speed = NumberRange.new(1, 3),
						Acceleration = Vector3.new(0, 4, 0),
						Size = Common.nseq({ { 0, 0.8 }, { 1, 3 } }),
						Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.7, 1),
					})
				)
				Common.burst(
					att,
					Kit.budget.count(10, lod),
					Flame.embers(el, {
						Speed = NumberRange.new(1, 4),
						Acceleration = Vector3.new(0, 4, 0),
						Lifetime = NumberRange.new(0.6, 1.1),
					})
				)
			end
		end
	end)
	Common.sound("FlameCast", mover)
	Common.shake(0.18, life, tip0, 30)
end

function Flame.cast(data)
	local el, spell = Common.element(data.spell)
	-- the charge in the palm is drawn by Flame.charge (Fx/Charge.luau); the cone pours out when it is full
	Common.afterCharge(data.caster, spell.WindUp, function()
		pour(data.caster, data.dir, el, spell, data.spell)
	end)
end

-- Flames licking a body that is hit (once per tick).
function Flame.hit(point: Vector3, el)
	local budget = Kit.budget.new(point, false)
	local _, att = Common.anchor(CFrame.new(point), 1.6)
	Kit.starFlash(point, el.Secondary, 2.2, 2, { pop = false })
	Common.burst(
		att,
		Kit.budget.count(3, budget.lod),
		Flame.fire({
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.45, 0.6),
			SpreadAngle = Vector2.new(40, 40),
			EmissionDirection = Enum.NormalId.Top,
		})
	)
	Kit.sparks(point, 10, { el = el, speed = { 18, 36 }, gravity = 30, life = { 0.15, 0.35 }, budget = budget })
	Flame.overlayNear(point, el, 4, 0.3)
end

return Flame
