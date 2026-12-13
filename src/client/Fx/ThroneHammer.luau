-- Throne Hammer look (Legendary A4, Angel, warhammer, engage / gap-closer; vault Wizard Legendary Abilities.md
-- "Batch 1", W-069). Server: Forms/ThroneHammer.luau decides every hit; this only draws. OwnSteps: this module draws
-- the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch1.py (asset VfxKitHammer). Colours: gold, white, storm blue lightning.
--
-- charge : storm light gathers over the caster, bolts into the raised hand; the warhammer forms with a thunder crack;
--          broad gold wings and a storm halo turning over the head
-- crouch : the landing ring at the target (gold sigil, lightning crawling round its edge, rings closing in); dust
--          blasting out from the take-off; the caster's own computer flies the body there (same arc as the server)
-- land   : the slam: a white flash, bolts striking round the ring, a shockwave racing from the centre to the edge,
--          cracks, rubble and a scorched sigil left on the ground (LeftoverStay); the hammer and wings break into light
-- stun   : a stunned body crackles with lightning while its legs are locked

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Hammer

local ThroneHammer = { OwnSteps = true }

local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 206, 110)
local DEEPGOLD = Color3.fromRGB(196, 146, 52)
local STORM = Color3.fromRGB(120, 175, 255)
local STEEL = Color3.fromRGB(210, 216, 228)

local HAMMER = {
	{
		name = "HammerHaft",
		off = Vector3.new(0, 1.325, 0),
		props = { Material = Enum.Material.Metal, Color = DEEPGOLD },
	},
	{
		name = "HammerHead",
		off = Vector3.new(0, 5.2932, 0),
		props = { Material = Enum.Material.Metal, Color = STEEL },
	},
	{
		name = "HammerTrim",
		off = Vector3.new(0, 4.95, 0),
		props = { Material = Enum.Material.Neon, Color = GOLD },
	},
}
local COLORS = { shard = GOLD, core = WHITE }

local function cfg()
	return Config.Spells.List.ThroneHammer
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

-- Where the body is k (0..1) of the way through the flight: the same formula as the server (Forms/ThroneHammer.luau)
local function pathAt(from: Vector3, land: Vector3, apex: number, k: number): Vector3
	local e = k * k * (3 - 2 * k) * 0.35 + k * 0.65
	local flat = from:Lerp(land, e)
	local top = math.max(from.Y, land.Y) + apex
	local y = from.Y + (land.Y - from.Y) * e + (top - (from.Y + land.Y) / 2) * 4 * e * (1 - e)
	return Vector3.new(flat.X, y, flat.Z)
end

local hammers: { [Instance]: any } = {}
local wings: { [Instance]: any } = {}

local function makeHammer(char: Model)
	if hammers[char] then
		return hammers[char]
	end
	local h = LegendKit.weapon(char, HAMMER, {
		scale = Clip.SCALE,
		colors = COLORS,
		onFrame = function(w, t)
			local trim = w.byName.HammerTrim
			if trim then
				trim.part.Color = GOLD:Lerp(WHITE, 0.4 + 0.4 * math.sin(t * 10))
			end
			-- lightning crawling over the head now and then
			local head = w.byName.HammerHead
			if head and math.random() < 0.08 then
				local cf = head.part.CFrame
				local sz = head.part.Size
				local p0 = (cf * CFrame.new(0, (math.random() - 0.5) * sz.Y, -sz.Z / 2)).Position
				local p1 = (cf * CFrame.new(0, (math.random() - 0.5) * sz.Y, sz.Z / 2)).Position
				Common.arc(p0, p1, STORM, 0.08, 0.08, 0.5, 3)
			end
		end,
	})
	hammers[char] = h
	return h
end

local function removeHammer(char: Instance, style: string)
	local h = hammers[char]
	hammers[char] = nil
	if h then
		h:remove(style)
	end
end

