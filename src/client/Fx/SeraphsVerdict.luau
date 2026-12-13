-- Seraph's Verdict look (Legendary A1, Angel, greatsword; vault Wizard Legendary Abilities.md, W-063 – W-067).
-- Server: Forms/SeraphVerdict.luau decides every hit; this only draws. OwnSteps: this module draws the charge and
-- every SpellStep of the spell (Fx/init.luau).
--
-- STAGE 3 LOOK (owner 2026-12-13: like the three reference reels, built in Blender, far grander than other spells).
-- Meshes: Tools/VfxMeshes/vfxkit_legend_seraph.py (asset VfxKitSeraph), in ReplicatedStorage.Assets.VfxMeshes.
--
-- charge  : light shards streak into the right hand and the winged greatsword (dark steel, white-hot edge, golden
--           feather wings and a sun halo at the guard) forms full size under a gold star flash
-- rise    : golden feather wings snap open on the back, a halo over the head; the caster's own computer lifts
--           their body (like Leap Slam); every screen draws the holy sigil on the ground (slowly turning, gold motes
--           rising), a shaft of light from the sky that thickens toward the dive, a floor light that grows; the
--           world dims; the caster's camera pulls back and up (cinematic, W-066)
-- strike  : frame one: a giant star flash, a column of light, a crown of light spikes, FOV kick and blur. Glowing
--           gold cracks race out with the wave (white-hot -> gold -> ember), jagged slabs with glowing seams burst
--           up in rings behind it, leaning outward, dust and sparks thrown; slabs stay RockStay s then crumble in
--           wave order (W-066). The sword shatters into gold feathers; the wings fold away into feathers.
-- victim  : the struck body flashes gold.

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
local Seraph = LegendClips.Seraph

local SeraphsVerdict = { OwnSteps = true }

local GOLD = Color3.fromRGB(255, 196, 70)
local DEEP = Color3.fromRGB(230, 150, 40)
local PALE = Color3.fromRGB(255, 236, 180)
local WHITE = Color3.fromRGB(255, 252, 240)
local EMBER = Color3.fromRGB(150, 60, 20)
local SCORCH = Color3.fromRGB(38, 22, 14) -- what the cracks cool to (not a red smear)
local ROCK = Color3.fromRGB(78, 68, 60) -- warm dark rock the slabs lean toward, whatever the floor is
local STEEL = Color3.fromRGB(58, 56, 62)

-- offsets of each part from its group origin (VfxKitSeraph.json "groups", Roblox axes, studs at scale 1)
local SWORD = {
	{ name = "SeraphBlade", off = Vector3.new(0, 2.3063, 0), kind = "steel" },
	{ name = "SeraphBladeEdge", off = Vector3.new(0, 3.75, 0), kind = "edge" },
	{ name = "SeraphGuard", off = Vector3.new(0.0032, 1.0465, 0), kind = "gold" },
}
local WINGS = {
	{ name = "SeraphWingL", off = Vector3.new(-3.6589, -0.0591, 0.3618), side = -1 },
	{ name = "SeraphWingR", off = Vector3.new(3.6589, -0.0591, 0.3513), side = 1 },
}
local SLABS = {
	{
		slab = "SeraphSlab1",
		soff = Vector3.new(-0.0467, 1.2395, 0.0027),
		seam = "SeraphSeam1",
		eoff = Vector3.new(-0.6876, 1.1328, 0.1437),
	},
	{
		slab = "SeraphSlab2",
		soff = Vector3.new(-0.0962, 1.4451, 0.0692),
		seam = "SeraphSeam2",
		eoff = Vector3.new(0.4827, 1.2633, -0.2809),
	},
	{
		slab = "SeraphSlab3",
		soff = Vector3.new(-0.0713, 1.6756, -0.0068),
		seam = "SeraphSeam3",
		eoff = Vector3.new(-0.2974, 1.4997, 0.0853),
	},
}
local SWORD_SCALE = Seraph.SWORD_SCALE
local WING_SCALE = 1.0

local function cfg()
	return Config.Spells.List.SeraphsVerdict
end

local function el()
	return Config.Spells.Elements.Light
end

-- per cast (caster + seq): what rise draws and strike clears
local casts: { [string]: { stop: () -> () } } = {}
-- per caster: the conjured sword and the angel form (wings + halo)
type Piece = { part: BasePart, off: Vector3, size: Vector3 }
local swords: { [Instance]: { pieces: { Piece }, alive: boolean, trail: Trail? } } = {}
-- the body animation per caster (LegendAnim) and the sword's turn in the fist it last gave
local anims: { [Instance]: any } = {}
local grips: { [Instance]: { grip: number, at: number } } = {}
local angels: { [Instance]: { pieces: { Piece }, halo: BasePart?, alive: boolean, open: number, extra: { Instance } } } =
	{}

local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function isMine(char: Instance?): boolean
	local p = Players.LocalPlayer
	return p ~= nil and char ~= nil and char == p.Character
end

-- same path as the server (Forms/SeraphVerdict.pathAt)
local function pathAt(from: Vector3, top: Vector3, land: Vector3, s, t: number): Vector3
	if t <= s.RiseTime then
		local k = t / s.RiseTime
		k = 1 - (1 - k) ^ 3
		return from:Lerp(top, k)
	end
	t -= s.RiseTime
	if t <= s.HoverTime then
		return top + Vector3.new(0, 0.6 * math.sin(t / s.HoverTime * math.pi), 0)
	end
	t -= s.HoverTime
	local k = math.clamp(t / s.DiveTime, 0, 1)
	return top:Lerp(land, k * k)
end

local function meshPart(name: string, props): BasePart
	local p = Mesh.clone(name, props)
	if p then
		return p
	end
	-- the kit is missing (not inserted in this place): a plain stand-in so the spell still reads
	local q = Common.part({ Size = Vector3.one, Color = props.Color or GOLD, Material = props.Material })
	return q
