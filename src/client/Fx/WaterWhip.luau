-- Water Whip look (Water + Bolt, Look "Hook", Source "RightHand"; Phase C reel bar). Pulls the struck body in.
--
-- In plain words, phase by phase:
--   charge   (0.25 s, pose: both arms swept low to the left, body wound round) water coils out of the open palm:
--            a small glossy ball churning in the hand, spray streaks drawn in, drips falling.
--   release  (a long flowing sweep across) a white glint and a thin foam ring at the hand, a burst of drops.
--   flight   a twisted rope of real water flies out in long rolling waves: glossy WaterRope pieces laid end to
--            end (deep-blue rim, clear body, white foam core inside; thicker toward the end), a heavy glossy drop
--            of water at its head with a thin white streak behind it, drops shaken off along it falling with
--            gravity, spray peeling off the head.
--   hit      the head slaps on: a 2-frame glint, a glossy fan of water bursting off, the splash flipbook, streak
--            drops, the struck body flashing water blue; the rope holds on while the body is dragged in, then
--            whips back into the hand, dropping water as it goes and leaving a wet trail and a puddle.
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / impact / late (Fx/Bolt.luau Own;
-- movement from Fx/HookRig.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)

local WaterWhip = {}

local N = 12 -- rope segments
type Seg = { body: BasePart?, foam: BasePart?, rim: BasePart? }
local ropes: { [BasePart]: { segs: { Seg }, points: { BasePart } } } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge =====

function WaterWhip.charge(data, windUp: number)
	return Water.orb(data, windUp, {
		point = function(char: Model): Vector3?
			return Water.palm(char, 0.3) or Common.castPoint(char, data.spell)
		end,
		r0 = 0.15,
		r1 = 0.6,
		leap = false,
		wet = 0,
	})
end

-- ===== release =====

function WaterWhip.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Water.glint(origin, el, 2.6, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(2.4, 0.2, 2.4),
		time = 0.16,
		hold = 0,
		color = el.Core,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.1, 1 },
	})
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Water.drops(att, Kit.budget.count(14, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(35, 35),
		Speed = NumberRange.new(10, 22),
	})
	Common.sound("SplashCast", origin)
end

-- ===== flight =====

local function segPart(color: Color3, material: Enum.Material, alpha: number, reflect: number): BasePart?
	return Mesh.clone("WaterRope", {
		Color = color,
		Material = material,
		Transparency = alpha,
		Reflectance = reflect,
	})
end

function WaterWhip.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local c = Water.colors(el)
	local head =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	-- the heavy drop of water at the head
	Water.body(if Mesh.has("Droplet") then "Droplet" else "Blob", {
		follow = function(): CFrame?
			if not head.Parent then
				return nil
			end
			return Mesh.along(head.Position, -head.CFrame.LookVector, os.clock() * 9)
		end,
		scale = Vector3.new(1.5, 1.8, 1.5),
		time = 10,
		hold = 1,
		alpha = { 0, 0 },
		foamAlpha = 0.25,
	}, el)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.5, 0)
	a0.Parent = head
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.5, 0)
	a1.Parent = head
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.18
	tr.FaceCamera = true
	tr.LightEmission = 0.8
	tr.LightInfluence = 0.3
	tr.Color = Common.seq(c.foam, el.Secondary)
	tr.Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } })
	tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	tr.Parent = head
	local ha = Instance.new("Attachment")
	ha.Parent = head
	Common.emitter( -- spray peeling off the head
		ha,
		Kit.flip("FrostMist", {
			Color = ColorSequence.new(c.mist),
			LightEmission = 0.1,
			LightInfluence = 0.7,
			Rate = if lod > 0.3 then 14 else 0,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)

	-- the rope: N glossy pieces (rim, body, foam core), and invisible points that carry the falling drops
	local segs: { Seg } = {}
	local points: { BasePart } = {}
	local useMesh = Mesh.has("WaterRope")
	for i = 1, N do
		local seg: Seg = {}
		if useMesh then
			-- (fix 2026-12-10: thicker and brighter so it reads at ~25 studs)
			seg.rim = segPart(c.deep:Lerp(c.water, 0.4), Enum.Material.Glass, 0.45, 0.3)
			seg.body = segPart(c.water:Lerp(c.foam, 0.2), Enum.Material.Glass, 0.12, 0.5)
			seg.foam = segPart(c.foam, Enum.Material.Neon, 0.3, 0)
		else
			seg.body = Common.part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.one * 0.4,
				Color = c.water,
				Material = Enum.Material.Glass,
				Transparency = 0.3,
				Reflectance = 0.5,
			})
		end
		segs[i] = seg
		if i % 3 == 0 then
			local p = Common.part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(origin), Transparency = 1 })
			local a = Instance.new("Attachment")
			a.Parent = p
			Common.emitter(a, { -- drops shaken off along the rope, falling
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 2.2 }, { 1, 1.6 } }),
				Color = Common.seq(c.foam, el.Secondary),
				LightEmission = 0.35,
				LightInfluence = 0.5,
				Size = Common.nseq({ { 0, 0.09 }, { 1, 0.05 } }),
				Speed = NumberRange.new(0.5, 3),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -60, 0),
				Lifetime = NumberRange.new(0.35, 0.55),
				Rate = 22 * lod,
			})
			table.insert(points, p)
		end
	end
	ropes[head] = { segs = segs, points = points }
	return head
