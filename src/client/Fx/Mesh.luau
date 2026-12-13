-- 3D effect meshes from Blender (Tools/VfxMeshes, ReplicatedStorage.Assets.VfxMeshes): the *shape* of an effect
-- (slash crescents, shockwave rings, swirls, spikes, craters, rocks, ice, flames, waves, shells...). This module
-- clones one, places it, and moves it over its short life: grows or shrinks, spins, flies, falls, changes colour
-- and fades. Particles from Common add dust, sparks and glow on top (KB: "real objects are real meshes").
--
-- Mesh.play(name, o) -> MeshPart?
--   o.cf        CFrame where it sits (the mesh's own up is its Y axis, see the kit sheet)
--   o.scale     size; 1 = the kit size (about 2 studs across). A Vector3 stretches it per axis
--   o.grow      size multiplier reached at the end (1 = stays the same); a Vector3 grows each axis apart
--   o.growEase  "out" (fast then slow, default: shockwaves start at full speed), "in", "linear"
--   o.time      seconds it lives
--   o.color / o.colorTo   colour at the start / end (default stays)
--   o.material  default Neon (glows). Glass for ice, Slate/Rock for earth, SmoothPlastic for water/dark layers
--   o.alpha     { start, end } transparency (default {0, 1})
--   o.hold      part of the life it stays fully visible before fading (0..1, default 0.3)
--   o.cut       true: vanish at the end without fading (flashes: 1-4 frames then cut, KB timing rule)
--   o.spin      Vector3 radians/s around its own axes
--   o.vel       Vector3 studs/s; o.gravity: studs/s² pulling it down; o.drag: 0..1 speed lost per second
--   o.follow    function() -> CFrame?: stuck to something moving (a wand tip, a projectile); nil ends it
--   o.dark      true or a Color3: a darker, slightly bigger unlit copy behind it, so it reads on bright ground
--               and sky (KB contrast rule)
--   o.reflect   Reflectance (water/ice shine)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)

local Mesh = {}

local templates: Folder? = nil
local function template(name: string): MeshPart?
	if not templates then
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		templates = assets and assets:FindFirstChild("VfxMeshes") :: Folder?
	end
	local t = templates and templates:FindFirstChild(name)
	return if t and t:IsA("MeshPart") then t else nil
end

function Mesh.has(name: string): boolean
	return template(name) ~= nil
end

type Item = {
	part: MeshPart,
	t0: number,
	o: any,
	base: Vector3,
	size0: Vector3,
	size1: Vector3,
	cf: CFrame,
	rot: CFrame,
	pos: Vector3,
	vel: Vector3,
	a0: number,
	a1: number,
}
local items: { Item } = {}

local function ease(kind: string?, k: number): number
	if kind == "in" then
		return k * k
	elseif kind == "linear" then
		return k
	end
	return 1 - (1 - k) ^ 3 -- out
end

local function spawnOne(name: string, o, isDark: boolean): MeshPart?
	local tpl = template(name)
	if not tpl then
		return nil
	end
	local p = tpl:Clone()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	local base = tpl.Size
	local scale = o.scale or 1
	local s = if typeof(scale) == "Vector3" then base * scale else base * scale
	if isDark then
		s *= 1.06
		p.Material = Enum.Material.SmoothPlastic
		local dc = if typeof(o.dark) == "Color3"
			then o.dark
			else (o.color or Color3.new(1, 1, 1)):Lerp(Color3.new(), 0.8)
		p.Color = dc
		p.Reflectance = 0
	else
		p.Material = o.material or Enum.Material.Neon
		p.Color = o.color or Color3.new(1, 1, 1)
		p.Reflectance = o.reflect or 0
	end
	p.Size = s
	p.CFrame = o.cf or CFrame.new()
	local alpha = o.alpha or { 0, 1 }
	local a0 = if isDark then math.max(alpha[1], 0.35) else alpha[1]
	local a1 = alpha[2]
	p.Transparency = a0
	p.Parent = Common.Folder
	table.insert(
		items,
		{
			part = p,
			t0 = os.clock(),
			o = o,
			base = base,
			size0 = s,
			size1 = s * (o.grow or 1),
			cf = o.cf or CFrame.new(),
			rot = CFrame.identity,
			pos = (o.cf or CFrame.new()).Position,
			vel = o.vel or Vector3.zero,
			a0 = a0,
			a1 = a1,
			dark = isDark,
		} :: any
	)
	return p
