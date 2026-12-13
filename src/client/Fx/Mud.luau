-- Mud look (Rare Reaction Earth + Water, Form Push, Look "Mud", Source BothHands). "A sticky mud splash that slows
-- heavily" (StrongSlow, Soaked). New look 2026-12-10 (owner: "mud needs work too, looks like the ink one, overall
-- change of look for it"), brief Docs/VfxReference/OWNER_FIXES_BRIEF.md.
--
-- What mud is here: warm brown wet earth, opaque, HEAVY and THICK, lit by the sun (Enum.Material.Mud on every
-- piece, particles LightInfluence 1, nothing glows). It reads through weight: fat round clods with stones stuck in
-- them, thick sagging sheets with fat drips, pancake puddles with a raised rim that stay on the ground and dry paler,
-- heavy slow drips, earth chunks. Nothing violet or black, nothing thin or spiky: it must
-- look nothing like Ink (Fx/Ink.luau: glossy violet-black, needle splatter, tendrils).
-- Look rule 1 for mud: the "white core" is the pale wet sheen (a 2-frame clay star on the release only), the
-- coloured rim is the clay brown, the dark neighbour is the dark wet mud.
-- Meshes (Tools/VfxMeshes/vfxkit_r_inkmud.py, asset 124371607842863): MudPuddle, MudClumpA, MudClumpB, MudSheet,
-- MudCake, MudDrip, plus the kit's Rock1-4 for earth chunks. Every use falls back without them.
-- Drawn through Fx/init.luau (pushLook sends Look "Mud" here: cast, hit) and Fx/Charge.luau (OWN: charge);
-- ElementFx.status sends "StrongSlow" here (status).
--
-- In plain words, phase by phase:
--   charge   (pose "Mud": crouched low, both hands down at the floor, scooping) a brown puddle of mud spreads under
--            the caster, clods tear up out of it and fly up into the hands, where a heavy wet ball of mud churns and
--            swells between the palms; fat drips fall off it and plop back into the puddle.
--   release  (both arms heave up and forward) frame one: a small clay-coloured star at the hands and a heavy brown
--            spray thrown forward; +35 ms three thick sheets of mud slap out through the cone, sagging as they fly,
--            and flop onto the ground as puddles; +60 ms clods of mud and chunks of earth fly in arcs and splat where
--            they land, brown drops; puddles land along the cone.
--   tail     the puddles stay ~4 s: thick wet brown pancakes that dry paler,
--            then they sink away.
--   hit      a heavy clod splats on the body: brown spray, drops, a puddle at the feet, the body flashes clay.
--   status   (StrongSlow) the victim's lower legs are caked: thick lumpy sleeves of mud round the shins, clods on
--            the feet, heavy drips falling off and a puddle under them; when it wears off the mud dries paler and
--            crumbles away.

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)

local Mud = {}

-- Kit.fade with a delay keeps the size and transparency from when it was CALLED, so a part that changed meanwhile
-- would snap back: start the fade only when it is due.
local function fadeLater(what: any, delay: number, time: number, thin: string?)
	task.delay(delay, function()
		Kit.fade(what, time, { thin = thin })
	end)
end

-- the mud palette (warm browns; nothing violet, nothing black)
-- (the Mud material darkens its colour a lot: these tints are brighter than the brown you see)
local MUD = Color3.fromRGB(150, 104, 60) -- wet mud
local DEEP = Color3.fromRGB(106, 72, 40) -- thick dark wet mud (the dark neighbour)
local CLAY = Color3.fromRGB(176, 128, 78) -- clay where the light catches it
local SHEEN = Color3.fromRGB(214, 190, 150) -- the pale wet sheen
local DRY = Color3.fromRGB(172, 140, 104) -- dried mud
local EARTH = Color3.fromRGB(116, 94, 72) -- chunks of earth / stones

-- a palette for the Water helpers (spray, drops)
local MUDDY = { Core = CLAY, Secondary = CLAY, Primary = MUD, Light = CLAY, Dark = DEEP }

