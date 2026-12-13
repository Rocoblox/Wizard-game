-- Pact of Embers look (Legendary D7, Demon, a cursed dagger, a spreading curse; vault Wizard Legendary Abilities.md
-- "Batch 3", W-071). Server: Forms/PactEmbers.luau decides every hit; this only draws. OwnSteps: this module draws the
-- charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch3.py (asset VfxKitPact). Colours: black iron, crimson, lava, ember.
--
-- charge : a wavy black dagger with burning edges forms in the right hand; a single horn and a cracked half-mask
--          burn onto the caster's head
-- throw  : the dagger flies point-first, trailing fire
-- stick  : it sticks in a wall or the ground and fizzles out in smoke
-- mark   : it sinks into the body it hit; a burning brand (PactBrand) spreads on the ground round them, ticking like a
--          heartbeat, faster and faster, the body glowing redder
-- burst  : the brand bursts: a column of fire, a shock ring out to the edge, burning chunks; every body hit flashes

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Pact

local PactOfEmbers = { OwnSteps = true }

local IRON = Color3.fromRGB(30, 24, 26)
local CRIMSON = Color3.fromRGB(178, 20, 26)
local LAVA = Color3.fromRGB(255, 96, 30)
local EMBER = Color3.fromRGB(255, 170, 60)
local ASH = Color3.fromRGB(86, 80, 78)
local COLORS = { ash = ASH, ember = LAVA }

local SCALE = 0.8 -- the dagger
local DAGGER_OFF = Vector3.new(0, 0.8025, 0)
local EDGE_OFF = Vector3.new(-0.0159, 1.3796, 0)
local BRAND = Vector3.new(2.0711, 0.03, 1.9804) -- PactBrand's kit size (radius ~1)

local function cfg()
	return Config.Spells.List.PactOfEmbers
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local function floorUnder(p: Vector3): Vector3
	local g = Ground.find(p, Vector3.yAxis, 10)
	return if g then g.position else p - Vector3.new(0, 3, 0)
end

-- ===== the dagger in the hand, the horn and mask =====

local held: { [Instance]: any } = {}

local function makeHeld(char: Model)
	if held[char] then
		return held[char]
	end
	local dagger = LegendKit.weapon(char, {
		{ name = "PactDagger", off = DAGGER_OFF, props = { Material = Enum.Material.Metal, Color = IRON } },
		{ name = "PactEdge", off = EDGE_OFF, props = { Material = Enum.Material.Neon, Color = LAVA } },
	}, {
		scale = SCALE,
		colors = COLORS,
		life = 8,
		onFrame = function(w, _t)
			local e = w.byName.PactEdge
			if e then
				e.part.Color = LAVA:Lerp(EMBER, 0.5 + 0.5 * math.sin(os.clock() * 9))
			end
		end,
	})
	local mask = LegendKit.body(char, {
		{
			name = "PactHorn",
			off = Vector3.new(-0.4123, 0.5947, 0.1525),
			at = "head",
			grow = 0.3,
			props = { Material = Enum.Material.Slate, Color = IRON },
		},
		{
			name = "PactMask",
			off = Vector3.new(0.2995, 0.01, -0.3759),
			at = "head",
			grow = 0.25,
			props = { Material = Enum.Material.Slate, Color = Color3.fromRGB(20, 16, 16) },
		},
		{
			name = "PactMaskCracks",
			off = Vector3.new(0.2013, -0.0072, -0.6146),
			at = "head",
			grow = 0.25,
			props = { Material = Enum.Material.Neon, Color = LAVA },
		},
	}, { life = 8 })
	table.insert(mask.extra, LegendKit.tint(char, Color3.fromRGB(40, 12, 10), 0.65, CRIMSON, 8))
	local h = { dagger = dagger, mask = mask }
	held[char] = h
	return h
end

local function endMask(char: Instance)
	local h = held[char]
	held[char] = nil
	if h then
		h.dagger:remove("fade")
		h.mask:remove("crumble", COLORS)
	end
end

-- ===== charge =====

function PactOfEmbers.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	makeHeld(char)
	LegendKit.sfx("PactBrand", root or char)
	if root then
		Kit.floorLight(floorUnder(root.Position), CRIMSON, 10, 2, windUp + 0.3)
		local hand = char:FindFirstChild("RightHand") :: BasePart?
		if hand then
			local e = Common.emitter(hand, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(EMBER, CRIMSON),
				Size = Common.nseq({ { 0, 0.4 }, { 1, 0.05 } }),
				Lifetime = NumberRange.new(0.3, 0.5),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 10, 0),
				SpreadAngle = Vector2.new(180, 180),
				Rate = 35,
			})
			task.delay(windUp, function()
				e.Enabled = false
				Common.cleanup(e, 1)
			end)
		end
	end
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				endMask(char)
				LegendKit.endAnim(char, 0.25)
			end
		end,
	}
end

-- ===== the flying dagger =====

local flights: { [string]: any } = {}

