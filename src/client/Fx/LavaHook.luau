-- Lava Hook look (Epic wave 1, Earth + Fire + Hook: "grabs a target and pulls them to you, made of Lava"; Strong
-- Burn). Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster; option Molten:
-- the caught body is dragged through a streak of lava that stays and burns, Forms/MoltenTrail.drag; SpellStep fx
-- "LavaHook" step "molten"). Lava's palette and pieces (Fx/Lava.luau, Fx/LavaWall.luau, shared Fx/MoltenKit.luau),
-- its own shape: a claw of cooling black basalt on a rope of molten rock.
--
-- In plain words, phase by phase:
--   charge   (pose "LavaHook": the right arm drawn back low, palm open and turned up, the body coiled) magma wells up
--            in the right palm and is pulled into a hooked claw, its crust red-hot then cooling black; drops fall
--            and hiss, fire licks up off it, a small red floor light grows.
--   release  (the arm whips forward) a hard star, fire and molten drops thrown forward.
--   flight   a black basalt claw (big enough to read on the dark floor), red-hot at its edges, flying claw first
--            with fire streaming off it; behind it a glowing rope of molten rock pays out from the palm, sagging and
--            rippling, black crust lumps riding on it, drops raining off it to the floor.
--   catch    on a body: the claw clamps on with a molten splash (star, crown, chunks, sparks); the body flashes
--            molten orange; the rope drags the body in (it stops in front of the caster) and a streak of lava spreads
--            along the ground behind it (the server's Molten), bubbling and smoking, then cooling black. Then the
--            claw lets go and the rope snaps back into the palm and breaks into drops.
--            On a wall or the floor: a molten splash, and the claw comes back empty.
--   status   Strong Burn on a body is Lava's (Fx/Lava.luau).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, molten
-- (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MoltenKit)

local LavaHook = {}

local HEAD = 2.6 -- the claw's longest side (studs): readable from the showcase camera
local ROPE_THICK = 0.42 -- the molten rope's core thickness
local MAX_SEGS = 16
local SEG_LEN = 3.2
local LUMPS = { 0.22, 0.48, 0.74 } -- crust lumps riding the rope, at these fractions from the palm

-- the claw: HookHead in basalt (or a dark block without the mesh)
local function claw(el): BasePart
	local p = Mesh.clone("HookHead", { Material = Enum.Material.Basalt, Color = MK.RED_HOT })
	if p then
		local s = p.Size
		p.Size = s * (HEAD / math.max(s.X, s.Y, s.Z))
	else
		p = Common.part({
			Size = Vector3.new(1.4, 1.4, HEAD),
			Material = Enum.Material.Basalt,
			Color = MK.RED_HOT,
		})
		p.Material = Enum.Material.Basalt
	end
	p.Parent = Common.Folder
	Common.tween(p, 0.6, { Color = el.Dark:Lerp(MK.RED_HOT, 0.25) })
	return p
end

-- ===== charge =====

function LavaHook.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, 0.35)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local core = MK.glob(p0, 0.1, el, MK.RED_HOT)
	local crust = core:FindFirstChild("Crust") :: BasePart?
	if crust then
		Common.tween(crust, windUp, { Color = el.Dark })
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	local drips = Common.emitter(att, MK.drops(el, { Rate = 8 * lod }))
	local lick = Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 16,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 0.15 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.4,
		})
	)
	local light = Kit.floorLight(p0, el.Light, 8, 1.4, 0.35, { grow = windUp })
	Kit.starFlash(p0, el.Secondary, 1.3, 2, { pop = false, streak = false })
	Common.sound("FlameCast", core)
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local palm = FR.palm(char, data.spell, 0.3)
		if palm then
			-- drawn out into a hooked shape: longer than wide as it grows
			local r = 0.1 + 0.4 * e
			MK.placeGlob(core, CFrame.new(palm + Vector3.new(0, r * 0.7, 0)) * CFrame.Angles(t * 3, t * 1.2, 0), r)
		end
		drips.Rate = (6 + 20 * e) * lod
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		lick.Enabled = false
		local p = core.Position
		MK.dropGlob(core)
		if cancelled then
			Kit.popLight(light, true)
			Common.burst(att, 8, MK.drops(el, { Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) }))
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

function LavaHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.4)
	Kit.starFlash(origin, el.Secondary, 3, 2)
	Kit.flipBurst(att, "FireBurstHD", 3, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(20, 20),
		Speed = NumberRange.new(10, 18),
		Drag = 6,
		Size = Common.nseq({ { 0, 1 }, { 1, 2.4 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.2, 0.35),
		LightEmission = 0.5,
	}, { budget = budget })
	Common.burst(
		att,
		Kit.budget.count(10, budget.lod),
		MK.drops(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(14, 26),
		})
	)
	Common.sound("HookCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight: the claw on its molten rope =====

local ropes: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any

function LavaHook.make(origin: Vector3, dir: Vector3, el, data)
	local head = claw(el)
	head.CFrame = CFrame.lookAt(origin, origin + dir)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local segs = {}
	for i = 1, MAX_SEGS do
		segs[i] = Common.part({ Size = Vector3.new(ROPE_THICK, ROPE_THICK, 1), Color = el.Secondary, Transparency = 1 })
	end
	local lumps = {}
	for i = 1, #LUMPS do
		local c = Mesh.clone("CrustPlate", { Material = Enum.Material.Basalt, Color = el.Dark })
			or Common.part({ Size = Vector3.new(0.7, 0.35, 0.6), Color = el.Dark, Material = Enum.Material.Basalt })
		c.Size = Vector3.new(0.8, 0.45, 0.7) * (0.9 + math.random() * 0.3)
		c.Transparency = 1
		c.Parent = Common.Folder
		lumps[i] = c
	end
	-- a soft glow round the rope: a halo Beam from the palm to the claw
	local a0 = Instance.new("Attachment")
	a0.Parent = segs[1]
	local a1 = Instance.new("Attachment")
	a1.Parent = head
	local halo = Instance.new("Beam")
	halo.Attachment0 = a0
	halo.Attachment1 = a1
	halo.FaceCamera = true
	halo.LightEmission = 0.8
	halo.LightInfluence = 0
	halo.Width0, halo.Width1 = 1.6, 2
	halo.Color = Common.seq(el.Primary)
	halo.Transparency = NumberSequence.new(0.82)
	halo.Texture = Common.Tex.Glow
	halo.TextureMode = Enum.TextureMode.Stretch
	halo.Enabled = false
	halo.Parent = head
	ropes[head] = { segs = segs, lumps = lumps, halo = halo, a0 = a0, lod = lod }
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 30,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 0.3 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Lifetime = NumberRange.new(0.15, 0.25),
			LightEmission = 0.45,
		})
	)
	Common.emitter(
		att,
		MK.drops(el, { Rate = 30 * lod, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180) })
	)
	if lod > 0.3 then
		Common.light(head, el.Light, 9, 1.2)
	end
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	head.CFrame = CFrame.lookAt(pos, pos + facing)
	local r = ropes[head]
	if not r then
		return
	end
	local tip = HookRig.tip(entry)
	local wrist = pos - facing * HEAD * 0.4
	local len = (wrist - tip).Magnitude
	local n = math.clamp(math.ceil(len / SEG_LEN), 1, MAX_SEGS)
	local t = os.clock()
	local pts = HookRig.rope(tip, wrist, n, math.min(len * 0.03, 0.6), 1.5, t * 8, 0.3)
	local sagMax = math.min(len * 0.03, 1.2)
	for i, s in ipairs(r.segs) do
		if i <= n then
			local a = pts[i] - Vector3.new(0, math.sin((i - 1) / n * math.pi) * sagMax, 0)
			local b = pts[i + 1] - Vector3.new(0, math.sin(i / n * math.pi) * sagMax, 0)
			local d = b - a
			if d.Magnitude > 0.05 then
				s.Transparency = 0
				s.Size = Vector3.new(ROPE_THICK, ROPE_THICK, d.Magnitude + ROPE_THICK * 0.6)
				s.CFrame = CFrame.lookAt((a + b) / 2, b)
				-- the molten rope pulses between bright and deep orange along its length
				s.Color = entry.el.Secondary:Lerp(entry.el.Primary, 0.5 + 0.5 * math.sin(t * 10 - i * 0.8))
			end
		else
			s.Transparency = 1
		end
	end
	r.a0.WorldPosition = tip
	r.halo.Enabled = len > 1
	for i, c in ipairs(r.lumps) do
		if n > 1 and len > 4 then
			local f = LUMPS[i] * n
			local j = math.clamp(math.floor(f), 0, n - 1)
			local at = pts[j + 1]:Lerp(pts[j + 2], f - j) - Vector3.new(0, math.sin(LUMPS[i] * math.pi) * sagMax, 0)
			c.Transparency = 0
			c.CFrame = CFrame.new(at) * CFrame.Angles(t * 1.5 + i, i * 2, 0)
		else
			c.Transparency = 1
		end
	end
	-- drops raining off the rope to the floor
	entry.nextDrip = (entry.nextDrip or 0) - 1
	if entry.nextDrip <= 0 and n > 1 and r.lod >= 0.5 then
		entry.nextDrip = 2
		local at = pts[math.random(2, n)]
		local d = Common.part({ Size = Vector3.one * 0.3, Color = entry.el.Secondary, CFrame = CFrame.new(at) })
		Common.tween(
			d,
			0.45,
			{ CFrame = CFrame.new(at - Vector3.new(0, 6, 0)), Color = entry.el.Primary },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		Common.cleanup(d, 0.45)
	end
end

function LavaHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function LavaHook.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local head = entry.core
		local r = ropes[head]
		ropes[head] = nil
		local at = HookRig.tip(entry)
		if r then
			for _, s in ipairs(r.segs) do
				s:Destroy()
			end
			for _, c in ipairs(r.lumps) do
				c:Destroy()
			end
		end
		head:Destroy()
		-- the rope snaps back into the palm and breaks into drops
		local _, att = Common.anchor(CFrame.new(at), 1)
		Common.burst(
			att,
			10,
			MK.drops(entry.el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(2, 7) })
		)
		Kit.starFlash(at, entry.el.Secondary, 1.5, 2, { pop = false, streak = false })
	end)
end

-- ===== the catch =====

function LavaHook.late(entry, data)
	HookRig.late(entry, data)
end

function LavaHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		local _, att = Common.anchor(CFrame.new(point), 1)
		Common.burst(att, 8, MK.drops(el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(4, 10) }))
		return
	end
	MK.splash(point, if data.victim and entry and entry.dir then -entry.dir else normal, 0.9, el, budget)
	Common.sound("HookGrab", point)
	Common.sound("SplashCast", point)
	Common.shake(0.15, 0.15, point, 25)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		LavaHook.hit(point, el, data)
	end
end

-- ===== SpellStep "molten": the streak of lava the dragged body leaves (server Forms/MoltenTrail.drag) =====

function LavaHook.molten(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local budget = Kit.budget.new(a:Lerp(b, 0.5), Kit.isMine(data.caster))
	MK.strip(a, b, data.width or 3, data.time or 2.5, data.grow or 0.4, el, budget)
end

-- ===== a struck body =====

function LavaHook.hit(point: Vector3, el, data)
	MK.hit(point, el, data, 1.2)
end

return LavaHook