local function mudMaterial(p: BasePart)
	-- the terrain Mud material on parts (a wet earthy surface); SmoothPlastic if this device lacks it
	if not pcall(function()
		p.Material = Enum.Material.Mud
	end) then
		p.Material = Enum.Material.SmoothPlastic
	end
end

local function tplSize(name: string, fallback: Vector3): Vector3
	local p = Mesh.clone(name, { Transparency = 1 })
	if not p then
		return fallback
	end
	local s = p.Size
	p:Destroy()
	return s
end

local PUDDLE = tplSize("MudPuddle", Vector3.new(2.69, 0.26, 1.98))
local CAKE = tplSize("MudCake", Vector3.new(2.44, 2.68, 2.3))
local SHEET = tplSize("MudSheet", Vector3.new(2.17, 1.68, 2.31))
local DRIP = tplSize("MudDrip", Vector3.new(1.09, 2, 1.1))

-- a heavy wet clod (MudClumpA/B; a lumpy ball without them), `size` studs across
local function clod(size: number, color: Color3?): BasePart
	local name = if math.random() < 0.5 then "MudClumpA" else "MudClumpB"
	local c = color or MUD:Lerp(DEEP, math.random() * 0.35)
	local p = Mesh.clone(name, { Color = c, Reflectance = 0.06 })
	if p then
		local s = p.Size
		p.Size = s * (size / s.X)
	else
		p = Common.part({ Shape = Enum.PartType.Ball, Color = c, Reflectance = 0.06 })
		p.Size = Vector3.new(size, size * 0.75, size * 0.9)
	end
	mudMaterial(p)
	return p
end

-- a puddle of mud on the ground: a thick wet pancake with a raised rim (lands flat out in 2 frames) that dries paler,
-- then sinks away. (A glossy SmoothPlastic film on top was tried: it mirrors the sky and turns purple.) `size` = studs across.
local function puddle(pos: Vector3, normal: Vector3, size: number, life: number?)
	local l = life or 4
	local p = Mesh.clone("MudPuddle", { Color = MUD:Lerp(DEEP, 0.25 + math.random() * 0.2), Reflectance = 0.05 })
	local k = size / PUDDLE.X
	local thick = math.clamp(PUDDLE.Y * k, 0.15, 0.45)
	local full = Vector3.new(PUDDLE.X * k, thick, PUDDLE.Z * k)
	if not p then
		p = Common.part({ Shape = Enum.PartType.Cylinder, Color = MUD:Lerp(DEEP, 0.3) })
		full = Vector3.new(thick, size * 0.8, size * 0.8)
	end
	mudMaterial(p)
	local cf = if p:IsA("MeshPart")
		then Mesh.up(pos + normal * (thick * 0.5 - 0.03), normal, math.random() * 6.28)
		else Mesh.up(pos + normal * (thick * 0.5 - 0.03), normal) * CFrame.Angles(0, 0, math.pi / 2)
	p.CFrame = cf
	-- lands: squashed wide in 2 frames, a little overshoot, settles
	local isMesh = p:IsA("MeshPart")
	Kit.every(function(_dt, t)
		if not p.Parent then
			return false
		end
		local a = math.min(t / 0.04, 1)
		local w = 0.4 + 0.6 * a + 0.06 * math.sin(math.min(t / 0.25, 1) * math.pi)
		p.Size = if isMesh
			then Vector3.new(full.X * w, full.Y, full.Z * w)
			else Vector3.new(full.X, full.Y * w, full.Z * w)
		return t < 0.3
	end)
	-- drying: the wet mud lightens toward dry earth and loses its slight sheen; then the puddle sinks away
	task.delay(l * 0.4, function()
		if p.Parent then
			Common.tween(p, l * 0.6, { Color = p.Color:Lerp(DRY, 0.4), Reflectance = 0 })
		end
	end)
	fadeLater(p, l, 0.6, if isMesh then "Y" else "X")
end

-- heavy brown drops (lit by the sun, no glow)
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

-- a heavy brown spray (the splash flipbook, opaque and sun-lit)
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

