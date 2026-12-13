-- Arcane Wall look (Wall alone): a burning arcane line splits the ground, and a wall of shimmering energy
-- surges up out of it like a wave rearing up (leaning back, its top whipping forward, then upright; WallMove),
-- framed by white-hot edges, with sparks rising over its face and a hum of light. At the end (server
-- "WallCrash") it rears up once more and topples forward, the energy panel and its hex lattice slamming flat
-- onto the ground in front and shattering into glowing shards, a flat shock ring racing over the ground.
-- The solid wall, its damage and the crash hit are the server's (Forms/Wall.luau); this only draws them.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local WallMove = require(script.Parent.WallMove)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)

local Wall = {}

-- Every combo wall has its own look (W-038), in its own module; this file draws the Arcane Wall.
-- A module may have crash(data, state): the end of the wall (server "WallCrash"); state is what its up()
-- returned.
local Own = {
	FireWall = require(script.Parent.FireWall),
	ArcaneWall = require(script.Parent.ArcaneWall), -- Arcane (Phase C)
	IceWall = require(script.Parent.IceWall),
	StoneWall = require(script.Parent.StoneWall),
	WindWall = require(script.Parent.WindWall),
	Waterfall = require(script.Parent.Waterfall),
	ElectricFence = require(script.Parent.ElectricFence),
	ShadowVeil = require(script.Parent.ShadowVeil), -- Shadow (Phase E)
	LightBarrier = require(script.Parent.LightBarrier), -- Light (Phase E)
	Bulldozer = require(script.Parent.Bulldozer), -- Rare Technique (Wall + Dash): the plough wall
	LaserGate = require(script.Parent.LaserGate), -- Rare Technique (Beam + Wall): pylons and laser rows
	LavaWall = require(script.Parent.LavaWall), -- Epic pilot (Lava + Wall): molten slab under basalt crust
	EarthBulldozer = require(script.Parent.EarthBulldozer), -- Epic pilot (Dash + Earth + Wall): the rock rampart
	SteamWall = require(script.Parent.SteamWall), -- Epic wave 1, Steam: a curtain of roaring steam vents
	PlasmaWall = require(script.Parent.PlasmaWall), -- Epic wave 1 (Plasma + Wall): a standing storm that detonates
	FirestormWall = require(script.Parent.FirestormWall), -- Epic wave 1, Firestorm: a rank of fire whirls that blows apart
	DarkFlameWall = require(script.Parent.DarkFlameWall), -- Epic wave 2, Dark Flame: a curtain of black fire that bursts
	SolarFlareWall = require(script.Parent.SolarFlareWall), -- Epic wave 2, Solar Flare: a curtain of sun-fire that flares out
	CrystalShockWall = require(script.Parent.CrystalShockWall), -- Epic wave 2, Crystal Shock: a wall of charged quartz that blows apart
	GeyserWall = require(script.Parent.GeyserWall), -- Epic wave 2, Geyser: a curtain of geysers that erupts as it stops
	GlacierWall = require(script.Parent.GlacierWall), -- Epic wave 3, Glacier: a rampart of glacier spikes that bursts outward
	BlizzardWall = require(script.Parent.BlizzardWall), -- Epic wave 3, Blizzard: a wall of gale-driven snow that leaves a drift
	FrostbiteWall = require(script.Parent.FrostbiteWall), -- Epic wave 3, Frostbite: ice spires in a curtain of cold mist; its rolling bank by SpellStep
}

-- the walls standing now, by caster and cast number, so their crash can find them
local states: { [Instance]: { [number]: any } } = setmetatable({}, { __mode = "k" }) :: any

local function remember(data, state)
	if not data.caster or data.seq == nil then
		return
	end
	local list = states[data.caster]
	if not list then
		list = {}
		states[data.caster] = list
	end
	list[data.seq] = state or {}
	task.delay((data.duration or 10) + 8, function()
		if list[data.seq] == state then
			list[data.seq] = nil
		end
	end)
end