end

-- feathers drifting off a piece of the angel (sword shatter, wings folding)
local function feathers(at: { Vector3 }, color: Color3, lod: number)
	local n = math.max(4, math.floor(#at * math.clamp(lod, 0.3, 1)))
	for i = 1, n do
		local p0 = at[((i - 1) % #at) + 1] + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
		local size = 0.9 + math.random() * 0.9
		local f = meshPart("SeraphFeather", {
			Material = Enum.Material.Neon,
			Color = if math.random() < 0.3 then PALE else color,
			Size = Vector3.new(0.3, 1, 0.03) * size,
		})
		local vel = Vector3.new(math.random() - 0.5, 0.2 + math.random() * 0.6, math.random() - 0.5).Unit
			* (6 + math.random() * 8)
		local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9
		local rot = CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)
		local life = 1.1 + math.random() * 0.8
		f.CFrame = CFrame.new(p0) * rot
		Kit.every(function(dt, t)
			if not f.Parent then
				return false
			end
			if t >= life then
				f:Destroy()
				return false
			end
			vel = vel * (1 - 2.2 * dt) + Vector3.new(0, -2.5 * dt, 0) -- air drag, a slow drift down
			rot = rot * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
			p0 += vel * dt
			f.CFrame = CFrame.new(p0) * rot
			f.Transparency = math.clamp((t / life - 0.5) * 2, 0, 1)
			return true
		end)
	end
end

-- ===== sounds (Config.Sounds Seraph*; the code starts each early so its measured peak lands on its beat) =====

-- play `name` at `at` after `delay` s (skipped if `at` is a part that has gone)
local function sfx(name: string, at: Vector3 | Instance, delay: number?)
	if not delay or delay <= 0 then
		Common.sound(name, at)
		return
	end
	task.delay(delay, function()
		if typeof(at) == "Instance" and not at.Parent then
			return
		end
		Common.sound(name, at)
	end)
end

-- the rising rush per caster, stopped if the cast is cancelled
local risers: { [Instance]: Sound } = {}

-- a shaft of light from the sky onto a point (white core, gold glow), gone in `time`
local function skyShaft(at: Vector3, width: number, time: number, tilt: Vector3?)
	local dir = (tilt or Vector3.yAxis).Unit
	local len = 90
	local mid = at + dir * (len / 2)
	local cf = CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, math.rad(90), 0)
	local core = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(len, width, width),
		CFrame = cf,
		Color = WHITE,
	})
	local glow = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(len, width * 3.2, width * 3.2),
		CFrame = cf,
		Color = GOLD,
		Transparency = 0.65,
	})
	Kit.fade(core, time * 0.7, { thin = "YZ" })
	Kit.fade(glow, time, { thin = "YZ" })
end

-- ===== the sword =====

local function handFrame(char: Model): CFrame?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if not hand then
		return nil
	end
	-- the sword sits in the fist turned by the body animation's "grip" channel (LegendClips; the same placing as
	-- Tools/LegendPreview); without an animation it points straight up out of the fist
	local g = grips[char]
	local grip = if g and os.clock() - g.at < 0.25 then g.grip else -90
	return Seraph.swordFrame(hand.CFrame, grip)
end

local function removeSword(char: Instance, shatter: boolean)
	local sw = swords[char]
	if not sw then
		return
	end
	swords[char] = nil
	sw.alive = false
	local pts = {}
	for _, pc in ipairs(sw.pieces) do
		if pc.part.Parent then
			table.insert(pts, pc.part.Position)
			if pc.part.Name == "SeraphBlade" then
				local cf = pc.part.CFrame
				for k = -3, 3 do
					table.insert(pts, (cf * CFrame.new(0, k * pc.size.Y / 8, 0)).Position)
				end
			end
		end
	end
	if shatter and #pts > 0 then
		local mid = pts[1]
		Kit.starFlash(mid, GOLD, 10, 2)
		feathers(pts, GOLD, Kit.budget.lod(mid, isMine(char)))
		sfx("SeraphShatter", mid)
		sfx("SeraphShimmer", mid)
		for _, pc in ipairs(sw.pieces) do
			pc.part:Destroy()
		end
	else
		for _, pc in ipairs(sw.pieces) do
			Kit.fade(pc.part, 0.2)
		end
	end
end

local function makeSword(char: Model)
	removeSword(char, false)
	local frame = handFrame(char)
	if not frame then
		return
	end
	local sw = { pieces = {}, alive = true }
	for _, d in ipairs(SWORD) do
		local props
		if d.kind == "steel" then
			props = { Material = Enum.Material.Metal, Color = STEEL, Reflectance = 0.15 }
		elseif d.kind == "edge" then
			props = { Material = Enum.Material.Neon, Color = PALE }
		else
			props = { Material = Enum.Material.Neon, Color = GOLD }
		end
		local p = meshPart(d.name, props)
		local size = p.Size * SWORD_SCALE
		p.Size = size
		p.CFrame = frame * CFrame.new(d.off * SWORD_SCALE)
		table.insert(sw.pieces, { part = p, off = d.off * SWORD_SCALE, size = size })
		Common.cleanup(p, 8) -- safety: never left behind
	end
	swords[char] = sw
	-- the guard's own small light + the edge flickering between white-hot and gold
	local guard = sw.pieces[3].part
	local l = Instance.new("PointLight")
	l.Color = GOLD
	l.Range = 12
	l.Brightness = 1.6
	l.Shadows = false
	l.Parent = guard
	local edge = sw.pieces[2].part
	local motes = Common.emitter(sw.pieces[1].part, {
		Texture = Common.Tex.Sparkle,
		Color = ColorSequence.new(PALE, GOLD),
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 30,
	})
	local _ = motes
	-- a ribbon of light behind the blade (switched on by the rise, off just after the impact)
	local blade = sw.pieces[1]
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -blade.size.Y * 0.32, 0)
	a0.Parent = blade.part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, blade.size.Y * 0.5, 0)
	a1.Parent = blade.part
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Texture = Common.Tex.Glow
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE),
		ColorSequenceKeypoint.new(0.3, PALE),
		ColorSequenceKeypoint.new(1, GOLD),
	})
	trail.Transparency = Common.nseq({ { 0, 0.05 }, { 0.5, 0.45 }, { 1, 1 } })
	trail.LightEmission = 1
	trail.Lifetime = 0.2
	trail.MinLength = 0.05
	trail.FaceCamera = false
	trail.Enabled = false
	trail.Parent = blade.part
	sw.trail = trail
	Kit.every(function(_dt, t)
		if not sw.alive or not char.Parent then
			if sw.alive then
				removeSword(char, false)
			end
			return false
		end
		local f = handFrame(char)
		if f then
			for _, pc in ipairs(sw.pieces) do
				pc.part.CFrame = f * CFrame.new(pc.off)
			end
		end
		edge.Color = PALE:Lerp(WHITE, 0.5 + 0.5 * math.sin(t * 20))
		return true
	end)
