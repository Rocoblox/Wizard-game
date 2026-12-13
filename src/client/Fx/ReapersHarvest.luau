-- Reaper's Harvest look (Legendary D1, Demon, war scythe, group pull; vault Wizard Legendary Abilities.md
-- "Legendary 2", W-063 – W-068). Server: Forms/ReaperHarvest.luau decides every hit; this only draws. OwnSteps: this
-- module draws the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_reaper.py (asset VfxKitReaper), in ReplicatedStorage.Assets.VfxMeshes.
-- Colours: black smoke, black iron, deep crimson, ember orange (no pink; menacing but no gore, kids' game).
--
-- charge : black smoke and ember sparks spiral up out of a crack under the caster into the right hand; the black-
--          iron war scythe hardens there (veins and edge white-hot, cooling to ember)
-- rise   : the demon form: smoke wings unfurl, horns, ember eyes, a dark outline, smoke streaming off the body; the
--          caster's own computer lifts the body; every screen draws the dark circle (crimson rune ring, its teeth
--          pointing inward, turning inward), a darkened floor, rings closing to the centre, ash and crimson wisps
--          spiralling in, a black vortex over the caster; the world dims; the caster's camera pulls back
-- sweep  : the full-turn sweep: crimson crescents round the caster, a wall of smoke and fire closing from the edge to
--          the centre, the scythe trailing fire
-- yank   : a yanked body: a crimson tether to the centre, a smoke puff, a chain rattle
-- reap   : the scythe driven into the ground: a black + crimson burst, a ring of black thorns erupting, the ash
--          spiral and red cracks left on the ground (LeftoverStay), the scythe crumbles to ash, the wings smoke away
-- victim : the reaped body flashes crimson

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendAnim = require(script.Parent.Parent.LegendAnim)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Reaper = LegendClips.Reaper

local ReapersHarvest = { OwnSteps = true }

local CRIMSON = Color3.fromRGB(178, 20, 26)
local DEEP = Color3.fromRGB(96, 8, 12)
local EMBER = Color3.fromRGB(255, 96, 30)
local HOT = Color3.fromRGB(255, 196, 120) -- white-hot iron
local SMOKE = Color3.fromRGB(20, 16, 18)
local ASH = Color3.fromRGB(86, 80, 78)
local IRON = Color3.fromRGB(34, 31, 35)
local SCORCH = Color3.fromRGB(30, 18, 16)

-- offsets of each part from its group origin (VfxKitReaper.json "groups", Roblox axes, studs at scale 1)
local SCYTHE = {
	{ name = "ReaperShaft", off = Vector3.new(0, 1.2168, 0.1141), kind = "iron" },
	{ name = "ReaperBlade", off = Vector3.new(0, 5.4685, -2.5), kind = "iron" },
	{ name = "ReaperEdge", off = Vector3.new(0, 4.9965, -2.5679), kind = "edge" },
	{ name = "ReaperVeins", off = Vector3.new(0.0126, 1.4295, 0.0038), kind = "vein" },
}
local WINGS = {
	{ name = "ReaperWingL", off = Vector3.new(-3.1721, 1.2303, 0.4694), side = -1 },
	{ name = "ReaperWingR", off = Vector3.new(3.1721, 1.2303, 0.4694), side = 1 },
}
local HORNS_OFF = Vector3.new(-0.0009, 0.8845, 0.3163)
local SCALE = Reaper.SCALE
local WING_SCALE = 1.05
local HORN_SCALE = 0.8

local function cfg()
	return Config.Spells.List.ReapersHarvest
end

local function el()
	return Config.Spells.Elements.Shadow
end

local casts: { [string]: { stop: () -> () } } = {}
type Piece = { part: BasePart, off: Vector3, size: Vector3 }
local scythes: { [Instance]: { pieces: { Piece }, alive: boolean, trail: Trail?, fire: ParticleEmitter? } } = {}
local anims: { [Instance]: any } = {}
local grips: { [Instance]: { grip: number, turn: number, at: number } } = {}
local demons: { [Instance]: { pieces: { Piece }, alive: boolean, extra: { Instance } } } = {}

local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function isMine(char: Instance?): boolean
	local p = Players.LocalPlayer
	return p ~= nil and char ~= nil and char == p.Character
end

-- same path as the server (Forms/ReaperHarvest.pathAt)
local function pathAt(from: Vector3, top: Vector3, land: Vector3, s, t: number): Vector3
	if t <= s.RiseTime then
		local k = t / s.RiseTime
		k = 1 - (1 - k) ^ 3
		return from:Lerp(top, k)
	end
	t -= s.RiseTime
	if t <= s.HoverTime then
		return top + Vector3.new(0, 0.5 * math.sin(t / s.HoverTime * math.pi * 2), 0)
	end
	t -= s.HoverTime
	if t <= s.SweepTime then
		return top
	end
	t -= s.SweepTime
	local k = math.clamp(t / (s.ReapDelay * 0.8), 0, 1)
	return top:Lerp(land, k * k)
end

local function flightTime(s): number
	return s.RiseTime + s.HoverTime + s.SweepTime + s.ReapDelay
end

local function reapTime(s): number
	return s.WindUp + flightTime(s)
end

local function meshPart(name: string, props): BasePart
	local p = Mesh.clone(name, props)
	if p then
		return p
	end
	return Common.part({ Size = Vector3.one, Color = props.Color or CRIMSON, Material = props.Material })
end

-- play `name` at `at` after `delay` s (skipped if `at` is a part that has gone)
local function sfx(name: string, at: Vector3 | Instance, delay: number?)
	if not delay or delay <= 0 then
		return Common.sound(name, at)
	end
	task.delay(delay, function()
		if typeof(at) == "Instance" and not at.Parent then
			return
		end
		Common.sound(name, at)
	end)
	return nil
end

local swells: { [Instance]: Sound } = {}

