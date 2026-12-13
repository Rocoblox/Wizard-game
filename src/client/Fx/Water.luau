-- The Water element's shared look (Phase C, Docs/VfxReference/PHASE_C_BRIEF.md): what every water spell is built
-- from, so they all read as the same real water. Also the entry point for Splash (the "Push" form with
-- Look = "Splash" is drawn by this module: init.luau's pushLook), which lives in Fx/Splash.luau.
--
-- Real water reads through its SHAPE and MOTION, not through glow:
--   * solid glossy water meshes (Water.body): a deep-blue glass rim, a clear bright-blue glass body and a white
--     foam core inside it (Neon, faint: the white core of look rule 1, so it still reads in a dark arena)
--   * splash and spray flipbooks (WaterSplash: a real side-on splash, full size on frame one), mist (FrostMist
--     tinted white-blue), droplets that fall with gravity (WaterDrops sprites + thin streak drops)
--   * leftovers: a glassy puddle and a dark wet patch on the ground, foam rings dissolving
--   * a short white glint (Kit.starFlash) on spawns and hits, a small shadowless floor light, the hit overlay
-- Meshes (Tools/VfxMeshes/vfxkit_c_water.py): WaterCrown, WaterCrest, WaveRing, WaterRope, FoamRing, Puddle,
-- Droplet, WaterFan. Textures (Tools/VfxTextures/make_water.py): WaterSplash, WaterDrops.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Water = {}

Water.EL = Common.Config.Spells.Elements.Water
-- WaterCrest's lip curls toward the part's LookVector (checked with an EditableMesh read, 2026-12-10). If a
-- playtest shows it curling backwards, turn it here (CFrame.Angles(0, math.pi, 0)).
Water.CREST_TURN = CFrame.identity

-- The water palette from the element colours (look rule 1: white foam core, bright water, deep blue edge).
function Water.colors(el)
	return {
		foam = el.Core, -- white water / foam
		water = el.Secondary:Lerp(el.Primary, 0.25), -- the clear body
		deep = el.Primary:Lerp(el.Dark, 0.3), -- the edges and thick parts
		wet = el.Dark:Lerp(Color3.fromRGB(20, 26, 34), 0.45), -- soaked ground
		mist = el.Core:Lerp(el.Secondary, 0.35),
	}
end

local function with(o, changes)
	local c = table.clone(o)
	for k, v in pairs(changes) do
		c[k] = v
	end
	return c
end

local function scaled(o, f: number)
	local s = o.scale or 1
	return if typeof(s) == "Vector3" then s * f else s * f
end

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- ===== solid water =====

-- A glossy water mesh: deep-blue glass rim, clear blue glass body, white foam core inside (Mesh.play options; all
-- three layers move together). o.foam = false: no foam core (a calm sheet). Returns the body part.
function Water.body(name: string, o, el): MeshPart?
	local c = Water.colors(el)
	local a = o.alpha or { 0, 1 }
	Mesh.play(
		name,
		with(o, {
			material = Enum.Material.Glass,
			color = o.deep or c.deep,
			scale = scaled(o, 1.05),
			alpha = { math.max(a[1], 0.42), 1 },
			reflect = 0.25,
			dark = false,
		})
	)
	local body = Mesh.play(
		name,
		with(o, {
			material = Enum.Material.Glass,
			color = o.color or c.water,
			alpha = { math.max(a[1], 0.18), a[2] },
			reflect = 0.55,
			dark = false,
		})
	)
	if o.foam ~= false then
		Mesh.play(
			name,
			with(o, {
				material = Enum.Material.Neon,
				color = c.foam,
				scale = scaled(o, 0.9),
				alpha = { math.max(a[1], o.foamAlpha or 0.5), 1 },
				dark = false,
			})
		)
	end
	return body
end

-- ===== particles =====

-- The splash flipbook (WaterSplash; falls back to the old SprayBurst). Emitted upward from `at` (Front of an
-- Attachment's frame if you pass one with props.EmissionDirection = Front). The image's origin is low in the
-- frame: place `at` about a third of the size above the surface.
function Water.splash(at: any, count: number, el, props, budget)
	local c = Water.colors(el)
	return Kit.flipBurst(
		at,
		"WaterSplash",
		count,
		merge({
			Color = ColorSequence.new(c.foam, c.foam:Lerp(el.Secondary, 0.5)),
			LightEmission = 0.2,
			LightInfluence = 0.55,
			Size = Common.nseq({ { 0, 3 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 0 }, { 0.75, 0.15 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.55, 0.7),
			Speed = NumberRange.new(0, 1),
			SpreadAngle = Vector2.new(8, 8),
			EmissionDirection = Enum.NormalId.Top,
			Rotation = NumberRange.new(-10, 10),
			RotSpeed = NumberRange.new(0),
			ZOffset = 0.3,
		}, props),
		{ budget = budget }
	)
end

-- Droplets that fall with gravity: round drops (WaterDrops sprites) and thin streaks, white to bright blue.
function Water.drops(at: any, count: number, el, props, budget)
	local n = math.max(math.floor(count * 0.5), 1)
	local base = merge({
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.24 }, { 1, 0.16 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		Speed = NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -70, 0),
		Drag = 0.6,
		Lifetime = NumberRange.new(0.5, 0.85),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(0),
	}, props)
	local p = Kit.flip("WaterDrops", base)
	if not Kit.hasFlip("WaterDrops") then -- the fallback (Specs) is one dot: no flipbook grid
		p.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		p.FlipbookMode = nil
	end
	-- Kit.flip sets its own defaults first: put the caller's / our values back on top
	merge(p, base)
	Kit.flipBurst(at, "WaterDrops", n, p, { budget = budget })
	-- streaks: thin falling lines (velocity-parallel, so no random rotation)
	local streak = merge({
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.35,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.09 }, { 1, 0.05 } }),
		Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } }),
		Speed = base.Speed,
		SpreadAngle = base.SpreadAngle,
		EmissionDirection = base.EmissionDirection,
		Acceleration = base.Acceleration,
		Drag = base.Drag,
		Lifetime = base.Lifetime,
	}, nil)
	local m = if budget then budget:take("particles", count - n) else count - n
	if m > 0 then
		local life = (streak.Lifetime :: NumberRange).Max
		if typeof(at) == "Vector3" then
			local _, att = Common.anchor(CFrame.new(at), life + 0.3)
			Common.burst(att, m, streak)
		else
			Common.burst(at, m, streak)
		end
	end
