-- Aegis Sanctum look (Legendary A5, Angel, a tower shield and short sword, a dome of light; vault Wizard Legendary
-- Abilities.md "Batch 4", W-072). Server: Forms/AegisSanctum.luau decides every hit; this only draws. OwnSteps: this
-- module draws the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch4.py (asset VfxKitAegis). Colours: white marble, gold, sky blue.
--
-- charge : a white-and-gold tower shield forms on the left arm, a short sword in the right hand; feathered wings wrap
--          forward round the body like a cloak
-- rise   : the shield is planted, the sword thrust up; a dome of gold glass hexagons in a white marble frame rises out
--          of the ground with a deep gong; a gold ring on the ground marks its edge
-- stop   : an enemy spell stopped on the glass: a hexagon flashes where it struck, sparks, a glassy tick
-- glow   : the warning: the frame and the glass glow brighter and brighter, the hum climbs
-- burst  : the dome shatters outward: glass shards fly, a shock ring runs out to the burst's reach, a white flash

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Aegis

local AegisSanctum = { OwnSteps = true }

local WHITE = Color3.fromRGB(244, 240, 230)
local MARBLE = Color3.fromRGB(232, 228, 218)
local GOLD = Color3.fromRGB(255, 196, 90)
local SKY = Color3.fromRGB(150, 215, 255)
local PALE = Color3.fromRGB(255, 244, 222) -- the dome's glass
local COLORS = { shard = SKY, core = WHITE }

-- group offsets (Assets/Export/VfxMeshes/VfxKitAegis.json, Roblox axes)
local SHIELD_OFF = Vector3.new(0, 0, -0.11)
local TRIM_OFF = Vector3.new(0, 0.0099, -0.2215)
local SWORD_OFF = Vector3.new(0, 0.845, -0.0125)
local EDGE_OFF = Vector3.new(0, 1.3218, 0)
local WING_L_OFF = Vector3.new(-0.7743, 0.4529, 0.1456)
local WING_R_OFF = Vector3.new(0.7304, 0.4529, 0.1321)
-- the wings' group origin is the torso's middle, 0.85 under the shoulders: from the back frame (LegendKit.body)
local WING_REST = CFrame.new(0, -1.2, -0.55)

local function cfg()
	return Config.Spells.List.AegisSanctum
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local function near(at: Vector3, r: number): boolean
	local me = Players.LocalPlayer.Character
	local mr = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	return mr ~= nil and (mr.Position - at).Magnitude < r
end

-- ===== shield, sword, wings =====

local held: { [Instance]: any } = {}

local function makeShield(char: Model)
	local shield = LegendKit.meshPart("AegisShield", { Material = Enum.Material.Marble, Color = MARBLE })
	local trim = LegendKit.meshPart("AegisShieldTrim", { Material = Enum.Material.Neon, Color = GOLD })
	local parts =
		{ { part = shield, off = SHIELD_OFF, size = shield.Size }, { part = trim, off = TRIM_OFF, size = trim.Size } }
	for _, pc in ipairs(parts) do
		pc.part.Size = pc.size * 0.15
		Common.cleanup(pc.part, 12)
	end
	local h = { alive = true, parts = { shield, trim } }
	local t0 = os.clock()
	local stop = LegendKit.follow(char, function(frames, _ch)
		if not h.alive then
			return
		end
		local lh = LegendKit.partFrame(frames, char, "LeftHand")
		local torso = LegendKit.partFrame(frames, char, "UpperTorso")
		if not lh or not torso then
			return
		end
		-- the shield's face forward of the body, its middle just in front of the left fist
		local look = torso.LookVector
		local pos = lh.Position + look * 0.45 + torso.RightVector * 0.15
		local cf = CFrame.lookAt(pos, pos + look, torso.UpVector)
		local k = math.clamp((os.clock() - t0) / 0.3, 0, 1)
		local g = 0.15 + 0.85 * (1 - (1 - k) ^ 3)
		for _, pc in ipairs(parts) do
			pc.part.Size = pc.size * g
			pc.part.CFrame = cf * CFrame.new(pc.off * g)
		end
		trim.Color = GOLD:Lerp(WHITE, 0.25 + 0.25 * math.sin(os.clock() * 4))
	end)
	function h.remove(_self, style: string?)
		if not h.alive then
			return
		end
		h.alive = false
		stop()
		if style == "shatter" then
			for _ = 1, 10 do
				local p = shield.Position
				Mesh.play("AegisShard", {
					cf = CFrame.new(p) * Mesh.randomTurn(),
					scale = 0.6 + math.random() * 0.5,
					time = 0.9,
					color = WHITE,
					colorTo = SKY,
					vel = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 30,
					gravity = 60,
					spin = Vector3.new(8, 5, 3),
				})
			end
		end
		Kit.fade(h.parts, if style == "shatter" then 0.15 else 0.3)
	end
	return h