-- a puff of black smoke (self-lit so it reads in the dimmed world)
local function smokePuff(at: Vector3, n: number, size: number, budget)
	Kit.flipBurst(at, "SmokeRoll", n, {
		Color = ColorSequence.new(SMOKE),
		Size = Common.nseq({ { 0, size }, { 1, size * 2.2 } }),
		Lifetime = NumberRange.new(0.7, 1.2),
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(180, 180),
	}, { budget = budget })
end

-- ===== the scythe =====

local function handFrame(char: Model): CFrame?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if not hand then
		return nil
	end
	local g = grips[char]
	if g and os.clock() - g.at < 0.25 then
		return Reaper.scytheFrame(hand.CFrame, g.grip, g.turn)
	end
	return Reaper.scytheFrame(hand.CFrame, -90, 180)
end

-- ash flakes falling off a set of points, and a few embers
local function ashFall(pts: { Vector3 }, lod: number)
	local n = math.max(4, math.floor(#pts * math.clamp(lod, 0.3, 1)))
	for i = 1, n do
		local p0 = pts[((i - 1) % #pts) + 1]
		local flake = Common.part({
			Size = Vector3.new(0.25, 0.03, 0.18) * (0.6 + math.random()),
			Color = if math.random() < 0.25 then EMBER else ASH,
			Material = if math.random() < 0.25 then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			CFrame = CFrame.new(p0) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
		})
		local vel = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 6
		local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 8
		local life = 1 + math.random() * 0.8
		local pos, rot = p0, flake.CFrame - flake.Position
		Kit.every(function(dt, t)
			if not flake.Parent then
				return false
			end
			if t >= life then
				flake:Destroy()
				return false
			end
			vel = vel * (1 - 2 * dt) + Vector3.new(0, -4 * dt, 0)
			pos += vel * dt
			rot = rot * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
			flake.CFrame = CFrame.new(pos) * rot
			flake.Transparency = math.clamp((t / life - 0.5) * 2, 0, 1)
			return true
		end)
		Common.cleanup(flake, life + 0.3)
	end
end

local function removeScythe(char: Instance, crumble: boolean)
	local sc = scythes[char]
	if not sc then
		return
	end
	scythes[char] = nil
	sc.alive = false
	if sc.fire then
		sc.fire.Enabled = false
	end
	if not crumble then
		for _, pc in ipairs(sc.pieces) do
			Kit.fade(pc.part, 0.2)
		end
		return
	end
	-- the iron crumbles to ash from the blade down: grey, then gone, flakes falling
	local pts = {}
	for _, pc in ipairs(sc.pieces) do
		local cf, sz = pc.part.CFrame, pc.part.Size
		for _ = 1, 6 do
			table.insert(
				pts,
				(cf * CFrame.new(
					(math.random() - 0.5) * sz.X,
					(math.random() - 0.5) * sz.Y,
					(math.random() - 0.5) * sz.Z
				)).Position
			)
		end
	end
	local mid = sc.pieces[1].part.Position
	ashFall(pts, Kit.budget.lod(mid, isMine(char)))
	sfx("ReaperCrumble", mid)
	for i, pc in ipairs(sc.pieces) do
		local p = pc.part
		task.delay((#sc.pieces - i) * 0.05, function()
			if p.Parent then
				p.Material = Enum.Material.Slate
				Common.tween(p, 0.25, { Color = ASH })
				Kit.fade(p, 0.45, { delay = 0.1 })
			end
		end)
	end
end

local function makeScythe(char: Model)
	removeScythe(char, false)
	local frame = handFrame(char)
	if not frame then
		return
	end
	local sc = { pieces = {}, alive = true }
	for _, d in ipairs(SCYTHE) do
		local props = if d.kind == "iron"
			then { Material = Enum.Material.Metal, Color = IRON, Reflectance = 0.1 }
			else { Material = Enum.Material.Neon, Color = HOT } -- edge + veins: white-hot, cooling to ember
		local p = meshPart(d.name, props)
		local size = p.Size * SCALE
		p.Size = size * 0.2
		p.CFrame = frame * CFrame.new(d.off * SCALE)
		table.insert(sc.pieces, { part = p, off = d.off * SCALE, size = size, kind = d.kind } :: any)
		Common.cleanup(p, 9)
	end
	scythes[char] = sc
	local blade = sc.pieces[2]
	local edge = sc.pieces[3].part
	local veins = sc.pieces[4].part
	local l = Instance.new("PointLight")
	l.Color = EMBER
	l.Range = 11
	l.Brightness = 1.4
	l.Shadows = false
	l.Parent = blade.part
	-- small flames licking off the edge, embers and a thin smoke off the blade
	sc.fire = Common.emitter(edge, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(HOT, EMBER),
		Size = Common.nseq({ { 0, 0.45 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.25, 0.45),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, 6, 0),
		SpreadAngle = Vector2.new(30, 30),
		Rate = 40,
	})
	local smoke = Common.emitter(blade.part, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(SMOKE),
		LightEmission = 0,
		Size = Common.nseq({ { 0, 0.6 }, { 1, 1.6 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(0.5, 1.5),
		Acceleration = Vector3.new(0, 3, 0),
		Rate = 14,
	})
	local _ = smoke
	-- a ribbon of crimson fire behind the blade (switched on by the rise, off after the reap)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -blade.size.Y * 0.3, blade.size.Z * 0.2)
	a0.Parent = blade.part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, blade.size.Y * 0.2, -blade.size.Z * 0.5)
	a1.Parent = blade.part
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Texture = Common.Tex.Glow
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, HOT),
		ColorSequenceKeypoint.new(0.25, EMBER),
		ColorSequenceKeypoint.new(0.6, CRIMSON),
		ColorSequenceKeypoint.new(1, DEEP),
	})
	trail.Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.5 }, { 1, 1 } })
	trail.LightEmission = 1
	trail.Lifetime = 0.22
	trail.MinLength = 0.05
	trail.FaceCamera = false
	trail.Enabled = false
	trail.Parent = blade.part
	sc.trail = trail
	Kit.every(function(_dt, t)
		if not sc.alive or not char.Parent then
			if sc.alive then
				removeScythe(char, false)
			end
			return false
		end
		local f = handFrame(char)
		-- the iron hardens: grows to full size in 0.18 s, the veins and edge cool from white-hot to ember
		local grow = math.clamp(t / 0.18, 0, 1)
		grow = 1 - (1 - grow) ^ 3
		local cool = math.clamp((t - 0.1) / 0.8, 0, 1)
		for _, pc in ipairs(sc.pieces) do
			pc.part.Size = pc.size * (0.2 + 0.8 * grow)
			if f then
				pc.part.CFrame = f * CFrame.new(pc.off * (0.2 + 0.8 * grow))
			end
		end
		local flick = 0.5 + 0.5 * math.sin(t * 17)
		edge.Color = HOT:Lerp(EMBER, cool * (0.6 + 0.4 * flick))
		veins.Color = HOT:Lerp(EMBER:Lerp(CRIMSON, 0.5 + 0.5 * math.sin(t * 5)), cool)
		return true
	end)