end

-- ===== the body animation (LegendAnim + LegendClips.Seraph), on every client for every caster =====

local function impactTime(s): number
	return s.WindUp + s.RiseTime + s.HoverTime + s.DiveTime
end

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

-- play the clip from `at` seconds after the key press, or (already playing) jump to `at` so every client stays in
-- step with the server's own steps
local function startAnim(char: Model, at: number)
	local h = anims[char]
	if h and LegendAnim.get(char) == h then
		h:seek(at)
		return
	end
	local clip = Seraph.build(cfg())
	h = LegendAnim.play(char, clip, {
		startAt = at,
		onFrame = function(_frames, _t, ch)
			grips[char] = { grip = ch("grip"), at = os.clock() }
		end,
	})
	anims[char] = h
	if isMine(char) then
		-- the clip turns the body itself; the camera must not turn it underneath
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

function SeraphsVerdict.charge(data, windUp: number)
	local char = data.caster
	if not char then
		return nil
	end
	startAnim(char, 0)
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand then
		-- light shards streak into the hand from all round, then the sword forms under a flash
		local lod = Kit.budget.lod(hand.Position, isMine(char))
		local n = math.floor(10 * math.clamp(lod, 0.3, 1))
		for i = 1, n do
			local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
			local from = hand.Position + dir * (7 + math.random() * 4)
			local shard = Common.part({
				Size = Vector3.new(0.12, 0.12, 2.6),
				Material = Enum.Material.Neon,
				Color = if i % 3 == 0 then WHITE else GOLD,
				CFrame = CFrame.lookAt(from, hand.Position),
			})
			local t1 = windUp * (0.55 + 0.35 * math.random())
			Kit.every(function(_dt, t)
				if not shard.Parent then
					return false
				end
				local k = math.clamp(t / t1, 0, 1)
				k = k * k
				local h = char:FindFirstChild("RightHand") :: BasePart?
				local target = if h then h.Position else hand.Position
				local p = from:Lerp(target, k)
				shard.CFrame = CFrame.lookAt(p, target + Vector3.new(0, 0.001, 0))
				if k >= 1 then
					shard:Destroy()
					return false
				end
				return true
			end)
			Common.cleanup(shard, windUp + 0.5)
		end
		-- rushing air rising all the way to the impact: the clip builds for 3.6 s then cuts, so speed it to cut there
		local s = cfg()
		local root = char:FindFirstChild("HumanoidRootPart") or hand
		local riser = Common.sound("SeraphRiser", root)
		if riser then
			local impact = s.WindUp + s.RiseTime + s.HoverTime + s.DiveTime
			riser.PlaybackSpeed = math.clamp(3.6 / impact, 0.6, 2)
			risers[char] = riser
			Common.cleanup(riser, impact + 0.3)
		end
	end
	local formed = false
	task.delay(windUp * 0.85, function()
		if formed or not char.Parent then
			return
		end
		formed = true
		makeSword(char)
		local h = char:FindFirstChild("RightHand") :: BasePart?
		if h then
			Kit.starFlash(h.Position, GOLD, 16, 3)
			skyShaft(h.Position, 0.7, 0.45)
			sfx("SeraphSwordDraw", h)
			sfx("SeraphShimmer", h)
		end
	end)
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				formed = true
				removeSword(char, false)
				endAnim(char, 0.25)
				local rs = risers[char]
				risers[char] = nil
				if rs and rs.Parent then
					Common.tween(rs, 0.2, { Volume = 0 })
				end
			elseif not formed then
				formed = true
				makeSword(char)
			end
		end,
	}
end

-- ===== the angel form: wings and halo =====

local function torsoFrame(char: Model): CFrame?
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return nil
	end
	return torso.CFrame * CFrame.new(0, 0.35, 0.55)
end

local function removeAngel(char: Instance)
	local a = angels[char]
	if not a then
		return
	end
	angels[char] = nil
	a.alive = false
	local pts = {}
	for _, pc in ipairs(a.pieces) do
		if pc.part.Parent then
			local cf, sz = pc.part.CFrame, pc.part.Size
			for k = 1, 6 do
				table.insert(
					pts,
					(cf * CFrame.new((math.random() - 0.5) * sz.X, (math.random() - 0.5) * sz.Y, 0)).Position
				)
			end
		end
	end
	if #pts > 0 then
		feathers(pts, GOLD, Kit.budget.lod(pts[1], isMine(char)))
	end
	-- fold: shrink toward the root, then gone
	for _, pc in ipairs(a.pieces) do
		local p = pc.part
		local s0 = p.Size
		Kit.every(function(_dt, t)
			if not p.Parent then
				return false
			end
			local k = math.clamp(t / 0.25, 0, 1)
			local f = torsoFrame(char :: Model)
			local sc = 1 - k * 0.95
			p.Size = s0 * sc
			if f then
				p.CFrame = f * CFrame.new(pc.off * sc)
			end
			p.Transparency = 0.15 + 0.85 * k
			if k >= 1 then
				p:Destroy()
				return false
			end
			return true
		end)
	end
	if a.halo then
		Kit.fade(a.halo, 0.3)
	end
	for _, x in ipairs(a.extra) do
		if x:IsA("BasePart") then
			Kit.fade(x, 0.25)
		else
			x:Destroy()
		end
	end
