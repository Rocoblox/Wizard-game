-- Mud Hook look (Epic, Earth + Water + Hook: "grabs a target and pulls them to you, made of Mud"; Slow, Soaked).
-- Server: Forms/Bolt.luau (Look Hook, Pull StopAt 6: the victim stops in front of the caster; option Splatter: the
-- catch splashes mud on those right next to the victim, Forms/Splatter.luau). Epic pilot brief
-- (Docs/VfxReference/EPIC_PILOT_BRIEF.md). Mud's palette and rules (Fx/Mud.luau: warm brown wet earth, opaque,
-- heavy, lit by the sun, Enum.Material.Mud, NOTHING glows), its own shape: a heavy hand of mud on a rope of mud.
-- Meshes: MudClaw (a lumpy mud hand with thick fingers) and MudRope (a twisted, dripping rope segment), both from
-- Tools/VfxMeshes/vfxkit_e_pilot1.py (asset 76875178107347); MudClumpA/B, MudPuddle, MudDrip from the Mud kit.
-- Every piece falls back without its mesh.
--
-- In plain words, phase by phase:
--   charge   (pose "MudHook": the right arm drawn low and back, palm open, the body coiled to sling it underarm)
--            clods of mud tear up off the floor and fly into the right palm, where a heavy mud hand forms and
--            swells, fingers flexing; fat drips fall off it and plop on the ground.
--   release  (the arm slings forward and up) a brown spray thrown forward, a clay-coloured 2-frame star, drops.
--   flight   the mud hand flies fingers first, dripping; behind it a thick rope of mud pays out from the palm,
--            sagging and wobbling, shedding drops and fat drips that plop into small puddles under it.
--   catch    on a body: the hand clamps on it with a wet splat: brown spray, clods, a mud splash ring thrown out
--            round the victim (the server's Splatter: those next to them are hit), a puddle at their feet; the body
--            flashes clay. On a wall or the floor: a big splat and a puddle, and the hand comes back empty.
--   pull     the hand holds on while the rope drags the victim in (they stop in front of the caster), the rope
--            shortening and dripping; then it lets go and the rope slaps back into the palm and slumps off it as
--            clods and a puddle.
--   status   Slow here is Mud's heavy slow: the caked legs from Mud.status (ElementFx sends StrongSlow there).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, hit.

local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local Ground = require(script.Parent.Ground)
local FR = require(script.Parent.FireReactions)

local MudHook = {}

-- Mud's palette (the Mud material darkens its colour a lot: these tints are brighter than the brown you see)
local MUD = Color3.fromRGB(150, 104, 60)
local DEEP = Color3.fromRGB(106, 72, 40)
local CLAY = Color3.fromRGB(176, 128, 78)
local SHEEN = Color3.fromRGB(214, 190, 150)
local DRY = Color3.fromRGB(172, 140, 104)
local MUDDY = { Core = CLAY, Secondary = CLAY, Primary = MUD, Light = CLAY, Dark = DEEP }

local ROPE_LEN = 4.28 -- MudRope's length (Y)
local MAX_SEGS = 16
-- Playtest review 2026-12-10: from the showcase camera (~25 studs) the hand and rope were hard to see on the dark
-- floor, so the hand is bigger, the rope thicker, more clods ride and drip off the rope, and the catch splat is
-- heavier. Still opaque mud lit by the sun: nothing glows.
local HAND = 2.8 -- the flying hand's size (longest side, studs; was 1.7)
local ROPE_THICK = 0.95 -- the rope's thickness (studs; was 0.55)
local LUMPS = { 0.18, 0.4, 0.62, 0.84 } -- clods riding the rope, at these fractions from the palm

local function mudMaterial(p: BasePart)
	if not pcall(function()
		p.Material = Enum.Material.Mud
	end) then
		p.Material = Enum.Material.SmoothPlastic
	end
end

local function mudPart(name: string, color: Color3): BasePart
	local p = Mesh.clone(name, { Color = color, Reflectance = 0.06 })
	if not p then
		p = Common.part({ Shape = Enum.PartType.Ball, Color = color, Size = Vector3.one })
	end
	mudMaterial(p)
	return p
end

-- a claw sized so its longest side is `size`
local function claw(size: number): BasePart
	local p = mudPart("MudClaw", MUD:Lerp(DEEP, 0.15))
	local s = p.Size
	p.Size = s * (size / math.max(s.X, s.Y, s.Z))
	return p
end

local function clodPart(size: number): BasePart
	local p = mudPart(if math.random() < 0.5 then "MudClumpA" else "MudClumpB", MUD:Lerp(DEEP, math.random() * 0.35))
	p.Size = p.Size * (size / math.max(p.Size.X, 0.01))
	return p
end

local function drops(at: any, n: number, props, budget)
	local base = {
		Color = Common.seq(CLAY, MUD),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.34 }, { 1, 0.26 } }),
		Acceleration = Vector3.new(0, -90, 0),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	Water.drops(at, n, MUDDY, base, budget)