end

-- ===== the body animation (LegendAnim + LegendClips.Reaper), on every client for every caster =====

local function endAnim(char: Instance, blend: number?)
	local h = anims[char]
	anims[char] = nil
	if h and LegendAnim.get(char :: Model) == h then
		h:stop(blend or 0.2)
	end
	if isMine(char) then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.AutoRotate = true
		end
	end
end

local function startAnim(char: Model, at: number)
	local h = anims[char]
	if h and LegendAnim.get(char) == h then
		h:seek(at)
		return
	end
	local clip = Reaper.build(cfg())
	h = LegendAnim.play(char, clip, {
		startAt = at,
		onFrame = function(_frames, _t, ch)
			grips[char] = { grip = ch("grip"), turn = ch("turn"), at = os.clock() }
		end,
	})
	anims[char] = h
	if isMine(char) then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.AutoRotate = false
		end
	end
	task.delay(clip.length - at + 0.1, function()
		if anims[char] == h then
			endAnim(char)
		end
	end)
end

function ReapersHarvest.charge(data, windUp: number)
	local char = data.caster
	if not char then
		return nil
	end
	startAnim(char, 0)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if root and hand then
		local lod = Kit.budget.lod(root.Position, isMine(char))
		local g = Ground.find(root.Position, Vector3.yAxis, 8)
		local floor = if g then g.position else root.Position - Vector3.new(0, 3, 0)
		-- a burning crack under the caster, black smoke pouring up out of it
		Kit.groundMark("magma", floor, Vector3.yAxis, 5, { color = EMBER, core = HOT, dark = SCORCH, life = 2.5 })
		local _, att = Common.anchor(CFrame.new(floor + Vector3.new(0, 0.3, 0)), windUp + 1.5)
		local pour = Common.emitter(att, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(SMOKE),
			LightEmission = 0,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 1),
			Speed = NumberRange.new(4, 8),
			SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Top,
			Rate = math.floor(40 * math.clamp(lod, 0.3, 1)),
		})
		task.delay(windUp * 0.9, function()
			pour.Enabled = false
		end)
		-- smoke ribbons and ember streaks spiralling up from the crack into the hand
		local n = math.floor(12 * math.clamp(lod, 0.3, 1))
		for i = 1, n do
			local a0 = math.random() * math.pi * 2
			local r0 = 2 + math.random() * 2
			local streak = Common.part({
				Size = Vector3.new(0.14, 0.14, 1.8),
				Material = Enum.Material.Neon,
				Color = if i % 3 == 0 then HOT elseif i % 3 == 1 then EMBER else CRIMSON,
			})
			local t0 = windUp * 0.15 * math.random()
			local t1 = windUp * (0.55 + 0.3 * math.random())
			local last = floor
			Kit.every(function(_dt, t)
				if not streak.Parent then
					return false
				end
				local k = math.clamp((t - t0) / (t1 - t0), 0, 1)
				local h = char:FindFirstChild("RightHand") :: BasePart?
				local target = if h then h.Position else hand.Position
				local a = a0 + k * 5
				local r = r0 * (1 - k)
				local p = floor:Lerp(target, k * k) + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				if (p - last).Magnitude > 1e-3 then
					streak.CFrame = CFrame.lookAt(p, p + (p - last))
				end
				last = p
				streak.Transparency = if t < t0 then 1 else 0
				if k >= 1 then
					streak:Destroy()
					return false
				end
				return true
			end)
			Common.cleanup(streak, windUp + 0.5)
		end
		sfx("ReaperChains", root)
		-- the deep swell under the whole cast, sped so it lands on the reap
		local s = cfg()
		local sw = Common.sound("ReaperSwell", root)
		if sw then
			sw.PlaybackSpeed = math.clamp(7.2 / (reapTime(s) + 0.8), 0.6, 2)
			swells[char] = sw
			Common.cleanup(sw, reapTime(s) + 1.5)
		end
	end
	local formed = false
	local function form()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeScythe(char)
		local h = char:FindFirstChild("RightHand") :: BasePart?
		if h then
			local _, a = Common.anchor(CFrame.new(h.Position), 1.5)
			Common.burst(a, 1, {
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(HOT, EMBER),
				Size = Common.nseq({ { 0, 2 }, { 1, 9 } }),
				Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.25),
				Speed = NumberRange.new(0),
			})
			smokePuff(h.Position, 2, 1.5, nil)
			Kit.sparks(a, 24, { color = EMBER, core = HOT })
			sfx("ReaperForge", h)
		end
	end
	task.delay(windUp * 0.85, form)
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				formed = true
				removeScythe(char, false)
				endAnim(char, 0.25)
				local sw = swells[char]
				swells[char] = nil
				if sw and sw.Parent then
					Common.tween(sw, 0.2, { Volume = 0 })
				end
			else
				form()
			end
		end,
	}
end

-- ===== the demon form: wings, horns, eyes, smoke =====

local function torsoFrame(char: Model): CFrame?
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return nil
	end
	return torso.CFrame * CFrame.new(0, 0.35, 0.55)