end

-- Fine mist (FrostMist tinted white-blue, mostly lit so it stays soft).
function Water.mist(at: any, count: number, el, props, budget)
	local c = Water.colors(el)
	return Kit.flipBurst(
		at,
		"FrostMist",
		count,
		merge({
			Color = ColorSequence.new(c.mist),
			LightEmission = 0.1,
			LightInfluence = 0.7,
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 0.6, 0.75 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			Drag = 2,
			Lifetime = NumberRange.new(0.9, 1.3),
		}, props),
		{ budget = budget }
	)
end

-- ===== shapes =====

-- A splash crown bursting up off a surface: the glossy WaterCrown flaring open and sinking, drops flying off
-- its fingers. size = studs across at its widest.
function Water.crown(pos: Vector3, normal: Vector3, size: number, el, opts)
	local o = opts or {}
	local s = size / 2.4
	local t = o.time or 0.5
	local name = if Mesh.has("WaterCrown") then "WaterCrown" else "SplashCrown"
	Water.body(name, {
		cf = Mesh.up(pos + normal * (s * 0.7), normal),
		scale = Vector3.new(s * 0.75, s * (o.tall or 1), s * 0.75),
		grow = Vector3.new(1.45, o.rise or 1.25, 1.45),
		time = t,
		hold = 0.35,
		alpha = { o.alpha or 0, 1 },
		vel = -normal * s * 0.6, -- it sinks back as it opens
	}, el)