-- one fat drip falling with gravity (MudDrip); it plops into a small puddle where it lands
local function plop(from: Vector3, size: number, makePuddle: boolean)
	local p = Mesh.clone("MudDrip", { Color = MUD:Lerp(DEEP, 0.2), Reflectance = 0.08 })
	if not p then
		return
	end
	mudMaterial(p)
	local s0 = DRIP * (size / DRIP.X)
	p.Size = s0
	local pos, vy = from, -2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder }
	Kit.every(function(dt, t)
		if not p.Parent then
			return false
		end
		vy -= 70 * dt
		local hit = workspace:Raycast(pos, Vector3.new(0, vy * dt - s0.Y * 0.4, 0), params)
		if hit or t > 1.2 then
			p:Destroy()
			if hit and makePuddle then
				puddle(hit.Position, hit.Normal, size * 2.6, 1.6)
			end
			return false
		end
		pos += Vector3.new(0, vy * dt, 0)
		-- stretches as it falls
		p.Size = s0 * Vector3.new(1, 1 + math.min(-vy / 60, 0.5), 1)
		p.CFrame = CFrame.new(pos)
		return true
	end)
end

-- ===== charge: mud scooped up into both hands =====

function Mud.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p0 = Common.castPoint(char, data.spell)
	if not root or not p0 then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	if g then -- a puddle of mud spreads under the caster
		puddle(g.position, g.normal, 5.5, windUp + 2.5)
	end
	local ball = clod(0.3, MUD)
	ball.CFrame = CFrame.new(p0)
	local base = ball.Size / ball.Size.X
	local _, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	local drips = Common.emitter(
		att,
		Kit.flip("WaterDrops", {
			Color = Common.seq(CLAY, MUD),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.26 }, { 1, 0.2 } }),
			Speed = NumberRange.new(0, 0.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -80, 0),
			Lifetime = NumberRange.new(0.35, 0.5),
			Rate = 10 * lod,
		})
	)
	-- clods torn up out of the puddle flying into the hands
	local flying: { { part: BasePart, from: Vector3, t0: number } } = {}
	if g then
		for i = 1, if lod >= 1 then 6 else 3 do
			local a = math.random() * math.pi * 2
			local from = g.position + Vector3.new(math.cos(a), 0.2, math.sin(a)) * (1.4 + math.random() * 1.4)
			local c = clod(0.35 + math.random() * 0.3)
			c.CFrame = CFrame.new(from)
			table.insert(flying, { part = c, from = from, t0 = (i - 1) / 6 * windUp * 0.7 })
		end
	end
	local done = false
	local nextDrip = 0.15
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local d = 0.35 + 1.45 * (1 - (1 - k) ^ 2)
		-- churning: each axis wobbles on its own beat, the ball sags under its own weight
		ball.Size = base * d * Vector3.new(1 + math.sin(t * 9) * 0.07, 0.92 + math.sin(t * 7 + 1) * 0.06, 1)
		ball.CFrame = CFrame.new(p - Vector3.yAxis * 0.1) * CFrame.Angles(t * 1.6, t * 2.1, t * 0.9)
		att.WorldPosition = p - Vector3.yAxis * d * 0.35
		if t >= nextDrip and k > 0.3 then -- a fat drip falls off the ball now and then
			nextDrip = t + 0.18 + math.random() * 0.12
			plop(p - Vector3.yAxis * d * 0.45, 0.18 + math.random() * 0.08, lod >= 1)
		end
		for _, f in ipairs(flying) do
			if f.part.Parent then
				local kk = math.clamp((t - f.t0) / 0.28, 0, 1)
				if kk >= 1 then
					f.part:Destroy()
				elseif kk > 0 then
					local arc = Vector3.yAxis * math.sin(kk * math.pi) * 1.2
					f.part.CFrame = CFrame.new(f.from:Lerp(p, kk) + arc) * CFrame.Angles(kk * 4, kk * 3, 0)
				end
			end
		end
		return true
	end)
	Common.sound("SplashCast", p0)
	return {
		stop = function(cancelled: boolean)
			done = true
			drips.Enabled = false
			for _, f in ipairs(flying) do
				if f.part.Parent then
					f.part:Destroy()
				end
			end
			if cancelled and g then -- the ball drops and splats at the feet
				puddle(g.position, g.normal, 3, 1.6)
			end
			ball:Destroy()
		end,
	}