end

local function makeHeld(char: Model)
	if held[char] then
		return held[char]
	end
	local sword = LegendKit.weapon(char, {
		{ name = "AegisSword", off = SWORD_OFF, props = { Material = Enum.Material.Metal, Color = WHITE } },
		{ name = "AegisSwordEdge", off = EDGE_OFF, props = { Material = Enum.Material.Neon, Color = GOLD } },
	}, {
		scale = 1,
		colors = COLORS,
		life = 12,
	})
	-- the wings are warm gold feathers, with a glowing gold shimmer layer over them
	local WING_GLOW =
		{ Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(236, 196, 120), Reflectance = 0.15 }
	local WING_SHIMMER = { Material = Enum.Material.ForceField, Color = GOLD }
	local wings = LegendKit.body(char, {
		{
			name = "AegisWingL",
			off = WING_L_OFF,
			at = "back",
			side = 0,
			spread = 0,
			beat = 0.02,
			rest = WING_REST,
			grow = 0.5,
			props = WING_GLOW,
		},
		{
			name = "AegisWingL",
			off = WING_L_OFF,
			at = "back",
			side = 0,
			spread = 0,
			beat = 0.02,
			rest = WING_REST,
			grow = 0.5,
			props = WING_SHIMMER,
		},
		{
			name = "AegisWingR",
			off = WING_R_OFF,
			at = "back",
			side = 0,
			spread = 0,
			beat = 0.02,
			rest = WING_REST,
			grow = 0.5,
			props = WING_GLOW,
		},
		{
			name = "AegisWingR",
			off = WING_R_OFF,
			at = "back",
			side = 0,
			spread = 0,
			beat = 0.02,
			rest = WING_REST,
			grow = 0.5,
			props = WING_SHIMMER,
		},
	}, { life = 12 })
	table.insert(wings.extra, LegendKit.tint(char, Color3.fromRGB(255, 236, 190), 0.85, GOLD, 12))
	local h = { sword = sword, shield = makeShield(char), wings = wings }
	held[char] = h
	return h
end

local function endHeld(char: Instance, style: string)
	local h = held[char]
	held[char] = nil
	if h then
		h.sword:remove(style)
		h.shield:remove(style)
		h.wings:remove(style, COLORS)
	end
end

-- ===== charge =====

function AegisSanctum.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	makeHeld(char)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	LegendKit.sfx("AegisForm", root or char)
	if root then
		Kit.floorLight(root.Position - Vector3.new(0, 3, 0), GOLD, 12, 2, windUp + 0.3)
		for _, name in ipairs({ "RightHand", "LeftHand" }) do
			local hand = char:FindFirstChild(name) :: BasePart?
			if hand then
				local e = Common.emitter(hand, {
					Texture = Common.Tex.Sparkle,
					Color = ColorSequence.new(WHITE, GOLD),
					Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
					Lifetime = NumberRange.new(0.4, 0.7),
					Speed = NumberRange.new(1, 3),
					SpreadAngle = Vector2.new(180, 180),
					Rate = 30,
				})
				task.delay(windUp, function()
					e.Enabled = false
					Common.cleanup(e, 1)
				end)
			end
		end
	end
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				endHeld(char, "fade")
				LegendKit.endAnim(char, 0.25)
			end
		end,
	}
end

-- ===== the dome =====

local domes: { [Instance]: any } = {}