end

local function lay(seg: Seg, a: Vector3, b: Vector3, width: number, roll: number)
	local len = (b - a).Magnitude
	if len < 0.01 then
		return
	end
	local cf = Mesh.along((a + b) / 2, b - a, roll)
	-- pieces overlap a little so the rope reads as one twisted body
	if seg.rim then
		seg.rim.Size = Vector3.new(width * 1.12, len * 1.12, width * 1.12)
		seg.rim.CFrame = cf
	end
	if seg.body then
		seg.body.Size = if seg.rim then Vector3.new(width, len * 1.1, width) else Vector3.new(len * 1.05, width, width)
		seg.body.CFrame = if seg.rim then cf else CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
	end
	if seg.foam then
		seg.foam.Size = Vector3.new(width * 0.6, len * 1.08, width * 0.6)
		seg.foam.CFrame = cf
	end
end

local function draw(entry, pos: Vector3, facing: Vector3, dt: number)
	local head = entry.core
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	local rope = ropes[head]
	if not rope then
		return
	end
	entry.phase = (entry.phase or 0) + dt * 9 -- slow rolling waves
	local tip = HookRig.tip(entry)
	local amp = math.min((pos - tip).Magnitude * 0.09, 1.8)
	local pts = HookRig.rope(tip, pos, N, amp, 2.4, entry.phase, 0.2)
	for i, seg in ipairs(rope.segs) do
		local w = 0.75 + (i / N) * 0.55 -- thicker toward the head
		lay(seg, pts[i], pts[i + 1], w, entry.phase * 0.7 + i * 0.4)
	end
	for j, p in ipairs(rope.points) do
		p.CFrame = CFrame.new(pts[math.min(j * 3 + 1, #pts)])
	end
end

function WaterWhip.step(entry, pos: Vector3, dir: Vector3, dt: number)
	draw(entry, pos, dir, dt)
end

function WaterWhip.stop(entry, data)
	local last = os.clock()
	local el = Common.element(data.spell)
	HookRig.stop(entry, data, function(pos, facing)
		local now = os.clock()
		draw(entry, pos, facing, now - last)
		last = now
	end, function()
		local rope = ropes[entry.core]
		ropes[entry.core] = nil
		if rope then
			-- the water falls out of the rope as it snaps back into the hand
			for i, seg in ipairs(rope.segs) do
				if i % 4 == 0 and seg.body then
					Water.drops(seg.body.Position, 8, el, {
						SpreadAngle = Vector2.new(180, 180),
						Speed = NumberRange.new(1, 4),
					})
				end
				for _, part in pairs(seg) do
					(part :: BasePart):Destroy()
				end
			end
			for _, p in ipairs(rope.points) do
				for _, e in ipairs(p:GetDescendants()) do
					if e:IsA("ParticleEmitter") then
						e.Enabled = false
					end
				end
				Common.cleanup(p, 0.7)
			end
		end
		entry.core:Destroy()
	end)
end

local function overlay(entry, victim: Model?, el)
	if victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Water.overlay(victim, el)
	end
end

function WaterWhip.late(entry, data)
	HookRig.late(entry, data)
	overlay(entry, data.victim, Common.element(data.spell))
end

-- ===== impact =====

function WaterWhip.impact(data, el, entry)
	if data.fizzle then
		Water.drops(data.point, 16, el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(2, 6) })
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 1.5)
	Water.glint(point + normal * 0.4, el, 3.5, 2)
	Water.body(if Mesh.has("WaterFan") then "WaterFan" else "SplashCrown", {
		cf = Mesh.along(point + normal * 0.25, normal, math.random() * 6),
		scale = Vector3.new(0.9, 0.9, 0.9),
		grow = Vector3.new(1.8, 1.8, 1.8),
		time = 0.28,
		hold = 0.25,
		alpha = { 0, 1 },
	}, el)
	Water.splash(att, 1, el, {
		EmissionDirection = Enum.NormalId.Front,
		Size = NumberSequence.new(4),
	}, budget)
	task.delay(0.035, function()
		Water.drops(att, 26, el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(75, 75),
			Speed = NumberRange.new(10, 20),
		}, budget)
	end)
	Kit.floorLight(point, el.Light, 8, 1, 0.3, { budget = budget })
	overlay(entry, data.victim, el)
	local g = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	if g then
		Water.puddle(g.position, g.normal, 2.8, el, 2.6)
	end
	Common.sound("SplashCast", point)
end

return WaterWhip