end

-- A ring of foam spreading over the ground and dissolving (thins as it goes: look rule 3).
function Water.foamRing(pos: Vector3, normal: Vector3, r0: number, r1: number, time: number, el, alpha: number?)
	local name = if Mesh.has("FoamRing") then "FoamRing" else "ThinRing"
	Mesh.play(name, {
		cf = Mesh.up(pos + normal * 0.06, normal),
		scale = Vector3.new(r0, 1.4, r0),
		grow = Vector3.new(r1 / r0, 0.25, r1 / r0),
		time = time,
		hold = 0.1,
		color = el.Core,
		material = Enum.Material.SmoothPlastic,
		alpha = { alpha or 0.15, 1 },
	})
end

-- The ground soaked dark (Ground.scorch tinted wet, see-through so the floor only looks darker).
function Water.wetGround(pos: Vector3, normal: Vector3, size: number, life: number, el)
	local plate = Ground.scorch(pos, normal, size, life, 0.5)
	local d = plate and plate:FindFirstChildOfClass("Decal")
	if d then
		d.Color3 = Water.colors(el).wet
	end
	return plate
end

-- A wet sheen: no dark decal, only a faint glossy film on the floor (an irregular Puddle outline, light water
-- colour, very see-through and reflective) that fades away. For trails and small marks where a dark patch would
-- read as a hole.
function Water.sheen(pos: Vector3, normal: Vector3, size: number, life: number, el)
	local c = Water.colors(el)
	local s = size / 2.1
	local turn = math.random() * math.pi * 2
	if Mesh.has("Puddle") then
		return Mesh.play("Puddle", {
			cf = Mesh.up(pos + normal * 0.03, normal, turn),
			scale = Vector3.new(s, 0.6, s),
			time = life,
			hold = 0.6,
			color = c.water:Lerp(c.foam, 0.35),
			material = Enum.Material.Glass,
			reflect = 0.6,
			alpha = { 0.78, 1 },
		})
	end
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, size, size),
		CFrame = Mesh.up(pos + normal * 0.03, normal, turn) * CFrame.Angles(0, 0, math.pi / 2),
		Color = c.water:Lerp(c.foam, 0.35),
		Material = Enum.Material.Glass,
		Reflectance = 0.6,
		Transparency = 0.8,
	})
	task.delay(life * 0.6, function()
		Common.tween(disc, life * 0.4, { Transparency = 1 })
	end)
	Common.cleanup(disc, life + 0.1)
	return disc
end

-- A puddle left behind: a glassy, reflective film on a dark wet patch; it shrinks and soaks away.
function Water.puddle(pos: Vector3, normal: Vector3, size: number, el, life: number?)
	local l = life or 3
	Water.wetGround(pos, normal, size * 1.35, l + 0.5, el)
	if not Mesh.has("Puddle") then
		return
	end
	local c = Water.colors(el)
	local s = size / 2
	Mesh.play("Puddle", {
		cf = Mesh.up(pos + normal * 0.03, normal),
		scale = Vector3.new(s * 0.7, 1, s * 0.7),
		grow = Vector3.new(1.45, 0.6, 1.45),
		growEase = "out",
		time = l,
		hold = 0.55,
		color = c.deep:Lerp(c.wet, 0.35),
		material = Enum.Material.Glass,
		reflect = 0.65,
		alpha = { 0.3, 1 },
	})
end