local function arcaneUp(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local m = WallMove.new(data) -- it slides forward (W-039) and rears up like a wave
	local w, h, t = size.X, size.Y, size.Z
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local life = duration + 4
	local state = {}
	state.mover = m

	-- the burning line on the ground it rises from
	local _, lineAtt = Common.anchor(bottom, 1)
	Common.starFlash(lineAtt, el.Core, w * 0.8, 0.12)
	for _, x in ipairs({ -w * 0.25, w * 0.25 }) do
		local p = (bottom * CFrame.new(x, 0, 0)).Position
		local look = Ground.find(p, Vector3.yAxis, 4)
		if look then
			Ground.crack(look.position, look.normal, w * 0.6, {
				glow = el.Primary,
				glowCore = el.Core,
				glowTime = 0.9,
				life = duration,
			})
		end
	end
	local line = Common.part({
		Size = Vector3.new(w, 0.15, 0.5),
		CFrame = bottom,
		Color = el.Core,
	})
	m.add(line, true)
	Common.cleanup(line, life)

	-- the wall: a shimmering face, a faint glowing core and white-hot edges, all rising out of the line
	local face = Common.part({
		Size = Vector3.new(w, 0.1, t),
		CFrame = bottom,
		Color = el.Primary,
		Material = Enum.Material.ForceField,
	})
	local glow = Common.part({
		Size = Vector3.new(w * 0.98, 0.1, t * 0.3),
		CFrame = bottom,
		Color = el.Secondary,
		Transparency = 0.82,
	})
	-- 3D: a glowing hex lattice built into the face (the barrier's structure), rising with it
	local hex = Mesh.clone("HexPanel", {
		Size = Vector3.new(w, 0.1, 0.2),
		CFrame = bottom,
		Color = el.Secondary,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
	})
	local edges = {}
	for _, spec in ipairs({
		{ CFrame.new(-w / 2, 0, 0), Vector3.new(0.25, 1, t * 1.1) }, -- left (height scaled later)
		{ CFrame.new(w / 2, 0, 0), Vector3.new(0.25, 1, t * 1.1) }, -- right
		{ CFrame.new(0, 0, 0), Vector3.new(w + 0.25, 0.25, t * 1.1) }, -- top
	}) do
		local e = Common.part({
			Size = spec[2],
			CFrame = bottom * spec[1],
			Color = el.Core,
		})
		table.insert(edges, { part = e, offset = spec[1], size = spec[2] })
	end
	local all = { face, glow }
	if hex then
		table.insert(all, hex)
	end
	for _, e in ipairs(edges) do
		table.insert(all, e.part)
	end
	for _, p in ipairs(all) do
		Common.cleanup(p, life)
	end
	local function setHeight(k: number)
		local hh = math.max(h * k, 0.1)
		bottom = m.vis() * CFrame.new(0, -h / 2, 0) -- follows the wall as it advances and leans
		local mid = bottom * CFrame.new(0, hh / 2, 0)
		face.Size = Vector3.new(w, hh, t)
		face.CFrame = mid
		glow.Size = Vector3.new(w * 0.98, hh, t * 0.3)
		glow.CFrame = mid
		if hex then
			hex.Size = Vector3.new(w * 0.97, hh * 0.97, math.max(t * 0.35, 0.15))
			hex.CFrame = mid
		end
		for i, e in ipairs(edges) do
			if i < 3 then
				e.part.Size = Vector3.new(e.size.X, hh, e.size.Z)
				e.part.CFrame = mid * e.offset
			else
				e.part.CFrame = bottom * CFrame.new(0, hh, 0)
			end
		end
	end
	setHeight(0)

	-- sparks rising over the face
	local rising = Common.emitter(face, {
		Texture = Common.Tex.Specs,
		Rate = 45,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 1.5),
		Acceleration = Vector3.new(0, 6, 0),
		Lifetime = NumberRange.new(0.6, 1.1),
		SpreadAngle = Vector2.new(180, 180),
	})
	-- the lip of the wave: a spray of light thrown off the top edge while it surges up
	local lip = Common.emitter(edges[3].part, {
		Texture = Common.Tex.Specs,
		Rate = 0,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
		Speed = NumberRange.new(6, 12),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(25, 60),
		Acceleration = Vector3.new(0, -20, 0),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	lip:Emit(40)
	local light = Common.light(face, el.Light, w, 2)

	local start = os.clock()
	local grown = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local age = os.clock() - start
		if not grown then
			local k = math.clamp(age / 0.2, 0, 1)
			setHeight(1 - (1 - k) ^ 3)
			if k >= 1 then -- fully up: from now on WallMove carries the parts (advance, lean, crash)
				grown = true
				for _, p in ipairs(all) do
					m.add(p, false, true)
				end
			end
		end
		if not face.Parent then
			conn:Disconnect()
			return
		end
		glow.Transparency = 0.78 + math.sin(age * 9) * 0.06 -- the hum
		if hex and not state.crashed then
			hex.Transparency = 0.45 + math.sin(age * 9 + 1) * 0.12
		end
		light.Brightness = 1.8 + math.sin(age * 9) * 0.5
	end)
	Common.sound("WallUp", cf.Position, el)

	-- the crash: rear up, topple forward, slam flat and shatter over the ground in front
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		if not grown then
			grown = true
			setHeight(1)
			for _, p in ipairs(all) do
				m.add(p, false, true)
			end
		end
		-- the face charges up as it rears: brighter, humming faster
		if hex then
			Common.tween(hex, 0.15, { Transparency = 0.1 })
		end
		Common.tween(glow, 0.15, { Transparency = 0.5 })
		lip.Rate = 120
		m.crash(d, function()
			lip.Enabled = false
			rising.Enabled = false
			local zone, zw, zl = WallMove.zone(d)
			local flatOn = zone * CFrame.new(0, 0.2, 0)
			local _, att = Common.anchor(flatOn, 2.5)
			local holder = att.Parent :: BasePart
			holder.Size = Vector3.new(zw, 0.4, zl)
			Common.starFlash(att, el.Core, zw * 0.7, 0.12)
			Common.flash(flatOn.Position, el.Core, 2, zw * 0.6, 0.12, 0.2)
			-- the flat shock ring racing over the ground from where it landed
			local g = Ground.find(zone.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 5)
			local up = if g then g.normal else Vector3.yAxis
			local at = if g then g.position + up * 0.1 else zone.Position
			Mesh.energy("ThinRing", {
				cf = Mesh.up(at, up),
				scale = Vector3.new(zw * 0.08, 2, zw * 0.08),
				grow = Vector3.new(6, 1, 6),
				time = 0.4,
				hold = 0.1,
				alpha = { 0.1, 1 },
			}, el)
			Mesh.play("ShockFront", {
				cf = Mesh.up(at, up),
				scale = Vector3.new(zw * 0.08, 3, zw * 0.08),
				grow = Vector3.new(5.5, 0.5, 5.5),
				time = 0.32,
				hold = 0,
				color = el.Secondary,
				alpha = { 0.4, 1 },
			})
			if g then
				for _, x in ipairs({ -zw * 0.3, zw * 0.3 }) do
					local p = (zone * CFrame.new(x, 0, 0)).Position
					Ground.crack(p, up, zl * 0.7, { glow = el.Primary, glowCore = el.Core, glowTime = 0.8, life = 2 })
				end
			end
			-- the panel bursts into glowing shards flying up and out from where it lies
			Common.shards(holder, 40, el.Secondary, {
				Size = Common.nseq({ { 0, 1.3 }, { 1, 0.15 } }),
				Speed = NumberRange.new(14, 32),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(70, 70),
				Acceleration = Vector3.new(0, -40, 0),
				Lifetime = NumberRange.new(0.5, 0.9),
			})
			Common.specks(att, 30, el.Core, el.Dark, { Speed = NumberRange.new(10, 24) })
			for _ = 1, 18 do
				local pos = (zone * CFrame.new((math.random() - 0.5) * zw, 0.4, (math.random() - 0.5) * zl)).Position
				local out = (up * (0.8 + math.random()) + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)).Unit
				Mesh.energy("IceShard", {
					cf = CFrame.new(pos) * Mesh.randomTurn(),
					scale = Vector3.new(2, 0.3 + math.random() * 0.4, 2),
					vel = out * (10 + math.random() * 16),
					gravity = 50,
					spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
					time = 0.6 + math.random() * 0.3,
					hold = 0.5,
					dark = false,
				}, el)
			end
			for _, p in ipairs(all) do
				Common.tween(p, 0.15, { Transparency = 1 })
				Common.cleanup(p, 0.5)
			end
			Common.tween(line, 0.3, { Transparency = 1 })
			Common.tween(light, 0.3, { Brightness = 0 })
			Common.light(holder, el.Light, zl * 1.5, 4, 0.5)
			Common.shake(0.5, 0.3, zone.Position, 45)
			Common.sound("WallBreak", zone.Position, el)
		end)
	end
	return state
end

-- a wall's own look: the Own table, else an Epic module that draws itself (OwnSteps, with up)
local function ownWall(spellId: any): any
	local own = Own[spellId]
	if own or typeof(spellId) ~= "string" then
		return own
	end
	local m = script.Parent:FindFirstChild(spellId)
	local mod = m and m:IsA("ModuleScript") and (require(m) :: any)
	return if type(mod) == "table" and mod.OwnSteps and mod.up then mod else nil
end

function Wall.up(data)
	local own = ownWall(data.spell)
	local state
	if own then
		state = own.up(data)
	else
		state = arcaneUp(data)
	end
	remember(data, state)
	-- safety: if the server's crash never arrives, the wall still ends (drawn here only)
	if not own or own.crash then
		local s = state
		task.delay((data.duration or 0) + 2, function()
			if s and s.crash and not s.crashed then
				s.crash({
					caster = data.caster,
					spell = data.spell,
					seq = data.seq,
					cframe = if s.mover then s.mover.cf() else data.cframe,
					size = data.size,
					fall = 0.35,
					reach = data.size.Y,
					fallback = true,
				})
			end
		end)
	end
end

-- The end of a wall (server "WallCrash", after its Duration): it topples forward and crashes.
function Wall.crash(data)
	local list = data.caster and states[data.caster]
	local state = list and list[data.seq]
	local own = ownWall(data.spell)
	if own then
		if own.crash then
			own.crash(data, state)
		end
	elseif state and state.crash then
		state.crash(data)
	end
end

return Wall