end

local function removeDemon(char: Instance)
	local d = demons[char]
	if not d then
		return
	end
	demons[char] = nil
	d.alive = false
	-- the wings and horns smoke away
	for _, pc in ipairs(d.pieces) do
		local p = pc.part
		if p.Parent then
			if not (pc :: any).rim then
				smokePuff(p.Position, 1, 2, nil)
			end
			Kit.fade(p, 0.45)
		end
	end
	for _, x in ipairs(d.extra) do
		if x:IsA("BasePart") then
			Kit.fade(x, 0.3)
		elseif x:IsA("ParticleEmitter") then
			x.Enabled = false
			Common.cleanup(x, 2)
		else
			x:Destroy()
		end
	end
end

local function makeDemon(char: Model)
	removeDemon(char)
	local frame = torsoFrame(char)
	if not frame then
		return
	end
	local d = { pieces = {}, alive = true, extra = {} :: { Instance } }
	-- the body darkens: a crimson outline and a smoky black fill; two ember eyes
	local hl = Instance.new("Highlight")
	hl.FillColor = SMOKE
	hl.FillTransparency = 0.45
	hl.OutlineColor = CRIMSON
	hl.OutlineTransparency = 0.1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = char
	hl.Parent = Common.Folder
	table.insert(d.extra, hl)
	Common.cleanup(hl, 9)
	local eyes = {}
	for _, x in ipairs({ -0.2, 0.2 }) do
		local e = Common.part({ Size = Vector3.new(0.24, 0.08, 0.05), Material = Enum.Material.Neon, Color = EMBER })
		table.insert(eyes, { part = e, x = x })
		table.insert(d.extra, e)
		Common.cleanup(e, 9)
	end
	-- smoke streaming off the body (the hooded smoke shape)
	local torso = char:FindFirstChild("UpperTorso") :: BasePart?
	if torso then
		local em = Common.emitter(torso, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(SMOKE),
			LightEmission = 0,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			SpreadAngle = Vector2.new(180, 180),
			Rate = math.floor(12 * math.clamp(Kit.budget.lod(torso.Position, isMine(char)), 0.3, 1)),
		})
		table.insert(d.extra, em)
		local embers = Common.emitter(torso, {
			Texture = Common.Tex.Sparkle,
			Color = ColorSequence.new(EMBER, CRIMSON),
			Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
			Lifetime = NumberRange.new(0.6, 1.1),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 5, 0),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 14,
		})
		table.insert(d.extra, embers)
	end
	for _, w in ipairs(WINGS) do
		local p = meshPart(w.name, { Material = Enum.Material.SmoothPlastic, Color = SMOKE, Transparency = 0.08 })
		local size = p.Size * WING_SCALE
		table.insert(d.pieces, { part = p, off = w.off * WING_SCALE, size = size, side = w.side, wing = true } :: any)
		p.Size = size * 0.15
		Common.cleanup(p, 9)
		-- a faint crimson rim: a slightly larger glowing copy behind
		local rim = meshPart(w.name, { Material = Enum.Material.Neon, Color = DEEP, Transparency = 0.75 })
		table.insert(
			d.pieces,
			{ part = rim, off = w.off * WING_SCALE, size = size * 1.03, side = w.side, wing = true, rim = true } :: any
		)
		rim.Size = size * 0.15
		Common.cleanup(rim, 9)
		-- smoke trailing off the wing
		local em = Common.emitter(p, {
			Texture = Common.Tex.Glow,
			Color = ColorSequence.new(SMOKE),
			LightEmission = 0,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, 3, 0),
			Rate = 10,
		})
		table.insert(d.extra, em)
	end
	local head = char:FindFirstChild("Head") :: BasePart?
	if head then
		local horns = meshPart("ReaperHorns", { Material = Enum.Material.Slate, Color = Color3.fromRGB(42, 30, 28) })
		local size = horns.Size * HORN_SCALE
		table.insert(d.pieces, { part = horns, off = HORNS_OFF * HORN_SCALE, size = size, horns = true } :: any)
		horns.Size = size * 0.3
		Common.cleanup(horns, 9)
	end
	demons[char] = d
	local _, a = Common.anchor(frame, 1.5)
	Common.burst(a, 1, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(CRIMSON),
		Size = Common.nseq({ { 0, 4 }, { 1, 16 } }),
		Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3),
		Speed = NumberRange.new(0),
	})
	smokePuff(frame.Position, 3, 1.8, nil)
	sfx("ReaperWings", (char:FindFirstChild("UpperTorso") or frame.Position) :: any)
	Kit.every(function(_dt, t)
		if not d.alive or not char.Parent then
			if d.alive then
				removeDemon(char)
			end
			return false
		end
		local f = torsoFrame(char)
		if not f then
			return true
		end
		-- unfurl in 0.3 s with an overshoot, then a slow heavy beat
		local k = math.clamp(t / 0.3, 0, 1)
		local open = if k < 1 then 1 - (1 - k) ^ 3 * (1 + 1.8 * k) else 1
		for _, pc in ipairs(d.pieces) do
			local x = pc :: any
			if x.wing then
				local beat = math.sin(t * 4.2) * 0.14
				local sc = math.max(open, 0.15)
				local spin = CFrame.Angles(0, x.side * (0.3 + beat * 0.6), x.side * beat)
				pc.part.Size = pc.size * sc
				pc.part.CFrame = f
					* spin
					* CFrame.new(pc.off * sc + (if x.rim then Vector3.new(0, 0, 0.06) else Vector3.zero))
			elseif x.horns and head and head.Parent then
				local g = math.clamp(t / 0.25, 0, 1)
				pc.part.Size = pc.size * (0.3 + 0.7 * g)
				pc.part.CFrame = head.CFrame * CFrame.new(pc.off * (0.3 + 0.7 * g))
			end
		end
		if head and head.Parent then
			for _, e in ipairs(eyes) do
				e.part.CFrame = head.CFrame * CFrame.new(e.x, 0.1, -0.6)
				e.part.Color = EMBER:Lerp(HOT, 0.5 + 0.5 * math.sin(t * 9))
			end
		end
		return true
	end)