local function newDagger()
	local d = LegendKit.meshPart("PactDagger", { Material = Enum.Material.Metal, Color = IRON })
	local e = LegendKit.meshPart("PactEdge", { Material = Enum.Material.Neon, Color = LAVA })
	d.Size, e.Size = d.Size * SCALE, e.Size * SCALE
	Common.cleanup(d, 8)
	Common.cleanup(e, 8)
	local f = { d = d, e = e }
	-- grip frame: +Y along the blade
	function f.place(grip: CFrame)
		d.CFrame = grip * CFrame.new(DAGGER_OFF * SCALE)
		e.CFrame = grip * CFrame.new(EDGE_OFF * SCALE)
	end
	function f.remove(time: number)
		Kit.fade({ d, e }, time)
	end
	return f
end

function PactOfEmbers.throw(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local from: Vector3, dir: Vector3 = data.from, data.dir
	if char then
		LegendKit.startAnim(char, clip(), cfg().WindUp)
		local h = held[char]
		if h then
			h.dagger:remove("fade")
		end
		-- the horn and mask burn away once the dagger is gone
		task.delay(1, function()
			endMask(char)
			LegendKit.aura(char, CRIMSON, LAVA, 3)
		end)
	end
	LegendKit.sfx("PactThrow", from)
	local f = newDagger()
	f.flying = true
	flights[key] = f
	-- point-first along dir (blade +Y along dir), the grip trailing
	local orient = CFrame.lookAlong(Vector3.zero, dir) * CFrame.Angles(-math.pi / 2, 0, 0)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.6, 0)
	a0.Parent = f.e
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.6, 0)
	a1.Parent = f.e
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(EMBER, CRIMSON)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 1
	trail.Lifetime = 0.25
	trail.Parent = f.e
	f.trail = trail
	local t0 = os.clock()
	local maxT = data.range / data.speed
	Kit.every(function()
		if not f.flying or not f.d.Parent then
			return false
		end
		local t = math.min(os.clock() - t0, maxT)
		local p = from + dir * data.speed * t
		f.place(CFrame.new(p) * orient * CFrame.Angles(0, t * 20, 0) * CFrame.new(0, -1.4 * SCALE, 0))
		if t >= maxT then
			f.flying = false
			f.remove(0.3)
			return false
		end
		return true
	end)
end

local function stopFlight(key: string): any
	local f = flights[key]
	flights[key] = nil
	if f then
		f.flying = false
		if f.trail then
			f.trail.Enabled = false
		end
	end
	return f
end

function PactOfEmbers.stick(data)
	local f = stopFlight(LegendKit.key(data))
	local at: Vector3, dir: Vector3 = data.at, data.dir
	if f then
		local orient = CFrame.lookAlong(Vector3.zero, dir) * CFrame.Angles(-math.pi / 2, 0, 0)
		f.place(CFrame.new(at) * orient * CFrame.new(0, -2.2 * SCALE, 0))
		Common.tween(f.e, 1, { Color = ASH })
		f.remove(0.5)
		task.delay(1, function()
			f.remove(0.4)
		end)
	end
	local _, a = Common.anchor(CFrame.new(at), 2)
	Kit.sparks(a, 12, { color = LAVA, core = EMBER })
	Common.smoke(a, 6, ASH, {})
	LegendKit.sfx("PactBrand", at)
end

-- ===== mark: the brand =====

local brands: { [string]: any } = {}