end

local function spray(at: any, n: number, props, budget)
	local base = {
		Color = ColorSequence.new(CLAY, MUD),
		LightEmission = 0,
		LightInfluence = 1,
		Transparency = Common.nseq({ { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } }),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	Water.splash(at, n, MUDDY, base, budget)
end

-- a mud puddle that lands flat, dries paler and sinks away
local function puddle(pos: Vector3, normal: Vector3, size: number, life: number)
	local p = mudPart("MudPuddle", MUD:Lerp(DEEP, 0.25 + math.random() * 0.2))
	if p:IsA("MeshPart") then
		local k = size / p.Size.X
		p.Size = Vector3.new(p.Size.X * k, math.clamp(p.Size.Y * k, 0.15, 0.4), p.Size.Z * k)
	else
		p.Size = Vector3.new(size, 0.25, size * 0.8)
	end
	p.CFrame = Mesh.up(pos + normal * (p.Size.Y * 0.5 - 0.03), normal, math.random() * 6.28)
	local full = p.Size
	p.Size = full * Vector3.new(0.4, 1, 0.4)
	Common.tween(p, 0.06, { Size = full }, Enum.EasingStyle.Back)
	task.delay(life * 0.4, function()
		if p.Parent then
			Common.tween(p, life * 0.6, { Color = p.Color:Lerp(DRY, 0.4), Reflectance = 0 })
		end
	end)
	task.delay(life, function()
		Kit.fade(p, 0.6, { thin = "Y" })
	end)
end

-- a clod thrown in an arc that splats into a small puddle where it lands
local function throw(from: Vector3, vel: Vector3, size: number)
	local p = clodPart(size)
	p.CFrame = CFrame.new(from) * Mesh.randomTurn()
	local pos, v = from, vel
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder }
	Kit.every(function(dt, t)
		if not p.Parent then
			return false
		end
		v += Vector3.new(0, -80 * dt, 0)
		local hit = workspace:Raycast(pos, v * dt, params)
		if hit or t > 1.4 then
			p:Destroy()
			if hit and hit.Normal.Y > 0.5 then
				puddle(hit.Position, hit.Normal, size * 2.4, 2.2)
			end
			return false
		end
		pos += v * dt
		p.CFrame = CFrame.new(pos) * p.CFrame.Rotation * CFrame.Angles(dt * 6, dt * 4, 0)
		return true
	end)
end

