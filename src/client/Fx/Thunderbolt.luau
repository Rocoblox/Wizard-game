-- Thunderbolt look (Lightning + Bolt, Source "RightHand", pose "Thunderbolt": the hand drawn back over the shoulder,
-- then a hard throwing snap). Phase C rebuild (2026-12-10): not a glowing ball but a real bolt of lightning thrown
-- from the palm (fighter reel: gold = force, blue-white = the current, white-hot cores, dark next to them).
--
--   charge   current gathers in the drawn-back palm (Shock.palm): white-hot point, blue-white halo, sparks sucked
--            in, arcs crawling up the arm and snapping off the fingers, a gold glint just before the throw.
--   release  frame one: a gold star at the palm, a 2-frame electric starburst, a thin gold crescent along the
--            throw, a razor ring snapping out round the hand, streak sparks thrown forward, a dark puff left behind.
--   flight   a tiny white-hot tip with a hard thin white-to-blue streak; behind it a jagged channel (fork meshes)
--            re-drawn every 2 frames with a new shape so it writhes, short forks snapping off, a fading afterimage.
--            Its own light is small (bodies must not wash out).
--   impact   peak in 1-2 frames: a 3-frame gold star, a 3D starburst, the last channel stabbing in; 35 ms the
--            electric splash; 60 ms gold streak sparks with gravity; a jagged shock ring with a dark edge; forks
--            racing out over the ground; a short floor light; storm-yellow overlay on a struck body; a Lichtenberg
--            burn that cools gold -> ember and stays dark; a dark smoke puff; then 0.7 s of crackles flickering
--            over the burn and embers drifting.
--
-- Bolt.luau look interface: muzzle / make / step / stop / impact / late. Charge.luau OWN: charge(data, windUp).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local Thunderbolt = {}

local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC
local HEAD = 7 -- studs of channel drawn behind the bolt's tip

-- (kept for older callers) one flash of a channel from a to b
function Thunderbolt.channel(a: Vector3, b: Vector3, _el, width: number, life: number)
	Shock.bolt(a, b, width * 0.6, life)
end
Thunderbolt.COLD = ARC

-- per bolt: where the trail last reached, and the timers
local live: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge =====

function Thunderbolt.charge(data, windUp: number)
	return Shock.palm(data.caster, data.spell, windUp, { scale = 1.1 })
end

-- ===== release =====

function Thunderbolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Primary, 5, 2)
	Shock.spark(origin, 1.8, 2)
	-- a thin gold crescent along the throw (upright, bulging toward the target)
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	Kit.slash(CFrame.fromMatrix(origin + dir * 1.5, dir:Cross(side), side, -dir), {
		el = el,
		size = 4.5,
		time = 0.15,
		hold = 0.15,
		sweep = -0.7,
	})
	Mesh.play("RingThin", { -- a razor ring snapping out round the hand (fades by thinning)
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.2, 0.2, 2.2),
		time = 0.14,
		hold = 0,
		color = ARC,
		alpha = { 0, 1 },
	})
	Kit.sparks(origin, 16, { color = ARC, dir = dir, spread = 22, speed = { 45, 80 }, life = { 0.08, 0.2 }, lod = lod })
	for _ = 1, 3 do -- current spitting off the hand as it lets go
		local out = (dir * 0.3 + Shock.randomUnit()).Unit
		Shock.fork(origin, origin + out * (1 + math.random()), 0.14, WHITE, 0, 0.07)
	end
	if lod > 0.3 then
		Kit.flipBurst(origin, "SmokeRoll", 2, {
			Color = ColorSequence.new(el.Dark),
			LightEmission = 0,
			LightInfluence = 0.5,
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		}, { lod = lod })
	end
	Common.sound("ZapCharge", origin)
	Common.sound("BoltCast", origin)
end

-- ===== flight =====

function Thunderbolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = Common.part({ -- the white-hot tip; the channel does the rest
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.45,
		CFrame = CFrame.lookAt(origin, origin + dir),
		Color = WHITE,
		Material = Enum.Material.Neon,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- tight blue-white sheath
		Texture = Common.Tex.Glow,
		Color = Common.seq(WHITE, ARC),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 1.8 }, { 1, 1.1 } }),
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.05, 0.08),
		Rate = 50,
		LockedToPart = true,
	})
	Common.emitter(att, { -- fine sparks shed along the path, falling
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Color = Common.seq(WHITE, ARC, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.13 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 12),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -30, 0),
		Drag = 3,
		Lifetime = NumberRange.new(0.15, 0.35),
		Rate = 60 * lod,
	})
	-- a hard thin streak: white-hot to blue-white, needle-thin tail
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.18, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.18, 0)
	a1.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.09
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.Brightness = 2
	trail.Color = Common.seq(WHITE, ARC)
	trail.Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	trail.Parent = core
	local light = if lod > 0.3 then Common.light(core, ARC, 9, 1) else nil
	live[core] = { from = origin, last = origin, nextDraw = 0, nextFork = 0, light = light, el = el }
	return core
end

-- the stretch a -> b it just crossed glows on as a JAGGED afterimage (a thin white-hot zig-zag inside a soft,
-- see-through blue-white glow along the same corners) that fades and thins over `life` seconds
local function afterglow(a: Vector3, b: Vector3, life: number)
	local n = math.clamp(math.floor((b - a).Magnitude / 2), 2, 5)
	local pts = Shock.kinks(a, b, n, 0.3)
	Shock.glowPath(pts, 0.12, life * 0.6, WHITE, 0.3)
	Shock.glowPath(pts, 0.7, life, ARC, 0.82)
end

function Thunderbolt.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core: BasePart = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local s = live[core]
	if not s then
		return
	end
	local el = s.el
	s.nextDraw -= dt
	s.nextFork -= dt
	if s.nextDraw <= 0 then
		-- the channel behind the tip, a new shape every 2 frames (it writhes and flickers)
		s.nextDraw = 0.035
		local back = math.min(HEAD, (pos - s.from).Magnitude)
		Shock.bolt(pos - dir * back, pos, 0.5 + math.random() * 0.15, 0.12)
		-- the afterimage: the stretch it just crossed stays as a glowing trail (white rod in a blue-white one)
		-- that fades and thins over 0.4 s, so the whole path reads at 25 studs
		local crossed = (pos - s.last).Magnitude
		if crossed > 0.5 then
			afterglow(s.last, pos, 0.4)
		end
		s.last = pos
		if s.light then
			s.light.Brightness = 0.7 + math.random() * 0.6
			s.light.Color = if math.random() < 0.35 then el.Primary else ARC
		end
	end
	if s.nextFork <= 0 then
		-- short forks snapping off the channel's sides
		s.nextFork = 0.05
		local at = pos - dir * (math.random() * HEAD * 0.8)
		local out = (dir * -0.4 + Vector3.new(math.random() - 0.5, math.random() - 0.6, math.random() - 0.5).Unit).Unit
		Shock.fork(at, at + out * (1.2 + math.random() * 2), 0.13, WHITE, 0.1, 0.07)
	end
end

function Thunderbolt.stop(entry, _data)
	local core: BasePart = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") or c:IsA("ParticleEmitter") then
			c.Enabled = false
		end
	end
	live[core] = nil
	Common.cleanup(core, 0.6)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Shock.hit(data.victim, el, { time = 0.4 })
	end
end

-- the server's BoltEnd arrived after this computer already drew the impact: add the hit overlay now
function Thunderbolt.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

-- the discharge running into the ground: flat forks racing out over the floor, each a short chain
local function groundForks(point: Vector3, normal: Vector3, n: number)
	local cf = Mesh.up(point, normal)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.6
		local out = (cf.RightVector * math.cos(a) + cf.LookVector * math.sin(a)).Unit
		local len = 2.5 + math.random() * 3
		task.delay(math.random() * 0.06, function()
			local p0 = point + normal * 0.15
			local p1 = p0 + out * len * 0.55 + out:Cross(normal) * (math.random() - 0.5) * 1.2
			local p2 = p0 + out * len
			Shock.bolt(p0, p1, 0.35, 0.14, true)
			Shock.bolt(p1, p2, 0.25, 0.12, true)
		end)
	end
end

function Thunderbolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	if data.fizzle then -- spent at the end of its range: it frays into crackles and is gone
		Kit.starFlash(point, ARC, 2.5, 2, { pop = false })
		for _ = 1, 4 do
			Shock.fork(point, point + Shock.randomUnit() * (1 + math.random() * 2), 0.14, WHITE, 0.1, 0.08)
		end
		return
	end
	local dir: Vector3 = (entry and entry.dir) or -normal
	local hitAt = point + normal * 0.4

	-- 1. the strike: peak in 1-2 frames
	Kit.starFlash(hitAt, el.Primary, 9, 3)
	Shock.spark(hitAt, 4, 3)
	-- the channel stays: palm -> hit point re-striking for 0.35 s inside a glow sheath, then an afterglow
	-- (playtest: the strike showed for 1-2 frames and read as nothing at 25 studs)
	local from: Vector3 = (entry and entry.origin) or (point - dir * 20)
	local caster = data.caster
	Shock.channel(from, point, {
		width = 0.8,
		time = 0.35,
		sheath = 1.4,
		afterglow = 0.35,
		seg = 7,
		jit = 0.1,
		ends = function()
			return (caster and Common.castPoint(caster, data.spell)) or from, point
		end,
	})
	Kit.floorLight(point, el.Light, 11, 1.8, 0.35, { budget = budget })
	Shock.ring(point + normal * 0.1, normal, 0.8, 5.5, 0.26, { dark = el.Dark })
	overlay(entry, data, el)
	-- 2. hand-off: splash (35 ms), gold streak sparks (60 ms), ground forks
	task.delay(0.035, function()
		Shock.splash(hitAt, 5, budget)
	end)
	task.delay(0.06, function()
		Kit.sparks(hitAt, 36, {
			el = el,
			dir = normal,
			spread = 75,
			speed = { 40, 85 },
			life = { 0.16, 0.42 },
			gravity = 65,
			budget = budget,
		})
	end)
	if not data.victim and normal.Y > 0.5 then
		groundForks(point, normal, if budget.lod >= 1 then 6 else 3)
		-- 3. leftovers: the burn, a few stones
		Shock.burn(point, normal, 5, el, { cool = 1.6, cracks = true, life = 4.5 })
		local look = Ground.find(point, normal, 3)
		if look then
			Mesh.throwRocks(look.position, look.normal, 1.5, look, math.max(2, math.floor(4 * budget.lod)), 0.7)
		end
	end
	-- the dark neighbour: storm-dark smoke rising off the spot
	task.delay(0.08, function()
		if budget.lod >= 0.5 then
			Kit.flipBurst(hitAt, "SmokeRoll", 4, {
				Color = Common.seq(el.Dark, Color3.fromRGB(70, 68, 76)),
				LightEmission = 0,
				LightInfluence = 0.5,
				EmissionDirection = Enum.NormalId.Top,
				Size = Common.nseq({ { 0, 1.4 }, { 1, 4 } }),
				Speed = NumberRange.new(2, 5),
				Acceleration = Vector3.new(0, 3, 0),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.1),
			}, { budget = budget })
		end
	end)
	-- 4. the tail: crackles flickering over the spot, less and less often, and embers drifting up
	task.delay(0.25, function()
		Kit.flipBurst(hitAt, "EmberSpecks", 10, {
			Color = Common.seq(el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
			Speed = NumberRange.new(3, 8),
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.7, 1.3),
		}, { budget = budget })
	end)
	local t0 = os.clock()
	local nextCrackle = 0.2
	Shock.animate(function(now: number)
		local t = now - t0
		if t > 0.9 then
			return false
		end
		if t >= nextCrackle then
			nextCrackle = t + 0.06 + t * 0.12
			local q = point + normal * 0.2
			local out = Shock.randomUnit()
			out = (out - normal * out:Dot(normal))
			if out.Magnitude > 1e-3 then
				Shock.fork(q, q + out.Unit * (1.2 + math.random() * 1.8), 0.22, WHITE, 0.05, 0.07, true)
			end
		end
		return true
	end)
	Common.sound("ZapStrike", point)
	Common.shake(0.3, 0.16, point, 40)
end

return Thunderbolt