-- A few real drops (Droplet mesh, pointed against their flight) thrown out with gravity.
function Water.dropMeshes(pos: Vector3, n: number, el, dir: Vector3?, speed: number?, size: number?)
	if not Mesh.has("Droplet") then
		return
	end
	local c = Water.colors(el)
	for _ = 1, n do
		local rnd = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
		local v = ((dir or Vector3.yAxis) + rnd * 1.4).Unit * (speed or 22) * (0.6 + math.random() * 0.6)
		local s = (size or 0.22) * (0.6 + math.random() * 0.7)
		Mesh.play("Droplet", {
			cf = Mesh.along(pos, -v),
			scale = Vector3.new(s, s * 1.25, s),
			vel = v,
			gravity = 80,
			time = 0.45 + math.random() * 0.3,
			hold = 0.7,
			color = c.water:Lerp(c.foam, 0.4),
			material = Enum.Material.Glass,
			reflect = 0.5,
			alpha = { 0.1, 1 },
		})
	end
end

-- The white glint on spawns and hits (2-3 frames, then cut).
function Water.glint(at: any, el, size: number, frames: number?)
	Kit.starFlash(at, el.Secondary, size, frames or 2, { core = el.Core })
end

-- ===== bodies =====

-- The struck body flashes water blue (Kit.hitOverlay). Never the caster.
function Water.overlay(victim: Model?, el, time: number?)
	if victim then
		Kit.hitOverlay(victim, el.Secondary, time)
	end
end

-- Every body within `radius` of `point` (not `except`), e.g. for area hits whose message has no victim list.
function Water.bodiesNear(point: Vector3, radius: number, except: Instance?): { Model }
	local out = {}
	for _, body in ipairs(Targets.all()) do
		if body ~= except then
			local r = Targets.root(body)
			if r and (r.Position - point).Magnitude <= radius then
				table.insert(out, body)
			end
		end
	end
	return out
end

function Water.overlayNear(point: Vector3, radius: number, el, except: Instance?)
	for _, body in ipairs(Water.bodiesNear(point, radius, except)) do
		Water.overlay(body, el)
	end
end

-- ===== the charge: water gathering at the Source =====