end

local function makeAngel(char: Model)
	removeAngel(char)
	local frame = torsoFrame(char)
	if not frame then
		return
	end
	local a = { pieces = {}, halo = nil :: BasePart?, alive = true, open = 0, extra = {} :: { Instance } }
	-- the body glows: a pale gold outline and a faint gold fill, and two white-gold eyes
	local hl = Instance.new("Highlight")
	hl.FillColor = GOLD
	hl.FillTransparency = 0.82
	hl.OutlineColor = PALE
	hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = char
	hl.Parent = Common.Folder
	table.insert(a.extra, hl)
	Common.cleanup(hl, 8)
	local eyes = {}
	for _, x in ipairs({ -0.2, 0.2 }) do
		local e = Common.part({ Size = Vector3.new(0.22, 0.07, 0.05), Material = Enum.Material.Neon, Color = WHITE })
		table.insert(eyes, { part = e, x = x })
		table.insert(a.extra, e)
		Common.cleanup(e, 8)
	end
	for _, d in ipairs(WINGS) do
		local p = meshPart(d.name, { Material = Enum.Material.Neon, Color = GOLD:Lerp(PALE, 0.35), Transparency = 0.1 })
		local size = p.Size * WING_SCALE
		table.insert(a.pieces, { part = p, off = d.off * WING_SCALE, size = size, side = d.side } :: any)
		p.Size = size * 0.15
		Common.cleanup(p, 8)
	end
	local head = char:FindFirstChild("Head") :: BasePart?
	if head then
		local halo = meshPart("SeraphHalo", { Material = Enum.Material.Neon, Color = PALE })
		halo.Size = halo.Size * 0.75
		a.halo = halo
		Common.cleanup(halo, 8)
	end
	angels[char] = a
	Kit.starFlash(frame.Position, GOLD, 22, 3)
	sfx("SeraphWings", (char:FindFirstChild("UpperTorso") or frame.Position) :: any)
	Kit.every(function(_dt, t)
		if not a.alive or not char.Parent then
			if a.alive then
				removeAngel(char)
			end
			return false
		end
		local f = torsoFrame(char)
		if not f then
			return true
		end
		-- snap open in 0.18 s with a little overshoot, then a slow beat
		local k = math.clamp(t / 0.18, 0, 1)
		local open = if k < 1 then 1 - (1 - k) ^ 3 * (1 + 2.2 * k) else 1
		for _, pc in ipairs(a.pieces) do
			local side = (pc :: any).side
			local beat = math.sin(t * 7) * 0.12
			local sc = math.max(open, 0.15)
			local spin = CFrame.Angles(0, side * (0.25 + beat * 0.5), side * beat)
			pc.part.Size = pc.size * sc
			pc.part.CFrame = f * spin * CFrame.new(pc.off * sc)
		end
		if head and head.Parent then
			for _, e in ipairs(eyes) do
				e.part.CFrame = head.CFrame * CFrame.new(e.x, 0.1, -0.6)
			end
		end
		if a.halo and head and head.Parent then
			a.halo.CFrame = head.CFrame * CFrame.new(0, 1.35, 0.35) * CFrame.Angles(math.rad(-15), t * 1.5, 0)
		end
		return true
	end)
end

-- ===== the caster's camera (cinematic, W-066) =====

local shakeUntil, shakeStrength = 0, 0
local function cinematic(total: number, impactAt: number)
	local cam = workspace.CurrentCamera
	local name = "SeraphsVerdictCam"
	local t0 = os.clock()
	pcall(RunService.UnbindFromRenderStep, RunService, name)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock() - t0
		if t > total then
			RunService:UnbindFromRenderStep(name)
			return
		end
		-- pull back and up while rising, hold, ease back after the impact
		local pull
		if t < impactAt then
			pull = math.clamp(t / (impactAt * 0.7), 0, 1)
			pull = pull * pull * (3 - 2 * pull)
		else
			local k = math.clamp((t - impactAt) / (total - impactAt), 0, 1)
			pull = 1 - k * k * (3 - 2 * k)
		end
		-- translation only: the default camera reads its own CFrame's rotation each frame, so a turn would add up
		local cf = cam.CFrame * CFrame.new(0, pull * 5, pull * 12)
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
	-- a camera not in a cinematic still shakes (anyone close to the impact)
	local name = "SeraphsVerdictShake"
	pcall(RunService.UnbindFromRenderStep, RunService, name)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local now = os.clock()
		if now >= shakeUntil then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local cam = workspace.CurrentCamera
		local a = shakeStrength * (shakeUntil - now) / 0.5 * 0.5
		cam.CFrame *= CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0) -- (translation only)
	end)
end

-- ===== extra detail (owner 2026-12-13: "more detail, generally more vfx") =====