end

function Mesh.play(name: string, o): MeshPart?
	if o.dark then
		spawnOne(name, o, true)
	end
	return spawnOne(name, o, false)
end

-- ===== the four looks every spell is built from (tested in Studio 2026-12-09) =====
-- Neon glows (bloom) and stays bright in dark scenes; Glass and plastic go dark without light, so ice and water
-- get a faint glowing copy inside their glass; rock takes the ground's colour.

local function with(o, changes)
	local c = table.clone(o)
	for k, v in pairs(changes) do
		c[k] = v
	end
	return c
end
Mesh.with = with

local function scaled(o, f: number)
	local s = o.scale or 1
	return if typeof(s) == "Vector3" then s * f else s * f
end

-- Energy (arcane, fire, lightning, wind): a white-hot core, a coloured glow just outside it, a dark copy behind.
function Mesh.energy(name: string, o, el): MeshPart?
	local a = o.alpha or { 0, 1 }
	Mesh.play(
		name,
		with(o, {
			color = el.Primary,
			colorTo = o.colorTo and el.Dark,
			scale = scaled(o, 1.1),
			alpha = { math.max(a[1], 0.45), 1 },
			dark = if o.dark == false then nil else (o.dark or el.Dark),
		})
	)
	return Mesh.play(name, with(o, { color = o.color or el.Core, dark = false }))
end

-- Ice: clear glass with a cold glow inside.
function Mesh.ice(name: string, o, el): MeshPart?
	local a = o.alpha or { 0, 1 }
	Mesh.play(
		name,
		with(o, {
			color = el.Primary,
			scale = scaled(o, 0.8),
			alpha = { math.max(a[1], 0.5), 1 },
		})
	)
	return Mesh.play(
		name,
		with(o, {
			material = Enum.Material.Glass,
			color = o.color or el.Secondary,
			alpha = { math.max(a[1], 0.15), a[2] },
			reflect = 0.3,
		})
	)
end

-- Water: real water does not glow. A clear glassy body in the deep water colour, with whiter foam inside it
-- (aerated water reads white), so it looks wet and heavy instead of neon (owner 2026-12-09: Splash more realistic).
function Mesh.water(name: string, o, el): MeshPart?
	local a = o.alpha or { 0, 1 }
	Mesh.play(
		name,
		with(o, { -- foam / white water inside the body
			material = Enum.Material.SmoothPlastic,
			color = el.Core:Lerp(el.Secondary, 0.35),
			scale = scaled(o, 0.9),
			alpha = { math.max(a[1], 0.7), 1 },
		})
	)
	return Mesh.play(
		name,
		with(o, { -- the clear water body
			material = Enum.Material.Glass,
			color = o.color or el.Secondary:Lerp(el.Core, 0.3),
			alpha = { math.max(a[1], 0.5), a[2] },
			reflect = 0.5,
		})
	)
end

-- Rock / ground: solid, in the colour and material of the ground it came out of (Ground.find look).
function Mesh.rock(name: string, o, look): MeshPart?
	local mat = Enum.Material.Slate
	if look and look.material then
		local m = look.material
		if
			m == Enum.Material.Grass
			or m == Enum.Material.LeafyGrass
			or m == Enum.Material.Ground
			or m == Enum.Material.Mud
		then
			mat = Enum.Material.Ground
		elseif m == Enum.Material.Sand or m == Enum.Material.Sandstone then
			mat = Enum.Material.Sandstone
		elseif m ~= Enum.Material.Neon and m ~= Enum.Material.ForceField and m ~= Enum.Material.Glass then
			mat = m
		end
	end
	local col = (look and look.color or Color3.fromRGB(110, 104, 98)):Lerp(Color3.fromRGB(70, 66, 62), 0.25)
	return Mesh.play(
		name,
		with(
			o,
			{ material = o.material or mat, color = o.color or col, alpha = o.alpha or { 0, 1 }, hold = o.hold or 0.75 }
		)
	)
end

-- A plain copy of a kit mesh to animate yourself (tweens, physics). Returns nil when the kit is missing.
function Mesh.clone(name: string, props): MeshPart?
	local tpl = template(name)
	if not tpl then
		return nil
	end
	local p = tpl:Clone()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = (props and props.Parent) or Common.Folder
	return p