end

-- ===== the caster's camera =====

local shakeUntil, shakeStrength = 0, 0
local function cinematic(total: number, reapAt: number)
	local cam = workspace.CurrentCamera
	local name = "ReapersHarvestCam"
	local t0 = os.clock()
	pcall(RunService.UnbindFromRenderStep, RunService, name)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock() - t0
		if t > total then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local pull
		if t < reapAt then
			pull = math.clamp(t / (reapAt * 0.6), 0, 1)
			pull = pull * pull * (3 - 2 * pull)
		else
			local k = math.clamp((t - reapAt) / (total - reapAt), 0, 1)
			pull = 1 - k * k * (3 - 2 * k)
		end
		-- translation only (the default camera reads its own CFrame's rotation each frame)
		local cf = cam.CFrame * CFrame.new(0, pull * 6, pull * 14)
		local now = os.clock()
		if now < shakeUntil then
			local a = shakeStrength * (shakeUntil - now) / 0.5
			cf *= CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0)
		end
		cam.CFrame = cf
	end)
end

local function shake(strength: number)
	shakeStrength = strength
	shakeUntil = os.clock() + 0.5
	local name = "ReapersHarvestShake"
	pcall(RunService.UnbindFromRenderStep, RunService, name)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local now = os.clock()
		if now >= shakeUntil then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local cam = workspace.CurrentCamera
		local a = shakeStrength * (shakeUntil - now) / 0.5 * 0.5
		cam.CFrame *= CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0)
	end)
end

-- ===== rise: the caster lifts off; the dark circle =====

local function moveOwnBody(root: BasePart, data, s)
	local att = root:FindFirstChild("RootAttachment") :: Attachment?
	if not att then
		return
	end
	local lv = Instance.new("LinearVelocity")
	lv.Name = "ReapersHarvestVelocity"
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	local face = Vector3.new(data.dir.X, 0, data.dir.Z)
	if face.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + face)
	end
	local total = flightTime(s)
	Kit.every(function(dt, t)
		if t >= total or not root.Parent then
			lv:Destroy()
			if root.Parent then
				root.AssemblyLinearVelocity = Vector3.new(0, -10, 0)
			end
			return false
		end
		local a = pathAt(data.start, data.top, data.land, s, t)
		local b = pathAt(data.start, data.top, data.land, s, math.min(t + dt, total))
		lv.VectorVelocity = (b - a) / math.max(dt, 1 / 120) + (a - root.Position) * 8
		return true
	end)
end

-- ash flakes and crimson wisps spiralling in from the edge of the circle to the centre
local function spiralIn(centre: Vector3, normal: Vector3, r: number, time: number, lod: number)
	local every = 0.04 / math.clamp(lod, 0.3, 1)
	local next = 0
	local side = normal:Cross(Vector3.zAxis)
	side = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
	local fwd = normal:Cross(side).Unit
	Kit.every(function(_dt, t)
		if t > time then
			return false
		end
		if t >= next then
			next = t + every
			local a0 = math.random() * math.pi * 2
			local wisp = math.random() < 0.35
			local p = Common.part({
				Size = if wisp then Vector3.new(0.14, 0.14, 2.2) else Vector3.new(0.3, 0.04, 0.22),
				Material = if wisp then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				Color = if wisp then CRIMSON else (if math.random() < 0.3 then EMBER else ASH),
			})
			local life = 0.9 + math.random() * 0.5
			local h0 = 0.3 + math.random() * 2.5
			local last = centre
			Kit.every(function(_dt2, u)
				if not p.Parent then
					return false
				end
				local k = math.clamp(u / life, 0, 1)
				local a = a0 + k * 3.2 -- turning inward
				local rr = r * (1 - k * k) * 0.98
				local pos = centre + (side * math.cos(a) + fwd * math.sin(a)) * rr + normal * (h0 * (1 - k) + 0.3)
				if wisp then
					if (pos - last).Magnitude > 1e-3 then
						p.CFrame = CFrame.lookAt(pos, pos + (pos - last))
					end
				else
					p.CFrame = CFrame.new(pos) * CFrame.Angles(u * 7, u * 5, 0)
				end
				last = pos
				if k >= 1 then
					p:Destroy()
					return false
				end
				return true
			end)
			Common.cleanup(p, life + 0.3)
		end
		return true
	end)
end