-- feathers drifting off the open wings for `time` seconds
local function wingDrift(char: Model, time: number, lod: number)
	local every = 0.22 / math.clamp(lod, 0.3, 1)
	local next = 0
	Kit.every(function(_dt, t)
		local a = angels[char]
		if t > time or not a or not a.alive then
			return false
		end
		if t >= next then
			next = t + every
			local pts = {}
			for _, pc in ipairs(a.pieces) do
				local cf, sz = pc.part.CFrame, pc.part.Size
				table.insert(pts, (cf * CFrame.new((math.random() - 0.5) * sz.X, -sz.Y * 0.3, 0)).Position)
			end
			if #pts > 0 then
				feathers(pts, GOLD, 0.25)
			end
		end
		return true
	end)
end

-- light streaking in from the edge of the ring to the angel while it hovers (the power gathering)
local function gather(char: Model, centre: Vector3, normal: Vector3, r: number, time: number, lod: number)
	local every = 0.05 / math.clamp(lod, 0.3, 1)
	local next = 0
	Kit.every(function(_dt, t)
		local tr = char:FindFirstChild("UpperTorso") :: BasePart?
		if t > time or not tr then
			return false
		end
		if t >= next then
			next = t + every
			local a = math.random() * math.pi * 2
			local side = normal:Cross(Vector3.zAxis)
			side = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
			local fwd = normal:Cross(side).Unit
			local from = centre
				+ (side * math.cos(a) + fwd * math.sin(a)) * r * (0.7 + math.random() * 0.3)
				+ normal * 0.5
			local streak = Common.part({
				Size = Vector3.new(0.15, 0.15, 4),
				Color = if math.random() < 0.35 then WHITE else GOLD,
				CFrame = CFrame.lookAt(from, tr.Position),
			})
			local life = 0.28 + math.random() * 0.1
			Kit.every(function(_dt2, u)
				if not streak.Parent then
					return false
				end
				local k = math.clamp(u / life, 0, 1)
				k = k * k
				local target = tr.Parent and tr.Position or from
				local p = from:Lerp(target, k)
				streak.CFrame = CFrame.lookAt(p, target + Vector3.new(0, 0.001, 0))
				if k >= 1 then
					streak:Destroy()
					return false
				end
				return true
			end)
			Common.cleanup(streak, life + 0.2)
		end
		return true
	end)
end

-- gold afterimages of the body left behind every few frames (the dive)
local GHOST_PARTS = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"RightUpperArm",
	"RightLowerArm",
	"LeftUpperArm",
	"LeftLowerArm",
	"RightUpperLeg",
	"RightLowerLeg",
	"LeftUpperLeg",
	"LeftLowerLeg",
}
local function afterimages(char: Model, time: number, lod: number)
	local every = 0.035 / math.clamp(lod, 0.4, 1)
	local next = 0
	Kit.every(function(_dt, t)
		if t > time or not char.Parent then
			return false
		end
		if t >= next then
			next = t + every
			for i, name in ipairs(GHOST_PARTS) do
				local p = char:FindFirstChild(name) :: BasePart?
				if p and p:IsA("BasePart") then
					local g = p:Clone()
					g:ClearAllChildren()
					g.Anchored = true
					g.CanCollide = false
					g.CanQuery = false
					g.CanTouch = false
					g.CastShadow = false
					g.Massless = true
					g.Material = Enum.Material.Neon
					g.Color = if i == 1 then WHITE else GOLD:Lerp(PALE, 0.4)
					g.Transparency = 0.45
					if g:IsA("MeshPart") then
						pcall(function()
							(g :: MeshPart).TextureID = ""
						end)
					end
					g.Parent = Common.Folder
					Kit.fade(g, 0.28)
					Common.cleanup(g, 0.5)
				end
			end
		end
		return true
	end)
end

-- ===== rise: the caster lifts off; the warning ring =====

local function moveOwnBody(root: BasePart, data, s)
	local att = root:FindFirstChild("RootAttachment") :: Attachment?
	if not att then
		return
	end
	local lv = Instance.new("LinearVelocity")
	lv.Name = "SeraphsVerdictVelocity"
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	local face = Vector3.new(data.dir.X, 0, data.dir.Z)
	if face.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + face)
	end
	local total = s.RiseTime + s.HoverTime + s.DiveTime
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