function AegisSanctum.rise(data)
	local char: Model = data.caster
	local center: Vector3 = data.center
	local r: number = data.radius
	if char then
		LegendKit.startAnim(char, clip(), cfg().WindUp)
		makeHeld(char)
	end
	local old = domes[char]
	if old then
		old.remove(0.1)
	end
	local glass = LegendKit.meshPart("AegisDome", { Material = Enum.Material.Neon, Color = PALE, Transparency = 0.86 })
	local shimmer = LegendKit.meshPart("AegisDome", { Material = Enum.Material.ForceField, Color = WHITE })
	local inner = LegendKit.meshPart("AegisDome", { Material = Enum.Material.Neon, Color = SKY, Transparency = 0.93 })
	local frame = LegendKit.meshPart("AegisDomeFrame", { Material = Enum.Material.Neon, Color = GOLD })
	local pieces = {
		{ part = glass, size = glass.Size * r },
		{ part = shimmer, size = shimmer.Size * r * 1.004 },
		{ part = inner, size = inner.Size * r * 0.985 },
		{ part = frame, size = frame.Size * r },
	}
	local life = data.riseTime + data.holdTime + 2
	for _, pc in ipairs(pieces) do
		Common.cleanup(pc.part, life)
	end
	local edge = LegendKit.ring(center + Vector3.new(0, 0.1, 0), r, 0.5, GOLD, 0.15)
	local light = Kit.floorLight(center + Vector3.new(0, 2, 0), GOLD, r * 2.2, 2.5, data.riseTime + data.holdTime + 0.3)
	LegendKit.sfx("AegisGong", center)
	LegendKit.sfx("AegisRise", center)
	LegendKit.sfx("AegisHum", center, data.riseTime)
	Mesh.play("ShockRing", {
		cf = Mesh.up(center + Vector3.new(0, 0.3, 0)),
		scale = 1.5,
		grow = r / 1.5,
		time = 0.45,
		color = WHITE,
		colorTo = GOLD,
	})
	Mesh.play("ShockWall", {
		cf = Mesh.up(center),
		scale = Vector3.new(r / 1.35, 2.5, r / 1.35),
		grow = Vector3.new(1, 2.2, 1),
		time = 0.5,
		color = GOLD,
		colorTo = WHITE,
		alpha = { 0.3, 1 },
	})
	local _, a = Common.anchor(CFrame.new(center + Vector3.new(0, 1, 0)), 2)
	Kit.sparks(a, 30, { color = GOLD, core = WHITE })
	if near(center, r * 3) then
		LegendKit.shake(0.45, 0.35)
	end

	local d = { glow = 0, flash = 0, alive = true }
	domes[char] = d
	local t0 = os.clock()
	local hold = data.riseTime + data.holdTime
	function d.remove(time: number)
		if not d.alive then
			return
		end
		d.alive = false
		Kit.fade({ glass, shimmer, inner, frame }, time)
		Kit.fade(edge, time)
	end
	Kit.every(function(dt)
		if not d.alive or not frame.Parent then
			return false
		end
		local t = os.clock() - t0
		-- rising: up out of the ground and a little outward
		local k = math.clamp(t / data.riseTime, 0, 1)
		local up = 1 - (1 - k) ^ 3
		local wide = 0.85 + 0.15 * up
		local turn = CFrame.Angles(0, t * 0.12, 0)
		for _, pc in ipairs(pieces) do
			local sz = Vector3.new(pc.size.X * wide, pc.size.Y * math.max(up, 0.03), pc.size.Z * wide)
			pc.part.Size = sz
			pc.part.CFrame = CFrame.new(center + Vector3.new(0, sz.Y / 2, 0)) * turn
		end
		-- a hit on the glass flashes it; the warning glow climbs to the burst
		d.flash = math.max(0, d.flash - dt * 4)
		local g = d.glow
		local wave = 0.5 + 0.5 * math.sin(t * 5)
		glass.Color = PALE:Lerp(WHITE, math.clamp(0.3 * wave + g + d.flash, 0, 1))
		glass.Transparency = 0.86 - 0.3 * g - 0.3 * d.flash - 0.04 * wave
		inner.Transparency = 0.93 - 0.25 * g - 0.3 * d.flash
		inner.Color = SKY:Lerp(GOLD, g)
		frame.Color = GOLD:Lerp(WHITE, g)
		return t < hold + 1
	end)
	d.light = light
end

function AegisSanctum.shove(data)
	for _, v in ipairs(data.victims or {}) do
		Kit.hitOverlay(v, GOLD, 0.35)
		local vr = v:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vr then
			LegendKit.sfx("HitBody", vr.Position)
		end
	end
end