end

-- ===== release: the heave =====

function Mud.cast(data)
	local _, spell = Common.element(data.spell)
	Common.afterCharge(data.caster, spell.WindUp, function()
		local p = Common.castPoint(data.caster, data.spell)
		if p then
			Mud.splash(p, data.dir, Common.element(data.spell), spell, data.caster)
		end
	end)
end

-- a lump flying in an arc (a clod of mud, or an earth chunk when `chunk`) that lands where it lands
local function throw(from: Vector3, vel: Vector3, size: number, chunk: boolean)
	local p: BasePart
	if chunk then
		p = Mesh.clone("Rock" .. math.random(1, 4), { Color = EARTH:Lerp(DEEP, math.random() * 0.3) })
			or Common.part({ Size = Vector3.one * size, Color = EARTH })
		p.Material = Enum.Material.Ground
		p.Size = p.Size * (size / math.max(p.Size.X, 0.01))
	else
		p = clod(size)
	end
	p.CFrame = CFrame.new(from)
	local pos, v = from, vel
	local spin = Vector3.new(math.random() * 6 - 3, math.random() * 6 - 3, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder }
	Kit.every(function(dt, t)
		if not p.Parent then
			return false
		end
		v -= Vector3.new(0, 95 * dt, 0)
		local step = v * dt
		local hit = workspace:Raycast(pos, step, params)
		if hit or t > 1.6 then
			if not hit then
				p:Destroy()
				return false
			end
			if chunk then -- an earth chunk thuds down, rolls a little and sinks away
				p.CFrame = CFrame.new(hit.Position + hit.Normal * p.Size.Y * 0.35) * p.CFrame.Rotation
				fadeLater(p, 1.6, 0.5)
			else
				p:Destroy()
				puddle(hit.Position, hit.Normal, size * 2.8, 3.5)
				drops(hit.Position + hit.Normal * 0.3, 6, {
					SpreadAngle = Vector2.new(70, 70),
					Speed = NumberRange.new(6, 12),
				})
			end
			return false
		end
		pos += step
		p.CFrame = CFrame.new(pos) * CFrame.Angles(spin.X * t, spin.Y * t, 0)
		return true
	end)
end

-- a thick sheet of mud slapped forward: it flies along `d`, sags as it goes and flops onto the ground as a puddle
local function sheet(from: Vector3, d: Vector3, speed: number, width: number, floorY: number)
	local p = Mesh.clone("MudSheet", { Color = MUD:Lerp(DEEP, 0.15), Reflectance = 0.07 })
	if not p then
		return
	end
	mudMaterial(p)
	local k0 = width / SHEET.X
	local pos = from
	local vel = d * speed + Vector3.yAxis * 8
	local flat = Vector3.new(d.X, 0, d.Z).Unit
	Kit.every(function(dt, t)
		if not p.Parent then
			return false
		end
		vel -= Vector3.new(0, 35 * dt, 0)
		vel *= (1 - math.min(dt * 0.8, 0.5))
		pos += vel * dt
		local grow = 1 + t * 1.2 -- it stretches wider and longer as it flies
		p.Size = SHEET * k0 * Vector3.new(grow, 1 + t * 0.3, 0.8 + t * 1.2)
		local pitch = math.clamp(-vel.Y / 40, -0.3, 0.6) -- the front sags as it falls
		p.CFrame = CFrame.lookAt(pos, pos + flat) * CFrame.Angles(-pitch, 0, 0)
		if pos.Y - p.Size.Y * 0.3 <= floorY or t > 0.9 then
			-- flops down: squashed flat, a puddle where it lands, a brown slap of spray
			local g = Ground.find(pos + Vector3.yAxis * 2, Vector3.yAxis, 10)
			if g then
				puddle(g.position, g.normal, p.Size.X * 1.3, 4)
				spray(g.position + g.normal * 0.6, 1, {
					Size = Common.nseq({ { 0, 2.5 }, { 1, 3.5 } }),
					Lifetime = NumberRange.new(0.4, 0.55),
				})
			end
			Kit.fade(p, 0.12, { thin = "Y" })
			return false
		end
		return true
	end)