function ReapersHarvest.rise(data)
	local s = cfg()
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local point: Vector3 = data.ground
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local flight = flightTime(s)
	local sweepIn = s.RiseTime + s.HoverTime
	local mine = isMine(char)
	local lod = Kit.budget.lod(point, mine)
	if char then
		startAnim(char, s.WindUp)
		if not scythes[char] then
			makeScythe(char)
		end
		makeDemon(char)
		local sc = scythes[char]
		if sc and sc.trail then
			sc.trail.Enabled = true
		end
	end
	if root and mine then
		moveOwnBody(root, data, s)
		cinematic(flight + 1.8, flight)
	end
	local stage = Kit.stage({ manual = true, from = point, range = r * 6 })

	-- the dark circle: a darkened floor, the crimson rune ring turning inward, a smaller inner ring turning the
	-- other way, rings closing to the centre
	local base = CFrame.lookAt(point, point + normal) * CFrame.Angles(-math.pi / 2, 0, 0) -- Y along the normal
	local dark = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, r * 2, r * 2),
		CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.rad(90), 0) + normal * 0.04,
		Color = Color3.new(0, 0, 0),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.85,
	})
	local sigil = meshPart("ReaperSigil", { Material = Enum.Material.Neon, Color = CRIMSON, Transparency = 0.3 })
	sigil.Size = Vector3.new(r * 2, 0.06, r * 2)
	sigil.CFrame = base + normal * 0.08
	local inner = meshPart("ReaperSigil", { Material = Enum.Material.Neon, Color = EMBER, Transparency = 0.55 })
	inner.Size = Vector3.new(s.ReapRadius * 2, 0.06, s.ReapRadius * 2)
	inner.CFrame = base + normal * 0.1
	-- a black vortex of smoke over the centre, under the caster
	local vortexHolder = Common.part({
		Size = Vector3.new(r * 0.5, 0.2, r * 0.5),
		CFrame = base + normal * 0.5,
		Transparency = 1,
	})
	local vortex = Common.emitter(vortexHolder, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(SMOKE),
		LightEmission = 0,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
		Transparency = Common.nseq({ { 0, 0.65 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(3, 6),
		RotSpeed = NumberRange.new(-180, 180),
		EmissionDirection = Enum.NormalId.Top,
		Rate = math.floor(16 * math.clamp(lod, 0.3, 1)),
	})
	local light = Kit.floorLight(point, CRIMSON, r, 3, flight + 0.3, { mine = mine, grow = flight, growTo = 0.5 })
	local done = false
	local nextRing = 0
	local _, ringAtt = Common.anchor(CFrame.lookAt(point + normal * 0.25, point + normal * 2), flight + 2)
	local function stop()
		if done then
			return
		end
		done = true
		vortex.Enabled = false
		if light then
			Kit.popLight(light)
		end
		stage:pulse(nil, nil)
		task.delay(0.35, function()
			stage:release()
		end)
		sigil:Destroy() -- cut on the reap frame (the burst covers it)
		inner:Destroy()
		Kit.fade(dark, 0.3)
		Common.cleanup(vortexHolder, 1.6)
	end
	casts[key(data)] = { stop = stop }
	for _, p in ipairs({ sigil, inner, dark, vortexHolder }) do
		Common.cleanup(p, flight + 2)
	end
	task.delay(flight + 1.5, function()
		if not done then
			stop()
		end
	end)
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / sweepIn, 0, 1)
		sigil.CFrame = (base + normal * 0.08) * CFrame.Angles(0, -t * 0.45, 0)
		inner.CFrame = (base + normal * 0.1) * CFrame.Angles(0, t * 0.9, 0)
		sigil.Transparency = 0.3 - 0.25 * k + 0.06 * math.sin(t * 12)
		inner.Transparency = 0.55 - 0.3 * k
		dark.Transparency = 0.85 - 0.35 * k
		-- a ring closing from the edge to the centre, quicker toward the sweep
		if t >= nextRing and t < sweepIn then
			nextRing = t + 0.55 - 0.3 * k
			Common.sharpRing(ringAtt, CRIMSON, SMOKE, r * 2, 1, 0.6)
		end
		return true
	end)
	if char then
		task.delay(s.RiseTime * 0.4, function()
			spiralIn(point, normal, r, sweepIn - s.RiseTime * 0.4, Kit.budget.lod(point, mine))
		end)
	end
	-- the warning locks on: the whispers pulled in, the sweep whoosh peaking as the turn passes the front
	sfx("ReaperWhispers", point)
	local follow: Vector3 | Instance = root or point
	sfx("ReaperSweep", follow, sweepIn - 0.15)
end

-- ===== sweep: the full turn, the closing wave =====

function ReapersHarvest.sweep(data)
	local s = cfg()
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local char = data.caster
	local mine = isMine(char)
	local budget = Kit.budget.new(point, mine)
	local lod = budget.lod
	if char then
		startAnim(char, s.WindUp + s.RiseTime + s.HoverTime)
	end
	-- crimson crescents whirling round the caster with the turn
	local tr = char and char:FindFirstChild("UpperTorso") :: BasePart?
	if tr then
		for i = 0, 3 do
			task.delay(i * s.SweepTime / 4, function()
				if tr.Parent then
					local cf = CFrame.new(tr.Position) * CFrame.Angles(0, i * math.pi / 2 + math.pi, 0)
					Kit.slash(cf * CFrame.new(-4, -0.5, 0), {
						color = CRIMSON,
						core = HOT,
						dark = SMOKE,
						size = 16,
						time = 0.35,
						sweep = 1.6,
						thinAxis = "Y",
					})
				end
			end)
		end
	end
	-- the wall closing from the edge to the centre: a crimson ring with a dark twin, fire and smoke along it
	local _, ringAtt = Common.anchor(CFrame.lookAt(point + normal * 0.4, point + normal * 2), 2)
	Common.sharpRing(ringAtt, EMBER, SMOKE, r * 2, 2, s.SweepTime)
	local _, ringAtt2 = Common.anchor(CFrame.lookAt(point + normal * 1.6, point + normal * 3), 2)
	Common.sharpRing(ringAtt2, CRIMSON, SMOKE, r * 2.05, 2, s.SweepTime * 1.05)
	local side = normal:Cross(Vector3.zAxis)
	side = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
	local fwd = normal:Cross(side).Unit
	local steps = 4
	for k = 0, steps - 1 do
		task.delay(s.SweepTime * k / steps, function()
			local rad = r * (1 - k / steps)
			local count = math.max(4, math.floor(10 * lod * (rad / r)))
			for i = 1, count do
				local a = (i / count) * math.pi * 2 + k * 0.4
				local spot = point + (side * math.cos(a) + fwd * math.sin(a)) * rad + normal * 1.2
				if i % 2 == 0 then
					Kit.flipBurst(spot, "FireBurstHD", 1, {
						Color = ColorSequence.new(EMBER, CRIMSON),
						Size = Common.nseq({ { 0, 3 }, { 1, 5 } }),
						Lifetime = NumberRange.new(0.35, 0.5),
					}, { budget = budget })
				else
					smokePuff(spot, 1, 3, budget)
				end
			end
		end)
	end
	Common.disc(point + normal * 0.15, normal, DEEP, r * 2, 2, s.SweepTime, 0.6)
end

-- ===== yank: a body pulled in =====