-- an enemy spell stopped on the glass (DeflectService.deflected, DomeFx)
function AegisSanctum.stop(data)
	local d = domes[data.caster]
	if d then
		d.flash = 1
	end
	local point: Vector3 = data.point
	local c = data.caster and data.caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	local n = if c then (point - c.Position) else Vector3.yAxis
	if n.Magnitude < 1e-3 then
		n = Vector3.yAxis
	end
	Mesh.play("HexPanel", {
		cf = CFrame.lookAt(point, point + n.Unit),
		scale = 1.3,
		grow = 1.6,
		time = 0.4,
		color = WHITE,
		colorTo = GOLD,
		hold = 0.2,
	})
	local _, a = Common.anchor(CFrame.new(point), 1)
	Kit.starFlash(a, GOLD, 4, 2)
	Kit.sparks(a, 12, { color = GOLD, core = WHITE })
	LegendKit.sfx("AegisBlock", point)
end

function AegisSanctum.glow(data)
	local d = domes[data.caster]
	local center = data.caster and data.caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	if center then
		LegendKit.sfx("AegisHum", center.Position)
	end
	if not d then
		return
	end
	local t0 = os.clock()
	local time = cfg().GlowTime
	Kit.every(function()
		if not d.alive then
			return false
		end
		local k = math.clamp((os.clock() - t0) / time, 0, 1)
		d.glow = k * k
		return k < 1
	end)
end

function AegisSanctum.fizzle(data)
	local d = domes[data.caster]
	domes[data.caster] = nil
	if d then
		d.remove(0.4)
	end
	endHeld(data.caster, "fade")
end

function AegisSanctum.burst(data)
	local char: Model = data.caster
	local center: Vector3 = data.center
	local r: number = data.radius
	local reach: number = data.burstRadius
	local d = domes[char]
	domes[char] = nil
	if d then
		d.remove(0.08)
	end
	if char then
		LegendKit.startAnim(char, clip(), clip().burstAt)
		task.delay(0.35, function()
			endHeld(char, "shatter")
			LegendKit.aura(char, GOLD, WHITE, 3)
		end)
	end
	LegendKit.sfx("AegisShatter", center)
	LegendKit.sfx("AegisBoom", center)
	-- the glass flies outward from the dome's surface
	local budget = Kit.budget.count(44)
	for i = 1, budget do
		local a = (i / budget) * math.pi * 2 * 3.7 + math.random() * 0.4
		local el = math.asin(math.random() ^ 0.7)
		local nrm = Vector3.new(math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el))
		local p = center + nrm * r
		Mesh.play("AegisShard", {
			cf = CFrame.new(p) * Mesh.randomTurn(),
			scale = 1.2 + math.random() * 1.4,
			time = 1.1 + math.random() * 0.5,
			color = if i % 3 == 0 then WHITE else GOLD,
			colorTo = SKY,
			vel = nrm * (30 + math.random() * 35) + Vector3.new(0, 10, 0),
			gravity = 70,
			drag = 0.6,
			spin = Vector3.new(math.random() * 10, math.random() * 8, math.random() * 6),
			hold = 0.4,
		})
	end
	Mesh.play("ShockRing", {
		cf = Mesh.up(center + Vector3.new(0, 0.4, 0)),
		scale = r / 1.5 * 0.6,
		grow = reach / (r * 0.6) * 1.05,
		time = 0.5,
		color = WHITE,
		colorTo = GOLD,
	})
	Mesh.play("HexDome", {
		cf = Mesh.up(center),
		scale = r / 1,
		grow = reach / r,
		time = 0.35,
		color = WHITE,
		colorTo = SKY,
		alpha = { 0.4, 1 },
		hold = 0.1,
	})
	Mesh.play("LightRays", {
		cf = Mesh.up(center + Vector3.new(0, 0.2, 0)),
		scale = reach / 2,
		time = 0.8,
		color = GOLD,
		colorTo = WHITE,
		hold = 0.2,
	})
	local _, a = Common.anchor(CFrame.new(center + Vector3.new(0, r * 0.4, 0)), 2)
	Kit.starFlash(a, WHITE, 18, 3)
	Kit.sparks(a, 50, { color = GOLD, core = WHITE })
	Kit.floorLight(center + Vector3.new(0, 2, 0), WHITE, reach * 2.2, 6, 0.7)
	for _, v in ipairs(data.victims or {}) do
		Kit.hitOverlay(v, WHITE, 0.45)
	end
	if near(center, reach * 3) then
		LegendKit.shake(0.8, 0.45)
	end
end

return AegisSanctum