end

function Mud.splash(origin: Vector3, dir: Vector3, el, spell, caster: Instance?)
	local range: number = spell.Range
	local cone: number = spell.ConeAngle
	local budget = Kit.budget.new(origin, Kit.isMine(caster, nil))
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	local look = CFrame.lookAt(origin, origin + flat)
	local g0 = Ground.find(origin, Vector3.yAxis, 8)
	local floorY = if g0 then g0.position.Y else origin.Y - 3

	-- frame one: a small clay star at the hands and a heavy brown spray thrown forward
	Kit.starFlash(origin, CLAY, 4, 2, { core = SHEEN, pop = false })
	local _, fwd = Common.anchor(look, 2)
	spray(fwd, 2, {
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(10, 16),
		Drag = 5,
		Size = Common.nseq({ { 0, 3.2 }, { 1, 4.5 } }),
	}, budget)
	Kit.floorLight(origin, el.Light, 8, 0.6, 0.25, { budget = budget })
	Common.sound("SplashCast", origin)
	Common.sound("SlamImpact", origin)
	Common.shake(0.3, 0.2, origin, 30)

	-- +35 ms: three thick sheets of mud slap out through the cone, sag and flop onto the ground
	local yaws = { 0, -cone * 0.3, cone * 0.3 }
	for i, yaw in ipairs(yaws) do
		task.delay(0.035 + (i - 1) * 0.04, function()
			local d = (CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(Vector3.zero, flat)).LookVector
			sheet(origin + d * 1.5 - Vector3.yAxis * 0.3, d, range * 1.5, if i == 1 then 2.6 else 2.0, floorY)
		end)
	end

	-- +60 ms: clods of mud and chunks of earth in arcs through the cone; heavy drops
	task.delay(0.06, function()
		local nC = if budget.lod >= 1 then 9 elseif budget.lod >= 0.5 then 5 else 3
		for i = 1, nC do
			local yaw = math.rad((math.random() - 0.5) * cone)
			local d = (CFrame.Angles(0, yaw, 0) * CFrame.new(Vector3.zero, flat)).LookVector
			local speed = range * (0.9 + math.random() * 0.9)
			local chunk = i % 3 == 0
			throw(
				origin + d,
				d * speed + Vector3.yAxis * (10 + math.random() * 12),
				if chunk then 0.35 + math.random() * 0.3 else 0.6 + math.random() * 0.5,
				chunk
			)
		end
		drops(fwd, 36, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(cone / 2, cone / 4),
			Speed = NumberRange.new(range * 1.1, range * 1.8),
			Drag = 1.6,
		}, budget)
	end)

	-- puddles landing along the cone
	for i, k in ipairs({ 0.35, 0.6, 0.85 }) do
		task.delay(0.12 + i * 0.07, function()
			local g = Ground.find(origin + flat * range * k + Vector3.yAxis * 2, Vector3.yAxis, 8)
			if g then
				puddle(g.position, g.normal, 3.5 + k * 4, 4)
			end
		end)
	end
end

-- ===== a body that is hit =====

function Mud.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster, data and data.victim))
	spray(point - Vector3.yAxis * 0.5, 1, { Size = NumberSequence.new(4) }, budget)
	drops(point, 14, {
		SpreadAngle = Vector2.new(180, 180),
		Speed = NumberRange.new(8, 16),
	}, budget)
	local g = Ground.find(point, Vector3.yAxis, 6)
	if g then
		puddle(g.position, g.normal, 3.2, 3.5)
	end
	if data and data.victim then
		Kit.hitOverlay(data.victim, el.Secondary, 0.45)
	end
end

-- ===== StrongSlow: legs caked in mud =====

local caked: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