-- Where an open right palm holds a ball of radius r (R15: the palm faces the hand's -X); nil without an R15 hand.
function Water.palm(char: Model, r: number): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local out = (-cf.RightVector + Vector3.yAxis * 0.6).Unit
		return cf.Position - cf.UpVector * 0.15 + out * (hand.Size.X * 0.5 + r)
	end
	return nil
end

-- A ball of water forming at the Source over the charge (Charge.luau OWN handle: { stop(cancelled) }): a glass skin
-- over a white churning heart with a deep-blue rim, a thin foam ring spinning round it, spray streaks sucked in,
-- drips falling off, drops leaping up off the floor (opts.leap), the ground going wet under the feet (opts.wet).
-- opts: point(char) -> Vector3? (default the spell's cast point), r0 / r1 (ball diameter at start / end),
-- leap, wet (studs, 0 = none), skin / heart (transparency), sound.
function Water.orb(data, windUp: number, opts)
	local o = opts or {}
	local at = o.point or function(ch: Model): Vector3?
		return Common.castPoint(ch, data.spell)
	end
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p0 = at(char)
	if not root or not p0 then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char, nil))
	local c = Water.colors(el)
	local t0 = os.clock()

	-- the ball of water between the palms: a glass skin over a white churning heart
	local ball = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.2,
		CFrame = CFrame.new(p0),
		Color = c.water,
		Material = Enum.Material.Glass,
		Transparency = o.skin or 0.25,
		Reflectance = 0.5,
	})
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.12,
		CFrame = CFrame.new(p0),
		Color = c.foam,
		Transparency = o.heart or 0.35,
		Parent = ball,
	})
	local rim = Common.part({ -- the deep-blue edge (dark neighbour)
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.24,
		CFrame = CFrame.new(p0),
		Color = c.deep,
		Material = Enum.Material.Glass,
		Transparency = 0.55,
		Parent = ball,
	})
	local att = Instance.new("Attachment")
	att.Parent = ball
	-- a thin ring of water spinning round the hands
	local ring = Mesh.play(if Mesh.has("FoamRing") then "FoamRing" else "ThinRing", {
		follow = function(): CFrame?
			if not ball.Parent then
				return nil
			end
			local t = os.clock() - t0
			return ball.CFrame * CFrame.Angles(0.5, t * 11, 0.3)
		end,
		scale = Vector3.new(0.25, 1.5, 0.25),
		grow = Vector3.new(3.4, 1, 3.4),
		time = windUp + 0.2,
		hold = 0.9,
		color = c.foam,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.35, 0.35 },
	})

	-- drops and streaks leaping up off the floor into the hands
	local feet = Ground.find(root.Position, Vector3.yAxis, 6)
	local floorPos = if feet then feet.position else root.Position - Vector3.new(0, 3, 0)
	local pad = Common.part({
		Size = Vector3.new(4.5, 4.5, 0.2),
		CFrame = CFrame.lookAt(floorPos + Vector3.yAxis * 0.2, floorPos + Vector3.yAxis * 2),
		Transparency = 1,
	})
	Common.cleanup(pad, windUp + 1)
	local leap = Common.emitter(pad, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.2 }, { 1, 1.6 } }),
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.35,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.05 } }),
		Rate = if o.leap == false then 0 else 90 * lod,
		Speed = NumberRange.new(9, 14),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(0, -10, 0),
		Lifetime = NumberRange.new(0.2, 0.3),
	})
	-- spray sucked into the ball
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 2 } }),
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.4,
		LightInfluence = 0.4,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.04 } }),
		Rate = 60 * lod,
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	-- drips falling off the ball
	local drip = Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.2,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.1 } }),
		Rate = 20 * lod,
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.35, 0.5),
	})
	if feet and (o.wet or 5) > 0 then
		Water.wetGround(feet.position, feet.normal, o.wet or 5, windUp + 2.5, el)
	end
	Water.glint(p0, el, 1.4, 2)
	Common.sound(o.sound or "SplashCast", ball)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		local p = at(char)
		if not p or not char.Parent then
			return
		end
		local t = os.clock() - t0
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = (o.r0 or 0.25) + ((o.r1 or 1.1) - (o.r0 or 0.25)) * e
		local wob = Vector3.new(1 + math.sin(t * 23) * 0.08, 1 + math.sin(t * 19 + 1) * 0.08, 1)
		local cf = CFrame.new(p) * CFrame.Angles(t * 7, t * 5, 0)
		ball.CFrame = cf
		ball.Size = Vector3.one * r * wob
		heart.CFrame = cf
		heart.Size = Vector3.one * r * 0.62 * wob
		rim.CFrame = cf
		rim.Size = Vector3.one * r * 1.08 * wob
	end)

	local handle = {}
	local done = false
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		leap.Enabled = false
		pull.Enabled = false
		drip.Enabled = false
		pull:Clear()
		local p = ball.Position
		local r = ball.Size.X
		ball.Transparency = 1
		heart.Transparency = 1
		rim.Transparency = 1
		if ring then
			ring:Destroy()
		end
		Common.cleanup(ball, 0.8)
		if cancelled then
			-- the water collapses out of the hands and splashes down at the feet
			Water.drops(p, 20, el, { Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) })
			local g = Ground.find(p, Vector3.yAxis, 8)
			if g then
				task.delay(0.18, function()
					Water.splash(g.position + g.normal * (r * 0.8), 1, el, {
						Size = NumberSequence.new(r * 2.4),
						Lifetime = NumberRange.new(0.5),
					})
					Water.puddle(g.position, g.normal, 3, el, 2)
				end)
			end
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== Splash (Push form, Look = "Splash"): drawn by Fx/Splash.luau =====

function Water.cast(data)
	return require(script.Parent.Splash).cast(data)
end

function Water.hit(point: Vector3, el)
	return require(script.Parent.Splash).hit(point, el)
end

return Water