function SeraphsVerdict.rise(data)
	local s = cfg()
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local point: Vector3 = data.ground
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local flight = s.RiseTime + s.HoverTime + s.DiveTime
	local mine = isMine(char)
	local lod = Kit.budget.lod(point, mine)
	if char then
		startAnim(char, s.WindUp)
		if not swords[char] then
			makeSword(char)
		end
		makeAngel(char)
		local sw = swords[char]
		if sw and sw.trail then
			sw.trail.Enabled = true -- the flourish, the overhead swing and the chop all leave a ribbon of light
		end
		-- three crescents swirling round the angel as the hover starts; one huge vertical crescent with the chop
		task.delay(s.RiseTime, function()
			local tr = char:FindFirstChild("UpperTorso") :: BasePart?
			if not tr or not angels[char] then
				return
			end
			for i = 0, 2 do
				task.delay(i * 0.09, function()
					if tr.Parent then
						local cf = tr.CFrame * CFrame.Angles(0, i * 2.1, math.rad(-20 + 20 * i))
						Kit.slash(cf, {
							color = GOLD,
							core = WHITE,
							size = 11,
							time = 0.32,
							sweep = 1.4,
							darkCopy = false,
							thinAxis = "Y",
						})
					end
				end)
			end
			sfx("SeraphSwirl", tr)
		end)
		task.delay(s.RiseTime + s.HoverTime + s.DiveTime * 0.25, function()
			local tr = char:FindFirstChild("UpperTorso") :: BasePart?
			local rt = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if tr and rt then
				local look = rt.CFrame - rt.Position
				local cf = CFrame.new(tr.Position) * look * CFrame.new(0, -1, -2) * CFrame.Angles(0, 0, math.pi / 2)
				Kit.slash(cf, {
					color = GOLD,
					core = WHITE,
					size = 16,
					time = 0.3,
					sweep = -1.1,
					darkCopy = false,
					thinAxis = "Y",
				})
			end
		end)
	end
	if char then
		local clod = Kit.budget.lod(point, mine)
		wingDrift(char, flight + 0.9, clod)
		task.delay(s.RiseTime, function()
			gather(char, point, normal, r, s.HoverTime, clod)
		end)
		task.delay(s.RiseTime + s.HoverTime, function()
			afterimages(char, s.DiveTime + 0.04, clod)
		end)
	end
	if root and mine then
		moveOwnBody(root, data, s)
		cinematic(flight + s.WaveTime + 1.6, flight)
	end
	-- the world dims while the angel rises (released by the strike)
	local stage = Kit.stage({ manual = true, from = point, range = r * 6 })

	-- the holy sigil: drawn on the ground at full size (frame one), slowly turning, brightening toward the dive
	local base = CFrame.lookAt(point, point + normal) * CFrame.Angles(-math.pi / 2, 0, 0) -- Y along the normal
	local sigil = meshPart("SeraphSigil", { Material = Enum.Material.Neon, Color = GOLD, Transparency = 0.35 })
	sigil.Size = Vector3.new(r * 2, 0.06, r * 2)
	sigil.CFrame = base + normal * 0.08
	local inner = meshPart("SeraphSigil", { Material = Enum.Material.Neon, Color = PALE, Transparency = 0.5 })
	inner.Size = Vector3.new(s.InnerRadius * 2, 0.06, s.InnerRadius * 2)
	inner.CFrame = base + normal * 0.1
	local fill = Common.part({ -- a faint dark-gold fill so the whole danger zone reads
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, r * 2, r * 2),
		CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.rad(90), 0) + normal * 0.04,
		Color = DEEP,
		Transparency = 0.88,
	})
	-- gold motes rising off the whole circle
	local moteHolder =
		Common.part({ Size = Vector3.new(r * 1.8, 0.2, r * 1.8), CFrame = base + normal * 0.3, Transparency = 1 })
	local motes = Common.emitter(moteHolder, {
		Texture = Common.Tex.Sparkle,
		Color = ColorSequence.new(PALE, GOLD),
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.8, 1.4),
		Speed = NumberRange.new(4, 10),
		EmissionDirection = Enum.NormalId.Top,
		Rate = math.floor(70 * math.clamp(lod, 0.25, 1)),
	})
	-- a shaft of light from the sky onto the centre, thickening toward the dive
	local shaftH = 90
	local shaft = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(shaftH, 0.4, 0.4),
		CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.rad(90), 0) + normal * (shaftH / 2),
		Material = Enum.Material.Neon,
		Color = PALE,
		Transparency = 0.5,
	})
	local glowShaft = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(shaftH, 2, 2),
		CFrame = shaft.CFrame,
		Material = Enum.Material.Neon,
		Color = GOLD,
		Transparency = 0.88,
	})
	local light = Kit.floorLight(point, GOLD, r, 3, flight + 0.3, { mine = mine, grow = flight, growTo = 0.5 })
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		motes.Enabled = false
		if light then
			Kit.popLight(light)
		end
		stage:pulse(nil, nil)
		task.delay(0.35, function()
			stage:release()
		end)
		sigil:Destroy() -- cut on the impact frame (the flash covers it)
		inner:Destroy()
		Kit.fade({ fill, shaft, glowShaft }, 0.15)
		Common.cleanup(moteHolder, 1.6)
	end
	casts[key(data)] = { stop = stop }
	for _, p in ipairs({ sigil, inner, fill, shaft, glowShaft, moteHolder }) do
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
		local k = math.clamp(t / flight, 0, 1)
		local turn = CFrame.Angles(0, t * 0.35, 0)
		sigil.CFrame = (base + normal * 0.08) * turn
		inner.CFrame = (base + normal * 0.1) * CFrame.Angles(0, -t * 0.8, 0)
		sigil.Transparency = 0.35 - 0.3 * k + 0.05 * math.sin(t * 14)
		inner.Transparency = 0.5 - 0.35 * k
		fill.Transparency = 0.88 - 0.12 * k
		local w = 0.4 + 2.2 * k * k
		shaft.Size = Vector3.new(shaftH, w, w)
		glowShaft.Size = Vector3.new(shaftH, w * 3.5, w * 3.5)
		shaft.Transparency = 0.5 - 0.35 * k
		return true
	end)
	-- the warning locks on now; the choir's shout, the reverse cymbal's swell and the dive whoosh peak on the impact
	sfx("SeraphWarn", point)
	local follow: Vector3 | Instance = root or point
	sfx("SeraphChoir", follow, flight - 1.85)
	sfx("SeraphSwell", follow, flight - 1.7)
	sfx("SeraphWhoosh", follow, flight - 0.55)
end

-- ===== strike: the impact and the rock wave =====