function Mud.status(victim: Model, time: number)
	if time <= 0 then
		return
	end
	local now = os.clock()
	if (caked[victim] or 0) > now then
		caked[victim] = now + time -- already caked: stays a little longer
		return
	end
	caked[victim] = now + time
	local lumps: { { part: BasePart, limb: BasePart, off: CFrame } } = {}
	local legs: { BasePart } = {}
	-- thick sleeves round the shins (R15 LowerLeg; R6 Leg: the lower half)
	for _, name in ipairs({ "LeftLowerLeg", "RightLowerLeg", "Left Leg", "Right Leg" }) do
		local limb = victim:FindFirstChild(name) :: BasePart?
		if limb and limb:IsA("BasePart") then
			table.insert(legs, limb)
			local r6 = name:find(" ") ~= nil
			local h = if r6 then limb.Size.Y * 0.55 else limb.Size.Y * 1.05
			local w = math.max(limb.Size.X, limb.Size.Z) * 1.6 -- the sleeve's opening is ~0.66 of its width
			local sleeve = Mesh.clone("MudCake", { Color = MUD:Lerp(DEEP, 0.2), Reflectance = 0.07 })
			if sleeve then
				mudMaterial(sleeve)
				sleeve.Size = Vector3.new(w, h, w * CAKE.Z / CAKE.X)
				local y = if r6 then -limb.Size.Y * 0.5 + h * 0.5 else -0.05
				table.insert(lumps, {
					part = sleeve,
					limb = limb,
					off = CFrame.new(0, y, 0) * CFrame.Angles(0, math.random() * 6.28, 0),
				})
			else
				for _ = 1, 2 do
					table.insert(lumps, {
						part = clod(0.6 + math.random() * 0.25),
						limb = limb,
						off = CFrame.new((math.random() - 0.5) * 0.3, (math.random() - 0.5) * limb.Size.Y * 0.5, 0),
					})
				end
			end
		end
	end
	-- clods on the feet
	for _, name in ipairs({ "LeftFoot", "RightFoot" }) do
		local limb = victim:FindFirstChild(name) :: BasePart?
		if limb and limb:IsA("BasePart") then
			table.insert(lumps, {
				part = clod(math.max(limb.Size.X, limb.Size.Z) * 1.5),
				limb = limb,
				off = CFrame.new(0, 0.1, -0.1) * CFrame.Angles(0, math.random() * 6.28, 0),
			})
		end
	end
	-- a puddle under the feet
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local g = Ground.find(root.Position, Vector3.yAxis, 8)
		if g then
			puddle(g.position, g.normal, 3.6, time + 0.5)
		end
	end
	local nextDrip = 0.2
	Kit.every(function(_dt, t)
		if os.clock() < (caked[victim] or 0) and victim.Parent then
			for _, l in ipairs(lumps) do
				if l.part.Parent and l.limb.Parent then
					l.part.CFrame = l.limb.CFrame * l.off
				end
			end
			if t >= nextDrip and #legs > 0 then -- heavy drips falling off the shins
				nextDrip = t + 0.28 + math.random() * 0.2
				local leg = legs[math.random(1, #legs)]
				if leg.Parent then
					local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
					plop(leg.Position - Vector3.yAxis * leg.Size.Y * 0.4 + side * leg.Size.X * 0.7, 0.16, false)
				end
			end
			return true
		end
		caked[victim] = nil
		-- it dries paler and crumbles away: a few dry bits fall off
		local parts = {}
		for _, l in ipairs(lumps) do
			if l.part.Parent then
				Common.tween(l.part, 0.25, { Color = DRY, Reflectance = 0 })
				table.insert(parts, l.part)
			end
		end
		if root and root.Parent then
			local _, att = Common.anchor(CFrame.new(root.Position - Vector3.yAxis * 2), 1.5)
			Common.burst(
				att,
				8,
				Kit.flip("DustBurst", {
					Color = ColorSequence.new(DRY),
					LightInfluence = 1,
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
		end
		fadeLater(parts, 0.2, 0.4, "XZ")
		return false
	end)
end

return Mud