-- the wet slap at the catch: a sheet of mud flattened against what it hit (facing back along the hook's flight),
-- slapped wide in one frame, then sliding down and thinning away
local function splat(pos: Vector3, facing: Vector3, size: number)
	local p = mudPart("MudPuddle", MUD:Lerp(DEEP, 0.2))
	local full = if p:IsA("MeshPart")
		then Vector3.new(size, math.clamp(p.Size.Y * size / p.Size.X, 0.3, 0.6), size * 0.85)
		else Vector3.new(size, 0.4, size * 0.85)
	local n = if facing.Magnitude > 1e-3 then -facing.Unit else Vector3.yAxis
	p.CFrame = Mesh.up(pos - n * 0.2, n, math.random() * 6.28)
	p.Size = full * Vector3.new(0.3, 1, 0.3)
	Common.tween(p, 0.07, { Size = full }, Enum.EasingStyle.Back)
	task.delay(0.18, function()
		if p.Parent then
			Common.tween(
				p,
				0.5,
				{ CFrame = p.CFrame - Vector3.new(0, 1.2, 0) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Kit.fade(p, 0.5, { thin = "Y" })
		end
	end)
end

-- ===== charge: a heavy mud hand forming in the right palm =====

function MudHook.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p0 = Common.castPoint(char, data.spell)
	if not root or not p0 then
		return nil
	end
	local budget = Kit.budget.new(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local hand = claw(0.3)
	local full = hand.Size * (1.25 / 0.3)
	local small = hand.Size
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	if g then
		puddle(g.position, g.normal, 4, windUp + 2.5)
	end
	-- clods torn up off the floor and flung into the palm
	local n = math.max(2, math.floor(5 * budget.lod + 0.5))
	for i = 1, n do
		task.delay(windUp * 0.65 * (i - 1) / n, function()
			if done or not g then
				return
			end
			local a = math.random() * math.pi * 2
			local from = g.position + Vector3.new(math.cos(a), 0.3, math.sin(a)) * (1.5 + math.random() * 1.5)
			local c = clodPart(0.35 + math.random() * 0.2)
			c.CFrame = CFrame.new(from) * Mesh.randomTurn()
			local start = os.clock()
			Kit.every(function()
				if not c.Parent then
					return false
				end
				local k = math.min((os.clock() - start) / 0.22, 1)
				local to = Common.castPoint(char, data.spell) or from
				local arc = Vector3.new(0, math.sin(k * math.pi) * 1.5, 0)
				c.CFrame = CFrame.new(from:Lerp(to, k * k) + arc) * c.CFrame.Rotation
				if k >= 1 then
					c:Destroy()
					return false
				end
				return true
			end)
		end)
	end
	Common.sound("SplashCast", root)
	local nextDrip = 0.1
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local flex = 1 + math.sin(t * 16) * 0.06 * e
		hand.Size = small:Lerp(full, e) * Vector3.new(flex, 1, 1 / flex)
		local look = root.CFrame.LookVector
		-- fingers forward, wrist toward the palm, a slow churning roll
		hand.CFrame = CFrame.lookAt(p + look * hand.Size.Z * 0.25, p + look * 3) * CFrame.Angles(0, 0, t * 2)
		if t >= nextDrip then
			nextDrip = t + 0.16 + math.random() * 0.1
			drops(p, 2, { Speed = NumberRange.new(0, 1) }, budget)
		end
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local at = hand.Position
		if cancelled then
			hand:Destroy()
			spray(at - Vector3.yAxis * 0.4, 1, { Size = NumberSequence.new(2.5) }, budget)
			for _ = 1, 3 do
				throw(at, Vector3.new(math.random() - 0.5, 0.2, math.random() - 0.5) * 12, 0.4)
			end
			Common.sound("CastFizzle", at)
		else
			hand:Destroy() -- the flying hand takes over (make)
		end
	end
	return handle
end

-- ===== release =====

function MudHook.muzzle(origin: Vector3, dir: Vector3, _el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, SHEEN, 2.4, 2, { pop = false, streak = false })
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	spray(att, 2, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(20, 20),
		Speed = NumberRange.new(10, 18),
		Size = Common.nseq({ { 0, 1.4 }, { 1, 2.6 } }),
	}, budget)
	drops(
		origin,
		10,
		{ EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(25, 25), Speed = NumberRange.new(14, 26) },
		budget
	)
	Common.sound("HookCast", origin)
	Common.sound("SplashCast", origin)
end

-- ===== flight: the hand on its rope =====

local ropes: { [BasePart]: { segs: { BasePart }, budget: any } } = setmetatable({}, { __mode = "k" }) :: any

function MudHook.make(origin: Vector3, dir: Vector3, _el, data)
	local hand = claw(HAND)
	hand.CFrame = CFrame.lookAt(origin, origin + dir)
	local segs = {}
	for i = 1, MAX_SEGS do
		local s = mudPart("MudRope", MUD:Lerp(DEEP, 0.1 + (i % 3) * 0.08))
		s.Transparency = 1
		segs[i] = s
	end
	local lumps = {}
	for i = 1, #LUMPS do
		local c = clodPart(0.75 + math.random() * 0.3)
		c.Transparency = 1
		lumps[i] = c
	end
	ropes[hand] = { segs = segs, lumps = lumps, budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil)) }
	local att = Instance.new("Attachment")
	att.Parent = hand
	Common.emitter(att, { -- drops shed off the flying hand (lit by the sun, no glow)
		Texture = Common.Tex.Specs,
		Color = Common.seq(CLAY, MUD),
		LightEmission = 0,
		LightInfluence = 1,
		Rate = 40,
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0.3 } }),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -80, 0),
		Lifetime = NumberRange.new(0.4, 0.6),
	})
	return hand
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local hand = entry.core
	hand.CFrame = CFrame.lookAt(pos, pos + facing)
	local r = ropes[hand]
	if not r then
		return
	end
	local tip = HookRig.tip(entry)
	local wrist = pos - facing * HAND * 0.45
	local len = (wrist - tip).Magnitude
	local n = math.clamp(math.ceil(len / (ROPE_LEN * 0.8)), 1, MAX_SEGS)
	local t = os.clock()
	local pts = HookRig.rope(tip, wrist, n, math.min(len * 0.04, 0.8), 1.5, t * 6, 0.2)
	for i, s in ipairs(r.segs) do
		if i <= n then
			local a, b = pts[i], pts[i + 1]
			local sag = Vector3.new(0, -math.sin((i - 0.5) / n * math.pi) * math.min(len * 0.03, 1.2), 0)
			a += sag
			b += sag
			local d = b - a
			local l = d.Magnitude
			if l > 0.05 then
				s.Transparency = 0
				s.Size = Vector3.new(ROPE_THICK, l * 1.15, ROPE_THICK)
				s.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(-math.pi / 2, i * 1.3, 0)
			end
		else
			s.Transparency = 1
		end
	end
	-- clods riding the rope (lumps of mud stuck on it, bobbing as it wobbles)
	for i, c in ipairs(r.lumps) do
		if n > 1 and len > 4 then
			local f = LUMPS[i] * n
			local j = math.clamp(math.floor(f), 0, n - 1)
			local at = pts[j + 1]:Lerp(pts[j + 2], f - j)
			local sag = -math.sin(LUMPS[i] * math.pi) * math.min(len * 0.03, 1.2)
			c.Transparency = 0
			c.CFrame = CFrame.new(at + Vector3.new(0, sag - 0.1, 0)) * CFrame.Angles(t * 1.5 + i, i * 2, 0)
		else
			c.Transparency = 1
		end
	end
	-- fat drips falling off the rope (more of them, bigger)
	entry.nextDrip = (entry.nextDrip or 0) - 1
	if entry.nextDrip <= 0 and n > 1 and r.budget.lod >= 0.5 then
		entry.nextDrip = 3
		local at = pts[math.random(2, n)]
		local d = clodPart(0.35 + math.random() * 0.15)
		d.CFrame = CFrame.new(at)
		Common.tween(
			d,
			0.5,
			{ CFrame = CFrame.new(at - Vector3.new(0, 6, 0)) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		Common.cleanup(d, 0.5)
	end
end

function MudHook.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function MudHook.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local hand = entry.core
		local r = ropes[hand]
		ropes[hand] = nil
		local at = HookRig.tip(entry)
		if r then
			for _, s in ipairs(r.segs) do
				s:Destroy()
			end
			for _, c in ipairs(r.lumps) do
				c:Destroy()
			end
		end
		hand:Destroy()
		-- the rope slaps back into the palm and slumps off it
		drops(at, 8, { Speed = NumberRange.new(2, 6) })
		for _ = 1, 2 do
			throw(at, Vector3.new(math.random() - 0.5, 0.1, math.random() - 0.5) * 8, 0.35)
		end
	end)
end

-- ===== the catch =====

function MudHook.late(entry, data)
	HookRig.late(entry, data)
end

function MudHook.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		drops(point, 8, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(4, 10) }, budget)
		return
	end
	Kit.starFlash(point, SHEEN, 2.5, 2, { pop = false, streak = false })
	spray(point, 3, { Size = Common.nseq({ { 0, 4 }, { 1, 6.5 } }) }, budget)
	drops(
		point,
		26,
		{ SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(12, 24), Size = NumberSequence.new(0.5) },
		budget
	)
	if entry and entry.core then
		splat(point, entry.core.CFrame.LookVector, if data.victim then 4.5 else 3.5)
	end
	Common.sound("HookGrab", point)
	Common.shake(0.15, 0.15, point, 25)
	local g = Ground.find(point, Vector3.yAxis, 8)
	if data.victim then
		if entry then
			HookRig.late(entry, data)
		end
		MudHook.hit(point, el, data)
		-- the splatter: a ring of mud flung out round the victim (the server hits those next to them)
		local _, spell = Common.element(data.spell)
		local radius = (spell and spell.Splatter and spell.Splatter.Radius) or 6
		if g then
			local ring = math.max(4, math.floor(11 * math.max(budget.lod, 0.4)))
			for i = 1, ring do
				local a = i / ring * math.pi * 2 + math.random() * 0.4
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				throw(
					point,
					out * radius * (2.2 + math.random()) + Vector3.new(0, 10 + math.random() * 6, 0),
					0.55 + math.random() * 0.25
				)
			end
			spray(g.position + Vector3.yAxis * 0.3, 2, {
				Size = Common.nseq({ { 0, radius * 0.9 }, { 1, radius * 1.4 } }),
			}, budget)
			puddle(g.position, g.normal, radius * 1.1, 4)
		end
		Common.sound("OrbImpact", point)
	else
		-- a wall or the floor: a big splat
		if normal.Y > 0.5 then
			puddle(point, normal, 4, 3.5)
		elseif g then
			puddle(g.position, g.normal, 3, 3.5)
		end
		for _ = 1, 3 do
			throw(
				point + normal * 0.5,
				(normal + Vector3.new(math.random() - 0.5, 0.6, math.random() - 0.5)).Unit * 14,
				0.4
			)
		end
	end
end

-- ===== a struck body (the caught one, and those the splatter hits) =====

function MudHook.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster, data and data.victim))
	spray(point - Vector3.yAxis * 0.5, 1, { Size = NumberSequence.new(3.5) }, budget)
	drops(point, 10, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(8, 14) }, budget)
	if data and data.victim then
		FR.overlay(data.victim, el.Secondary) -- clay, at most once a second
	end
end

return MudHook