local function makeWings(char: Model)
	if wings[char] then
		return
	end
	local wingProps = { Material = Enum.Material.Neon, Color = GOLD, Transparency = 0.1 }
	wings[char] = LegendKit.body(char, {
		{
			name = "HammerWingL",
			off = Vector3.new(-3.2049, 0.3037, 0.2631),
			at = "back",
			side = -1,
			scale = 1,
			spread = 0.25,
			props = wingProps,
		},
		{
			name = "HammerWingR",
			off = Vector3.new(3.2049, 0.3037, 0.2631),
			at = "back",
			side = 1,
			scale = 1,
			spread = 0.25,
			props = wingProps,
		},
		{
			name = "HammerHalo",
			off = Vector3.new(0, 1.15, 0.15),
			at = "head",
			scale = 0.6,
			spin = 2.5,
			rest = CFrame.Angles(math.rad(-10), 0, 0),
			props = { Material = Enum.Material.Neon, Color = STORM },
		},
	}, { life = 9 })
end

local function removeWings(char: Instance)
	local h = wings[char]
	wings[char] = nil
	if h then
		h:remove("shatter", COLORS)
	end
end

function ThroneHammer.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = LegendKit.isMine(char)
	local lod = if root then Kit.budget.lod(root.Position, mine) else 1
	local tint = LegendKit.tint(char, GOLD, 0.88, GOLD, windUp + 5)
	local alive = true
	if root then
		-- a dim storm glow overhead, bolts down into the raised hand
		local _, att = Common.anchor(root.CFrame + Vector3.new(0, 16, 0), windUp + 1)
		local cloud = Common.emitter(att, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(Color3.fromRGB(60, 70, 100)),
			LightEmission = 0,
			Size = Common.nseq({ { 0, 4 }, { 1, 8 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 20),
			Rate = math.floor(16 * math.clamp(lod, 0.3, 1)),
		})
		task.delay(windUp, function()
			cloud.Enabled = false
		end)
		local nextBolt = windUp * 0.1
		Kit.every(function(_dt, t)
			if not alive or not char.Parent then
				return false
			end
			if t >= nextBolt then
				nextBolt = t + 0.16 - 0.08 * math.clamp(t / windUp, 0, 1)
				local h = char:FindFirstChild("RightHand") :: BasePart?
				if h then
					local top = root.Position + Vector3.new((math.random() - 0.5) * 6, 16, (math.random() - 0.5) * 6)
					LegendKit.bolt(top, h.Position, STORM, { width = 0.25, life = 0.1, branches = 1 })
				end
			end
			return t < windUp
		end)
	end
	local formed = false
	local function form()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeHammer(char)
		makeWings(char)
		local h = char:FindFirstChild("RightHand") :: BasePart?
		if h then
			local _, a = Common.anchor(CFrame.new(h.Position), 1.5)
			Kit.starFlash(a, GOLD, 10, 2)
			Kit.sparks(a, 28, { color = STORM, core = WHITE })
			LegendKit.bolt(h.Position + Vector3.new(0, 40, 0), h.Position, STORM, { width = 0.7, life = 0.22 })
			LegendKit.sfx("HammerThunder", h)
			if mine then
				LegendKit.shake(0.5, 0.3)
			end
		end
	end
	task.delay(windUp * 0.65, form)
	return {
		stop = function(cancelled: boolean)
			alive = false
			if cancelled then
				formed = true
				removeHammer(char, "fade")
				removeWings(char)
				LegendKit.endAnim(char, 0.25)
				tint:Destroy()
			else
				form()
				task.delay(cfg().CrouchTime + cfg().FlightTime + 0.8, function()
					if tint.Parent then
						Common.tween(tint, 0.4, { FillTransparency = 1, OutlineTransparency = 1 })
						Common.cleanup(tint, 0.5)
					end
				end)
			end
		end,
	}
end

-- ===== crouch: the landing ring; the leap =====

local rings: { [string]: any } = {}

function ThroneHammer.crouch(data)
	local s = cfg()
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.ground
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local crouch: number = data.crouch
	local flight: number = data.flight
	local mine = LegendKit.isMine(char)
	local lod = Kit.budget.lod(point, mine)
	local total = crouch + flight
	local ring = LegendKit.circle(point, normal, r, {
		sigil = "HammerSigil",
		color = GOLD,
		core = WHITE,
		dark = Color3.fromRGB(30, 24, 10),
		life = total + 0.1,
		every = 0.3,
		spin = -0.7,
	})
	rings[key] = ring
	-- lightning crawling round the ring's edge
	Kit.every(function(_dt, t)
		if t > total then
			return false
		end
		if math.random() < 0.35 * lod then
			local a = math.random() * math.pi * 2
			local b = a + 0.3 + math.random() * 0.4
			Common.arc(
				point + Vector3.new(math.cos(a) * r, 0.3, math.sin(a) * r),
				point + Vector3.new(math.cos(b) * r, 0.3, math.sin(b) * r),
				STORM,
				0.12,
				0.12,
				1,
				4
			)
		end
		return true
	end)
	if not char then
		return
	end
	LegendKit.startAnim(char, clip(), s.WindUp)
	makeHammer(char)
	makeWings(char)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and mine then
		task.delay(crouch, function()
			if not root.Parent then
				return
			end
			LegendKit.moveBody(root, flight, function(t)
				return pathAt(data.start, data.land, data.apex, math.clamp(t / flight, 0, 1))
			end, data.dir, "ThroneHammerVelocity")
		end)
		LegendKit.cinematic("ThroneHammerCam", total + 1.4, function(t)
			local k
			if t < crouch + flight then
				k = math.clamp(t / (crouch + flight * 0.6), 0, 1)
			else
				k = 1 - math.clamp((t - total) / 1.4, 0, 1)
			end
			k = k * k * (3 - 2 * k)
			return CFrame.new(0, 4 * k, 10 * k)
		end)
	end
	-- the take-off: a dust blast and a wind roar; light trailing off the wings and hammer
	task.delay(crouch, function()
		local start: Vector3 = data.start
		LegendKit.sfx("HammerWind", start)
		local g = Ground.find(start, Vector3.yAxis, 8)
		if g then
			local up = Mesh.up(g.position + Vector3.new(0, 0.2, 0), g.normal)
			Mesh.play("ShockRing", { cf = up, scale = 1.5, grow = 4, time = 0.4, color = WHITE, alpha = { 0.4, 1 } })
			Common.smoke(Common.anchor(CFrame.new(g.position), 2), 10, g.color or Color3.fromRGB(150, 140, 120), {
				Speed = NumberRange.new(10, 18),
			})
			Ground.crack(g.position, g.normal, 6, { life = 2 })
		end
		local w = hammers[char]
		local head = w and w.byName.HammerHead
		if head then
			local slash = Instance.new("Trail")
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, 0, -1.2)
			a0.Parent = head.part
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, 0, 1.2)
			a1.Parent = head.part
			slash.Attachment0 = a0
			slash.Attachment1 = a1
			slash.Color = ColorSequence.new(WHITE, GOLD)
			slash.Transparency = NumberSequence.new(0.3, 1)
			slash.LightEmission = 1
			slash.Lifetime = 0.2
			slash.Parent = head.part
		end
	end)