-- one jagged slab with its glowing seam, bursting up at `at`, leaning outward; returns its parts
local function slab(at: Vector3, up: Vector3, outward: Vector3, scale: number, look): { BasePart }
	local def = SLABS[math.random(1, #SLABS)]
	local mat = (look and look.material) or Enum.Material.Slate
	if mat == Enum.Material.Grass or mat == Enum.Material.LeafyGrass or mat == Enum.Material.Sand then
		mat = Enum.Material.Rock
	end
	local v = 0.85 + math.random() * 0.3 -- every slab a little different; the floor colour is ignored (grass slabs read as moss)
	local col = Color3.new(ROCK.R * v, ROCK.G * v, ROCK.B * v)
	mat = Enum.Material.Slate
	local _ = look
	local rock = meshPart(def.slab, { Material = mat, Color = col })
	rock.Size *= scale
	local seam = meshPart(def.seam, { Material = Enum.Material.Neon, Color = WHITE })
	seam.Size *= scale
	local axis = up:Cross(outward)
	axis = if axis.Magnitude > 1e-3 then axis.Unit else Vector3.xAxis
	-- Y along up, leaning toward `outward` (a turn about up x outward), a random twist
	local final = CFrame.new(at)
		* CFrame.fromAxisAngle(axis, math.rad(6 + math.random() * 16))
		* CFrame.fromMatrix(Vector3.zero, axis, up)
		* CFrame.Angles(0, math.random() * 6.28, 0)
	local sunk = final - up * (3.6 * scale)
	local soff, eoff = def.soff * scale, def.eoff * scale
	local function place(cf: CFrame)
		rock.CFrame = cf * CFrame.new(soff)
		seam.CFrame = cf * CFrame.new(eoff)
	end
	place(sunk)
	Kit.every(function(_dt, t)
		if not rock.Parent then
			return false
		end
		-- burst up past the final spot in 0.12 s, settle back in 0.12 s
		local cf
		if t < 0.12 then
			local k = t / 0.12
			cf = sunk:Lerp(final + up * 0.7 * scale, 1 - (1 - k) ^ 2)
		elseif t < 0.24 then
			local k = (t - 0.12) / 0.12
			cf = (final + up * 0.7 * scale):Lerp(final, k * k * (3 - 2 * k))
		else
			place(final)
			return false
		end
		place(cf)
		return true
	end)
	Kit.crystalGlow(seam, { color = GOLD, core = WHITE, dark = SCORCH, coolTime = 2.4, hold = 1.4 })
	return { rock, seam }
end

function SeraphsVerdict.strike(data)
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
	local base = CFrame.lookAt(point, point + normal) * CFrame.Angles(-math.pi / 2, 0, 0) -- Y along the normal

	-- frame one: the peak
	Kit.starFlash(point + normal * 3, GOLD, 46, 3, { core = WHITE })
	local crownGold = meshPart("SeraphCrown", { Material = Enum.Material.Neon, Color = GOLD, Transparency = 0.1 })
	crownGold.Size = Vector3.new(2.21, 3.2, 2.76) * 5.2
	crownGold.CFrame = base * CFrame.new(0, crownGold.Size.Y / 2 - 0.5, 0) * CFrame.Angles(0, math.random() * 6.28, 0)
	local crownCore = meshPart("SeraphCrown", { Material = Enum.Material.Neon, Color = WHITE })
	crownCore.Size = crownGold.Size * 0.82
	crownCore.CFrame = crownGold.CFrame * CFrame.new(0, -crownGold.Size.Y * 0.09, 0)
	Kit.fade(crownCore, 0.18, { thin = "XZ" })
	Kit.fade(crownGold, 0.5, { thin = "XZ", delay = 0.06 })
	local pillar = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(120, 7, 7),
		CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.rad(90), 0) + normal * 60,
		Material = Enum.Material.Neon,
		Color = WHITE,
	})
	local pillarGlow = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(120, 16, 16),
		CFrame = pillar.CFrame,
		Material = Enum.Material.Neon,
		Color = GOLD,
		Transparency = 0.6,
	})
	Kit.fade(pillar, 0.35, { thin = "YZ" })
	Kit.fade(pillarGlow, 0.5, { thin = "YZ" })
	Kit.floorLight(point, GOLD, r * 1.2, 5, 1.2, { budget = budget })
	sfx("SeraphChoirHit", point)
	sfx("SeraphSmash", point)
	sfx("SeraphBlade", point)
	sfx("SeraphBoom", point)
	local cam = workspace.CurrentCamera
	local dist = (cam.CFrame.Position - point).Magnitude
	if mine or dist < r * 2.5 then
		shake(if mine then 1.6 else 1.6 * math.clamp(1 - dist / (r * 2.5), 0.2, 1))
	end
	if not mine then -- a short stage for everyone near (the caster's own was pulsed by the rise's stop)
		Kit.stage({ from = point, range = r * 3, hold = 0.2 })
	end

	-- the landing pose holds with the sword in the ground; then the sword shatters into feathers and the wings fold
	if char then
		startAnim(char, impactTime(s))
		local sw = swords[char]
		if sw and sw.trail then
			task.delay(0.12, function()
				sw.trail.Enabled = false
			end)
		end
	end
	task.delay(0.9, function()
		if char then
			removeSword(char, true)
		end
	end)
	task.delay(1.0, function()
		local ut = char and char:FindFirstChild("UpperTorso")
		if ut then
			sfx("SeraphFold", ut)
		end
		if char then
			removeAngel(char)
		end
	end)

	-- two shockwaves racing over the ground (white then gold) and slanted rays of light striking from the sky
	do
		local _, ringAtt = Common.anchor(CFrame.lookAt(point + normal * 0.6, point + normal * 2), 2)
		Common.sharpRing(ringAtt, WHITE, SCORCH, 6, r * 2.3, 0.4)
		task.delay(0.1, function()
			Common.sharpRing(ringAtt, GOLD, SCORCH, 4, r * 2.7, 0.7)
		end)
		local rays = math.max(3, math.floor(7 * lod))
		for i = 1, rays do
			task.delay(0.03 * i, function()
				local a = math.random() * math.pi * 2
				local tilt = (normal * 3 + Vector3.new(math.cos(a), 0, math.sin(a))).Unit
				skyShaft(
					point + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random() * r * 0.25,
					0.35 + math.random() * 0.4,
					0.5 + math.random() * 0.3,
					tilt
				)
			end)
		end
		skyShaft(point, 2.2, 0.7)
	end
	-- holy embers drifting up over the whole area while the rocks stand
	do
		local area = Common.part({
			Size = Vector3.new(r * 1.8, 0.2, r * 1.8),
			CFrame = base * CFrame.new(0, 0.6, 0),
			Transparency = 1,
		})
		local em = Common.emitter(area, {
			Texture = Common.Tex.Sparkle,
			Color = ColorSequence.new(WHITE, GOLD),
			Size = Common.nseq({ { 0, 0.5 }, { 0.5, 0.35 }, { 1, 0 } }),
			Lifetime = NumberRange.new(1.4, 2.4),
			Speed = NumberRange.new(2, 5),
			Acceleration = normal * 1.5,
			SpreadAngle = Vector2.new(20, 20),
			EmissionDirection = Enum.NormalId.Top,
			LightEmission = 1,
			Rate = math.floor(40 * lod),
		})
		task.delay(s.RockStay - 0.6, function()
			em.Enabled = false
		end)
		Common.cleanup(area, s.RockStay + 2.5)
	end

	-- the scorched centre and the glowing cracks racing out with the wave
	Kit.groundMark("gouge", point, normal, s.InnerRadius * 1.6, { el = el(), budget = budget })
	local cracks = meshPart("SeraphCracks", { Material = Enum.Material.Neon, Color = WHITE })
	local full = Vector3.new(r * 2.05, 0.08, r * 2.05)
	cracks.Size = full * 0.1
	local ccf = base * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, math.random() * 6.28, 0)
	cracks.CFrame = ccf
	local glow =
		Kit.crystalGlow(cracks, { color = GOLD, core = WHITE, dark = SCORCH, coolTime = s.RockStay - 0.5, hold = 1.5 })
	Kit.every(function(_dt, t)
		if not cracks.Parent then
			return false
		end
		local k = math.clamp(t / s.WaveTime, 0, 1)
		k = 1 - (1 - k) ^ 2
		cracks.Size = Vector3.new(full.X * (0.1 + 0.9 * k), full.Y, full.Z * (0.1 + 0.9 * k))
		cracks.CFrame = ccf
		return k < 1
	end)
	task.delay(1.5, function() -- the cracks glow, cool, and are gone before the slabs crumble
		glow:stop()
		Kit.fade(cracks, 0.9)
	end)

	-- the impact core: sparks, embers, dark smoke rolling out
	local _, att = Common.anchor(CFrame.lookAt(point + normal * 1.5, point + normal * 3), 3)
	Kit.sparks(att, 60, { el = el(), dir = normal, spread = 75, budget = budget })
	Kit.flipBurst(point + normal * 2, "EmberSpecks", 30, { Color = ColorSequence.new(GOLD) }, { budget = budget })
	if lod >= 0.5 then
		Common.burst(
			att,
			6,
			Kit.flip("SmokeRoll", {
				Color = ColorSequence.new(Color3.fromRGB(45, 38, 30)),
				Size = Common.nseq({ { 0, 6 }, { 1, 14 } }),
				Lifetime = NumberRange.new(1.2, 2),
				Speed = NumberRange.new(10, 18),
				SpreadAngle = Vector2.new(80, 80),
			})
		)
	end

	-- the rock wave: rings of slabs bursting up as the wave passes (fewer far away / on weak computers)
	local look = Ground.find(point + normal, normal, 8)
	local ringCount = 6
	local right = normal:Cross(Vector3.xAxis)
	if right.Magnitude < 0.1 then
		right = normal:Cross(Vector3.zAxis)
	end
	right = right.Unit
	local fwd = normal:Cross(right).Unit
	for ring = 1, ringCount do
		local rad = r * (ring / ringCount) - 1.2
		local delay = s.WaveTime * (rad / r)
		task.delay(math.max(delay, 0), function()
			local spacing = 9 / math.max(lod, 0.35)
			local count = math.max(5, math.floor(2 * math.pi * rad / spacing))
			local offset = math.random() * math.pi * 2
			local parts = {}
			for i = 1, count do
				local a = offset + (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.25
				local out = (right * math.cos(a) + fwd * math.sin(a)).Unit
				local spot = point + out * (rad + (math.random() - 0.5) * 1.5)
				local g = Ground.find(spot + normal * 4, normal, 12)
				if g then
					local sc = (0.7 + math.random() * 0.55) * (1.2 - 0.45 * ring / ringCount)
					for _, p in ipairs(slab(g.position, g.normal, out, sc, g)) do
						table.insert(parts, p)
					end
				end
			end
			-- the dust wall and gold streaks thrown out along this ring
			local dustCol = ((look and look.color) or PALE):Lerp(Color3.fromRGB(60, 52, 44), 0.5)
			for i = 1, math.max(3, math.floor(6 * lod)) do
				local a = offset + i / 6 * math.pi * 2
				local spot = point + (right * math.cos(a) + fwd * math.sin(a)) * rad + normal
				Kit.flipBurst(spot, "DustBurst", 2, {
					Color = ColorSequence.new(dustCol),
					Size = Common.nseq({ { 0, 4 }, { 1, 9 } }),
					Lifetime = NumberRange.new(0.8, 1.4),
				}, { budget = budget })
			end
			Common.disc(point + normal * 0.2, normal, GOLD, rad * 2, rad * 2 + 3, 0.3, 0.4)
			if ring == 1 or ring == ringCount then
				Common.sound("WallUp", point + (right * rad))
			end
			-- crumble in wave order after RockStay
			task.delay(s.RockStay - delay, function()
				Kit.removeInOrder(
					parts,
					0.015,
					"stone",
					{ color = ROCK, core = PALE, dark = SCORCH, budget = Kit.budget.new(point, mine) }
				)
			end)
			for _, p in ipairs(parts) do
				Common.cleanup(p, s.RockStay + 3)
			end
		end)
	end
end

function SeraphsVerdict.victim(data)
	-- the struck body flashes gold (the hit itself is drawn by BodyHit)
	if data.victim then
		Kit.hitOverlay(data.victim, GOLD)
	end
end

return SeraphsVerdict