end

-- ===== placing helpers =====

-- A frame whose Y axis points along `up` (rings, craters, domes lie on the ground this way), turned by `angle`.
function Mesh.up(pos: Vector3, up: Vector3?, angle: number?): CFrame
	local n = (up or Vector3.new(0, 1, 0)).Unit
	local ref = if math.abs(n.Y) > 0.95 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local right = ref:Cross(n).Unit
	return CFrame.fromMatrix(pos, right, n) * CFrame.Angles(0, angle or math.random() * math.pi * 2, 0)
end

-- A frame whose Y axis points along `dir` (spikes, shards, flames, beams pointing somewhere).
function Mesh.along(pos: Vector3, dir: Vector3, roll: number?): CFrame
	return Mesh.up(pos, dir, roll or 0)
end

local function randomTurn(): CFrame
	return CFrame.Angles(math.random() * 6.3, math.random() * 6.3, math.random() * 6.3)
end
Mesh.randomTurn = randomTurn

-- Real rocks thrown out of the ground: tumbling, falling, gone before they would sink into the floor.
-- look = Ground.find result (colour / material of the ground).
function Mesh.throwRocks(center: Vector3, normal: Vector3, radius: number, look, count: number, power: number?)
	local pw = power or 1
	for _ = 1, count do
		local a = math.random() * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local size = (0.3 + math.random() * 0.45) * math.clamp(radius / 6, 0.6, 1.6)
		local vel = out * (8 + math.random() * 14) * pw + normal * (26 + math.random() * 22) * pw
		local up = vel.Y
		local g = 120
		-- time until it comes back to the ground it left, minus a little so it never sinks in
		local life = math.clamp(2 * up / g, 0.35, 1.3)
		Mesh.rock("Rock" .. math.random(1, 4), {
			cf = CFrame.new(center + normal * 0.4 + out * math.random() * radius * 0.3) * randomTurn(),
			scale = size,
			vel = vel,
			gravity = g,
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
			time = life,
			hold = 0.8,
		}, look)
	end
end

local function step(dt: number)
	local now = os.clock()
	local i = 1
	while i <= #items do
		local it = items[i] :: any
		local o = it.o
		local life = o.time or 0.5
		local t = now - it.t0
		local followCf = if o.follow then o.follow() else nil
		if t >= life or it.part.Parent == nil or (o.follow and not followCf) then
			it.part:Destroy()
			items[i] = items[#items]
			items[#items] = nil
			continue
		end
		local k = t / life
		-- size
		local g = ease(o.growEase, k)
		it.part.Size = it.size0:Lerp(it.size1, g)
		-- motion
		if o.gravity then
			it.vel -= Vector3.new(0, o.gravity * dt, 0)
		end
		if o.drag then
			it.vel *= math.max(0, 1 - o.drag * dt)
		end
		it.pos += it.vel * dt
		if o.spin then
			it.rot = it.rot * CFrame.Angles(o.spin.X * dt, o.spin.Y * dt, o.spin.Z * dt)
		end
		local baseCf = followCf or it.cf
		if o.follow then
			it.part.CFrame = baseCf * it.rot
		else
			it.part.CFrame = CFrame.new(it.pos) * (baseCf - baseCf.Position) * it.rot
		end
		-- colour
		if o.colorTo and not it.dark then
			it.part.Color = (o.color or Color3.new(1, 1, 1)):Lerp(o.colorTo, k)
		end
		-- fade
		if not o.cut then
			local hold = o.hold or 0.3
			local f = if k <= hold then 0 else (k - hold) / (1 - hold)
			it.part.Transparency = it.a0 + (it.a1 - it.a0) * f * f
		end
		i += 1
	end
end

RunService.RenderStepped:Connect(step)

-- Fetch every effect mesh in the background when the game starts: a mesh used for the first time otherwise
-- appears about half a second late while it downloads (seen on Brimstone Trident's geysers).
task.spawn(function()
	local assets = ReplicatedStorage:WaitForChild("Assets", 30)
	local folder = assets and assets:WaitForChild("VfxMeshes", 30)
	if folder then
		local list = {}
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("MeshPart") then
				table.insert(list, m)
			end
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end
end)

return Mesh