function ReapersHarvest.yank(data)
	local victim = data.victim
	local at: Vector3 = data.at
	local to: Vector3 = data.to
	if not at or not to then
		return
	end
	-- a crimson tether from the body to the centre that follows the body and snaps away as it lands
	local tether = Common.part({ Size = Vector3.new(0.18, 0.18, 1), Material = Enum.Material.Neon, Color = CRIMSON })
	local glow = Common.part({ Size = Vector3.new(0.6, 0.6, 1), Color = DEEP, Transparency = 0.6 })
	local life = (data.time or 0.45) + 0.1
	Kit.every(function(_dt, t)
		if not tether.Parent then
			return false
		end
		local vr = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		local p = if vr then vr.Position else at
		local len = math.max((to - p).Magnitude, 0.2)
		local cf = CFrame.lookAt((p + to) / 2, to)
		tether.Size = Vector3.new(0.18, 0.18, len)
		tether.CFrame = cf
		glow.Size = Vector3.new(0.6, 0.6, len)
		glow.CFrame = cf
		if t >= life then
			Kit.fade({ tether, glow }, 0.15, { thin = "XY" })
			return false
		end
		return true
	end)
	Common.cleanup(tether, life + 0.5)
	Common.cleanup(glow, life + 0.5)
	smokePuff(at, 3, 2.5, nil)
	if victim then
		Kit.hitOverlay(victim, CRIMSON, 0.4)
		local vr = victim:FindFirstChild("HumanoidRootPart")
		sfx("ReaperYank", vr or at)
	end
end

-- ===== reap: the scythe into the ground =====

-- one black thorn erupting at `at`, leaning outward; sinks back after `stay`
local function thorn(at: Vector3, up: Vector3, outward: Vector3, scale: number, stay: number)
	local dir = (up * 1 + outward * 0.35).Unit
	local p = meshPart("ReaperThorn", { Material = Enum.Material.Slate, Color = Color3.fromRGB(26, 22, 24) })
	local full = p.Size * scale
	local right = dir:Cross(outward)
	right = if right.Magnitude > 0.1 then right.Unit else Vector3.xAxis
	-- mesh +Y up the thorn, its hook toward +X: turn the hook outward
	local look = CFrame.fromMatrix(at, -right, dir)
	p.Size = full
	local sunk = look * CFrame.new(0, -full.Y * 0.55, 0)
	local upcf = look * CFrame.new(0, full.Y * 0.4, 0)
	p.CFrame = sunk
	local glowPart = meshPart("ReaperThorn", { Material = Enum.Material.Neon, Color = EMBER, Transparency = 0.2 })
	glowPart.Size = full * 1.04
	glowPart.CFrame = sunk
	Kit.every(function(_dt, t)
		if not p.Parent then
			return false
		end
		local k = math.clamp(t / 0.12, 0, 1)
		k = 1 - (1 - k) ^ 3
		local cf = sunk:Lerp(upcf, k)
		p.CFrame = cf
		if glowPart.Parent then
			glowPart.CFrame = cf
			glowPart.Transparency = 0.2 + 0.8 * math.clamp(t / 0.6, 0, 1)
		end
		return k < 1
	end)
	task.delay(stay, function()
		if not p.Parent then
			return
		end
		local from = p.CFrame
		Kit.every(function(_dt, t)
			if not p.Parent then
				return false
			end
			local k = math.clamp(t / 0.5, 0, 1)
			p.CFrame = from:Lerp(sunk, k * k)
			if k >= 1 then
				p:Destroy()
				return false
			end
			return true
		end)
	end)
	Common.cleanup(p, stay + 1)
	Common.cleanup(glowPart, 1)
end