function PactOfEmbers.mark(data)
	local key = LegendKit.key(data)
	local f = stopFlight(key)
	local victim: Model? = data.victim
	local fuse: number, radius: number = data.fuse, data.radius
	LegendKit.sfx("PactBrand", data.at)
	LegendKit.sfx("PactFuse", data.at)
	local torso = victim and victim:FindFirstChild("UpperTorso") :: BasePart?
	-- the dagger sinks into the body and stays there
	local stuck: CFrame? = nil
	if f and torso then
		local orient = CFrame.lookAlong(Vector3.zero, data.dir) * CFrame.Angles(-math.pi / 2, 0, 0)
		stuck = torso.CFrame:ToObjectSpace(CFrame.new(torso.Position) * orient * CFrame.new(0, -2.4 * SCALE, 0))
	end
	local hl = if victim then LegendKit.tint(victim, CRIMSON, 0.8, LAVA, fuse + 0.3) else nil
	local brand = LegendKit.meshPart("PactBrand", { Material = Enum.Material.Neon, Color = LAVA, Transparency = 0.2 })
	local inner = LegendKit.meshPart("PactBrand", { Material = Enum.Material.Neon, Color = EMBER, Transparency = 0.5 })
	Common.cleanup(brand, fuse + 2)
	Common.cleanup(inner, fuse + 2)
	local beats = 0
	local t0 = os.clock()
	local last = data.at
	local b = { brand = brand, inner = inner, dagger = f, hl = hl }
	brands[key] = b
	local _, a = Common.anchor(CFrame.new(data.at), 1)
	Kit.starFlash(a, EMBER, 5, 2)
	Kit.sparks(a, 14, { color = LAVA, core = EMBER })
	Kit.every(function()
		if not brand.Parent then
			return false
		end
		local t = os.clock() - t0
		local vr = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vr then
			last = vr.Position
		end
		local floor = floorUnder(last) + Vector3.new(0, 0.08, 0)
		-- spreads out to the radius, turning
		local k = math.clamp(t / 0.4, 0, 1)
		local r = radius * (1 - (1 - k) ^ 3)
		brand.Size = Vector3.new(BRAND.X * r, 0.05, BRAND.Z * r)
		brand.CFrame = CFrame.new(floor) * CFrame.Angles(0, t * 0.8, 0)
		-- a heartbeat: the inner brand closes in on each beat, faster toward the burst
		local rate = 1.6 + 4 * (t / fuse) ^ 1.5
		local phase = (t * rate) % 1
		local beat = math.floor(t * rate)
		if beat > beats then
			beats = beat
			local _, ba = Common.anchor(CFrame.new(floor + Vector3.new(0, 0.5, 0)), 0.6)
			Kit.sparks(ba, 4, { color = EMBER, core = LAVA })
		end
		local ir = r * (1 - phase) + 0.5
		inner.Size = Vector3.new(BRAND.X * ir, 0.05, BRAND.Z * ir)
		inner.CFrame = CFrame.new(floor + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, -t * 1.5, 0)
		inner.Transparency = 0.3 + 0.6 * phase
		brand.Color = LAVA:Lerp(EMBER, (1 - phase) * (t / fuse))
		if hl then
			hl.FillTransparency = 0.85 - 0.45 * (1 - phase) * (t / fuse)
		end
		if f and stuck and torso and torso.Parent then
			f.place(torso.CFrame * stuck)
		end
		return t < fuse + 0.5
	end)
end

-- ===== burst =====

function PactOfEmbers.burst(data)
	local key = LegendKit.key(data)
	local b = brands[key]
	brands[key] = nil
	if b then
		Kit.fade({ b.brand, b.inner }, 0.1)
		if b.dagger then
			b.dagger.remove(0.1)
		end
		if b.hl then
			b.hl:Destroy()
		end
	end
	local at: Vector3 = data.at
	local radius: number = data.radius
	local floor = floorUnder(at)
	LegendKit.sfx("PactFlare", at)
	LegendKit.sfx("PactBoom", at)
	Mesh.play("FlameJet", {
		cf = Mesh.up(floor),
		scale = Vector3.new(9 / 2.2, 22 / 6, 9 / 2.2),
		grow = Vector3.new(1.4, 1.25, 1.4),
		time = 0.9,
		color = EMBER,
		colorTo = CRIMSON,
		hold = 0.25,
	})
	Mesh.play("FlameCrown", {
		cf = Mesh.up(floor + Vector3.new(0, 0.2, 0)),
		scale = radius / 3,
		grow = 1.4,
		time = 0.7,
		color = EMBER,
		colorTo = CRIMSON,
		hold = 0.3,
	})
	Mesh.play("ShockRing", {
		cf = Mesh.up(floor + Vector3.new(0, 0.3, 0)),
		scale = 1.5,
		grow = radius / 1.5 * 1.1,
		time = 0.45,
		color = LAVA,
		colorTo = CRIMSON,
	})
	Mesh.play("ScorchStar", {
		cf = Mesh.up(floor + Vector3.new(0, 0.05, 0)),
		scale = radius / 2,
		time = 3,
		color = Color3.fromRGB(30, 20, 16),
		material = Enum.Material.Slate,
		alpha = { 0.2, 1 },
		hold = 0.6,
	})
	for _ = 1, 10 do
		local d = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		Mesh.play("EmberChunk", {
			cf = CFrame.new(floor + Vector3.new(0, 1, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			scale = 0.4 + math.random() * 0.3,
			time = 1.2,
			color = LAVA,
			colorTo = ASH,
			vel = d * (20 + math.random() * 20) + Vector3.new(0, 30 + math.random() * 20, 0),
			gravity = 120,
			spin = Vector3.new(6, 4, 2),
			hold = 0.6,
		})
	end
	local _, a = Common.anchor(CFrame.new(at), 2)
	Kit.starFlash(a, EMBER, 14, 3)
	Kit.sparks(a, 40, { color = LAVA, core = EMBER })
	Common.smoke(a, 10, ASH, {})
	Kit.floorLight(floor, LAVA, radius * 2, 5, 0.8)
	for _, v in ipairs(data.victims or {}) do
		Kit.hitOverlay(v, LAVA, 0.45)
	end
	local me = game:GetService("Players").LocalPlayer.Character
	local mr = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if mr and (mr.Position - at).Magnitude < radius * 3 then
		LegendKit.shake(0.7, 0.35)
	end
end

return PactOfEmbers