end

-- ===== land: the slam =====

function ThroneHammer.land(data)
	local char: Model = data.caster
	local key = LegendKit.key(data)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local waveTime: number = data.waveTime
	local stay: number = data.stay or 4
	local mine = LegendKit.isMine(char)
	local budget = Kit.budget.new(point, mine)
	local lod = Kit.budget.lod(point, mine)
	local ring = rings[key]
	rings[key] = nil
	if ring then
		ring:finish(0.1)
	end
	if char then
		LegendKit.startAnim(char, clip(), clip().landAt)
	end
	LegendKit.sfx("HammerClang", point)
	LegendKit.sfx("HammerThunder", point, 0.05)
	local up = Mesh.up(point + normal * 0.2, normal)
	local _, a = Common.anchor(CFrame.new(point + normal * 1), 3)
	Kit.starFlash(a, GOLD, r * 1.6, 3)
	Common.burst(a, 1, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(WHITE, GOLD),
		Size = Common.nseq({ { 0, r * 0.6 }, { 1, r * 2.2 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3),
		Speed = NumberRange.new(0),
	})
	Kit.sparks(a, Kit.budget.count(50, lod), { color = GOLD, core = WHITE, speed = { 40, 90 } })
	-- the wave: a gold shock front racing to the edge in waveTime, a blue ring behind it
	local grow = r * 2 / 2.2 -- (ShockRing / ShockFront are about 2.2 studs across at scale 1)
	Mesh.play("ShockFront", {
		cf = up,
		scale = 1,
		grow = grow,
		growEase = "linear",
		time = waveTime + 0.15,
		color = WHITE,
		colorTo = GOLD,
		alpha = { 0.1, 0.9 },
		hold = 0.6,
	})
	Mesh.play("ShockRing", { cf = up, scale = 1, grow = grow * 1.05, time = waveTime + 0.3, color = STORM, hold = 0.5 })
	Mesh.play("JaggedRing", { cf = up, scale = r * 0.35, grow = 1.4, time = 0.5, color = STORM, alpha = { 0.2, 1 } })
	Mesh.play("Crater", {
		cf = up,
		scale = r * 0.22,
		time = stay,
		color = Color3.fromRGB(70, 62, 50),
		material = Enum.Material.Slate,
		alpha = { 0, 1 },
		hold = 0.85,
	})
	-- bolts striking round the ring as the wave reaches it
	for i = 1, 6 do
		task.delay(waveTime * (0.4 + 0.1 * i), function()
			local ang = i / 6 * math.pi * 2 + math.random() * 0.4
			local p = point + Vector3.new(math.cos(ang), 0, math.sin(ang)) * r * (0.7 + math.random() * 0.3)
			LegendKit.bolt(p + Vector3.new(0, 45, 0), p, STORM, { width = 0.45, life = 0.18, branches = 1 })
		end)
	end
	Ground.impact(point, normal, r * 0.5, { life = stay, tint = GOLD })
	Kit.floorLight(point, GOLD, r * 2.5, 5, 1, { budget = budget })
	-- the scorched sigil left behind, fading
	local mark = LegendKit.meshPart("HammerSigil", { Material = Enum.Material.Neon, Color = GOLD, Transparency = 0.3 })
	mark.Size = Vector3.new(r * 1.6, 0.06, r * 1.6)
	mark.CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(-math.pi / 2, 0, 0) + normal * 0.06
	Kit.fade(mark, stay, { delay = 0.3 })
	local cam = workspace.CurrentCamera
	if mine then
		LegendKit.shake(1.4, 0.6)
	elseif cam and (cam.CFrame.Position - point).Magnitude < r * 5 then
		LegendKit.shake(0.9, 0.4)
	end
	if char then
		task.delay(0.75, function()
			removeHammer(char, "shatter")
			removeWings(char)
			LegendKit.aura(char, GOLD, STORM, 3)
		end)
	end
end

-- a stunned body crackles while its legs are locked
function ThroneHammer.stun(data)
	local victim: Model = data.victim
	local time: number = data.time or 1
	if not victim then
		return
	end
	Kit.hitOverlay(victim, STORM, 0.4)
	Kit.every(function(_dt, t)
		local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if t > time or not root then
			return false
		end
		if math.random() < 0.35 then
			local p0 = root.Position
				+ Vector3.new(math.random() - 0.5, math.random() * 2 - 1.5, math.random() - 0.5) * 2
			local p1 = p0 + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3
			Common.arc(p0, p1, STORM, 0.08, 0.08, 0.6, 3)
		end
		return true
	end)
end

return ThroneHammer