function ReapersHarvest.reap(data)
	local s = cfg()
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local char = data.caster
	local mine = isMine(char)
	local c = casts[key(data)]
	if c then
		c.stop()
		casts[key(data)] = nil
	end
	local budget = Kit.budget.new(point, mine)
	local lod = budget.lod
	local base = CFrame.lookAt(point, point + normal) * CFrame.Angles(-math.pi / 2, 0, 0)

	-- frame one: a black and crimson burst
	local _, att = Common.anchor(CFrame.lookAt(point + normal * 1.5, point + normal * 3), 3)
	Common.burst(att, 1, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(HOT, EMBER),
		Size = Common.nseq({ { 0, 6 }, { 1, 26 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.22),
		Speed = NumberRange.new(0),
	})
	Common.burst(att, 1, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(CRIMSON),
		Size = Common.nseq({ { 0, 10 }, { 1, 40 } }),
		Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4),
		Speed = NumberRange.new(0),
	})
	-- a column of black smoke and crimson fire shooting up
	local column = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(40, 5, 5),
		CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.rad(90), 0) + normal * 20,
		Material = Enum.Material.Neon,
		Color = CRIMSON,
		Transparency = 0.2,
	})
	local columnDark = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(44, 11, 11),
		CFrame = column.CFrame,
		Material = Enum.Material.SmoothPlastic,
		Color = SMOKE,
		Transparency = 0.45,
	})
	Kit.fade(column, 0.3, { thin = "YZ" })
	Kit.fade(columnDark, 0.55, { thin = "YZ" })
	Kit.floorLight(point, CRIMSON, r * 2.4, 5, 1.2, { budget = budget })
	sfx("ReaperBoom", point)
	sfx("ReaperClang", point)
	local cam = workspace.CurrentCamera
	local dist = (cam.CFrame.Position - point).Magnitude
	if mine or dist < r * 5 then
		shake(if mine then 1.8 else 1.8 * math.clamp(1 - dist / (r * 5), 0.2, 1))
	end
	if not mine then
		Kit.stage({ from = point, range = r * 6, hold = 0.2 })
	end

	-- the kneel holds with the scythe in the ground; it crumbles; the wings smoke away
	if char then
		startAnim(char, reapTime(s))
		local sc = scythes[char]
		if sc and sc.trail then
			task.delay(0.12, function()
				sc.trail.Enabled = false
			end)
		end
	end
	task.delay(0.9, function()
		if char then
			removeScythe(char, true)
		end
	end)
	task.delay(1.0, function()
		if char then
			removeDemon(char)
		end
	end)
	-- a 3 s ember aura on the caster afterwards
	local ut = char and char:FindFirstChild("UpperTorso") :: BasePart?
	if ut then
		local aura = Common.emitter(ut, {
			Texture = Common.Tex.Sparkle,
			Color = ColorSequence.new(EMBER, CRIMSON),
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
			Lifetime = NumberRange.new(0.6, 1),
			Speed = NumberRange.new(1, 2.5),
			Acceleration = Vector3.new(0, 4, 0),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 18,
		})
		task.delay(3, function()
			aura.Enabled = false
		end)
		Common.cleanup(aura, 4.5)
	end

	-- shockwaves: crimson then ember, out from the centre
	do
		local _, ringAtt = Common.anchor(CFrame.lookAt(point + normal * 0.6, point + normal * 2), 2)
		Common.sharpRing(ringAtt, HOT, SMOKE, 4, r * 3, 0.35)
		task.delay(0.08, function()
			Common.sharpRing(ringAtt, CRIMSON, SMOKE, 3, r * 4.2, 0.6)
		end)
	end
	-- a ring of black thorns erupting round the centre, leaning outward, plus a few inside
	local right = normal:Cross(Vector3.xAxis)
	if right.Magnitude < 0.1 then
		right = normal:Cross(Vector3.zAxis)
	end
	right = right.Unit
	local fwd = normal:Cross(right).Unit
	local count = math.max(7, math.floor(16 * lod))
	local offset = math.random() * math.pi * 2
	for i = 1, count do
		local a = offset + (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.25
		local out = (right * math.cos(a) + fwd * math.sin(a)).Unit
		local rad = r * (0.55 + math.random() * 0.4)
		local g = Ground.find(point + out * rad + normal * 4, normal, 12)
		if g then
			task.delay(rad / r * 0.08, function()
				thorn(g.position, g.normal, out, 0.9 + math.random() * 0.8, 1.2 + math.random() * 0.3)
			end)
		end
	end
	for i = 1, math.max(2, math.floor(5 * lod)) do
		local a = math.random() * math.pi * 2
		local out = (right * math.cos(a) + fwd * math.sin(a)).Unit
		local g = Ground.find(point + out * (1.5 + math.random() * 2.5) + normal * 4, normal, 12)
		if g then
			thorn(g.position, g.normal, out, 1.6 + math.random() * 0.5, 1.4)
		end
		local _ = i
	end
	-- the impact core: sparks, embers, black smoke rolling out
	Kit.sparks(att, 50, { color = EMBER, core = HOT, dir = normal, spread = 75, budget = budget })
	Kit.flipBurst(point + normal * 2, "EmberSpecks", 30, { Color = ColorSequence.new(EMBER) }, { budget = budget })
	if lod >= 0.5 then
		Common.burst(
			att,
			4,
			Kit.flip("SmokeRoll", {
				Color = ColorSequence.new(SMOKE),
				Size = Common.nseq({ { 0, 4 }, { 1, 9 } }),
				Lifetime = NumberRange.new(0.9, 1.4),
				Speed = NumberRange.new(10, 18),
				SpreadAngle = Vector2.new(80, 80),
			})
		)
	end

	-- the leftover: a scorched gouge, the ash spiral and red cracks that cool and fade (W-066)
	Kit.groundMark("gouge", point, normal, r * 1.4, { el = el(), budget = budget })
	local spiral = meshPart("ReaperSpiral", { Material = Enum.Material.SmoothPlastic, Color = ASH })
	local full = Vector3.new(r * 2.6, 0.06, r * 2.6)
	spiral.Size = full
	spiral.CFrame = base * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, math.random() * 6.28, 0)
	local spiralGlow = meshPart("ReaperSpiral", { Material = Enum.Material.Neon, Color = EMBER })
	spiralGlow.Size = full * Vector3.new(0.995, 1, 0.995)
	spiralGlow.CFrame = spiral.CFrame * CFrame.new(0, 0.03, 0)
	local stay = s.LeftoverStay
	Kit.every(function(_dt, t)
		if not spiralGlow.Parent then
			return false
		end
		local k = math.clamp(t / (stay * 0.6), 0, 1)
		spiralGlow.Color = EMBER:Lerp(CRIMSON, math.min(k * 2, 1)):Lerp(SCORCH, math.max(k * 2 - 1, 0))
		spiralGlow.Transparency = k * 0.9
		return k < 1
	end)
	task.delay(stay - 0.8, function()
		Kit.fade({ spiral, spiralGlow }, 0.8)
	end)
	Common.cleanup(spiral, stay + 1)
	Common.cleanup(spiralGlow, stay + 1)
	-- the red cracks (the shared magma ground mark, in demon colours)
	Kit.groundMark("magma", point, normal, r * 1.1, {
		color = CRIMSON,
		core = EMBER,
		dark = SCORCH,
		life = stay,
		coolTime = stay * 0.7,
		budget = budget,
	})
	-- embers drifting over the area while the leftovers stay
	do
		local area = Common.part({
			Size = Vector3.new(r * 1.6, 0.2, r * 1.6),
			CFrame = base * CFrame.new(0, 0.6, 0),
			Transparency = 1,
		})
		local em = Common.emitter(area, {
			Texture = Common.Tex.Sparkle,
			Color = ColorSequence.new(EMBER, CRIMSON),
			Size = Common.nseq({ { 0, 0.45 }, { 0.5, 0.3 }, { 1, 0 } }),
			Lifetime = NumberRange.new(1.2, 2),
			Speed = NumberRange.new(1.5, 4),
			Acceleration = normal * 1.5,
			SpreadAngle = Vector2.new(20, 20),
			EmissionDirection = Enum.NormalId.Top,
			Rate = math.floor(30 * lod),
		})
		task.delay(stay - 0.8, function()
			em.Enabled = false
		end)
		Common.cleanup(area, stay + 2.5)
	end
end

function ReapersHarvest.victim(data)
	if data.victim then
		Kit.hitOverlay(data.victim, CRIMSON)
	end
end

return ReapersHarvest
