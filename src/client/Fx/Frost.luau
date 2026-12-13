-- Frost element helpers (VFX overhaul phase C, Docs/VfxReference/PHASE_C_BRIEF.md): the building blocks every
-- Frost spell shares, copied from the approved Frost Nova (Fx/FrostNova.luau) so all ice looks the same.
-- Look reference: Docs/VfxReference/frost_breakdown.md ("navy world, cyan body, white edges, one lavender accent
-- on fast things; overexposed white birth, cooling to cyan in 150-250 ms; pop in and out hard under mist").
--
--   Frost.crystal(name, baseCf, length, wide?) -> Crystal   a SOLID crystal (CrystalArm / CrystalSpireB /
--        CrystalShardC / IceLance ... with its *_Look texture, lit from inside by the emissive) under a white Neon
--        shell. baseCf: its foot, Y axis = the way it points. Starts hidden: Frost.grow(c) shows it.
--   Frost.grow(c, opts?)      70 % on frame one, overshoot, settle; the shell cools white -> lavender -> gone
--   Frost.heatUp(c, time)     the glow ramps back to white just before it pops (the reel's exit beat)
--   Frost.popInOrder(list, gap, el, budget, heat?)   heat up, then Kit.removeInOrder "ice" (one by one)
--   Frost.mist(props)         FrostMist flipbook emitter preset (white, soft); Frost.puff(at, n, size, budget)
--   Frost.streaks(at, n, opts)  lavender speed streaks (white at birth); Frost.chips(at, n, opts) cyan flakes
--   Frost.frostSheet(center, normal, size, life)   white frost glow + dark-blue stain on the ground
--   Frost.palm(char)          the open right palm (point + outward direction), like Fireball's palm ball
--   Frost.hitNear(center, r, caster, el)   hit overlay on every body in a radius (area spells)
--   Frost.everyFrame / afterFrames / emitAlong / groundUnder / outDir   small timing and placing helpers

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Frost = {}

-- the frost reel's palette (frost_breakdown.md "The global look"; same values as Frost Nova)
Frost.WHITE = Color3.new(1, 1, 1)
Frost.ICE = Color3.fromRGB(108, 200, 230) -- mid cyan crystal body
Frost.EDGE = Color3.fromRGB(223, 248, 255) -- near-white edges and mist
Frost.LAVENDER = Color3.fromRGB(216, 184, 240) -- the one accent, only on fast-moving bits
Frost.DEEP = Color3.fromRGB(29, 110, 143) -- the inside of facets (darker teal), for orb interiors

local WHITE, ICE, EDGE, LAVENDER = Frost.WHITE, Frost.ICE, Frost.EDGE, Frost.LAVENDER

-- ===== timing =====

-- Run fn(dt, t) every rendered frame until it returns false (the kit's one shared loop; an error stops only fn).
function Frost.everyFrame(fn: (number, number) -> boolean)
	Kit.every(fn)
end

-- Run fn after n rendered frames (frame-exact cuts).
function Frost.afterFrames(n: number, fn: () -> ())
	Kit.afterFrames(n, fn)
end

-- Roblox emits every particle of a frame at the emitter's last position, so one moving emitter can only emit at
-- one place per frame. This spreads the places over frames, `lanes` emitters at a time (jobs: { cf, n }).
function Frost.emitAlong(props, jobs: { { cf: CFrame, n: number } }, lanes: number)
	if #jobs == 0 then
		return
	end
	local life = (props.Lifetime :: NumberRange).Max + #jobs / lanes / 30 + 0.5
	local parts = {}
	local emitters = {}
	for i = 1, math.min(lanes, #jobs) do
		local holder, att = Common.anchor(jobs[i].cf, life)
		parts[i] = holder
		emitters[i] = Common.emitter(att, props)
	end
	local k = 0
	Frost.everyFrame(function()
		for i, e in ipairs(emitters) do
			k += 1
			local job = jobs[k]
			if not job then
				return false
			end
			parts[i].CFrame = job.cf
			e:Emit(job.n)
		end
		return k < #jobs
	end)
end

-- ===== placing =====

-- The ground under pos: its point and normal, and whether there was ground at all.
function Frost.groundUnder(pos: Vector3, ignore: Instance?, reach: number?): (Vector3, Vector3, boolean)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if ignore then { ignore, Common.Folder } else { Common.Folder }
	local hit = workspace:Raycast(pos, Vector3.new(0, -(reach or 14), 0), params)
	if hit then
		return hit.Position, hit.Normal, true
	end
	return pos - Vector3.new(0, 3, 0), Vector3.yAxis, false
end

-- A frame on the ground plane round `normal`: an outward direction at angle a.
function Frost.outDir(normal: Vector3, a: number): Vector3
	local ref = if math.abs(normal.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local r = ref:Cross(normal).Unit
	local b = normal:Cross(r)
	return (r * math.cos(a) + b * math.sin(a)).Unit
end

-- The open right palm: a point just off it and the way the palm faces (R15 right hand: the palm faces the
-- hand's -X; pulled a little up so things sit on the hand). Without an R15 hand: the spell's Source point.
function Frost.palm(char: Model, spellId: string?, lift: number?): (Vector3?, Vector3)
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local out = (-cf.RightVector + Vector3.yAxis * 0.6).Unit
		return cf.Position - cf.UpVector * 0.15 + out * (hand.Size.X * 0.5 + (lift or 0.25)), out
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return Common.castPoint(char, spellId), if root then root.CFrame.LookVector else Vector3.zAxis
end

-- ===== the solid crystal (Frost Nova's, shared) =====

local lookFolder: Instance? = nil
local function lookTemplate(name: string): SurfaceAppearance?
	if not lookFolder then
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		lookFolder = assets and assets:FindFirstChild("VfxMeshes")
	end
	local t = lookFolder and lookFolder:FindFirstChild(name .. "_Look")
	return if t and t:IsA("SurfaceAppearance") then t else nil
end

-- Emissive on the crystal texture (EmissiveMaskContent = its own colour map, so the white facet edges glow most):
-- this is what makes the ice read lit-from-inside cyan with white edges, and it drives the flash and cool-down.
local EMIT_HOT = 7
local EMIT_HOLD = 1.6
local EMIT_TINT = Color3.fromRGB(90, 195, 240)
Frost.EMIT_HOLD = EMIT_HOLD

local function setEmissive(look: SurfaceAppearance, strength: number, tint: Color3, mask: boolean): boolean
	return pcall(function()
		local l = look :: any
		if mask then
			l.EmissiveMaskContent = Content.fromUri(l.ColorMap)
		end
		l.EmissiveStrength = strength
		l.EmissiveTint = tint
	end)
end

export type Crystal = {
	part: MeshPart,
	shell: MeshPart,
	look: SurfaceAppearance?,
	length: number,
	k: number,
	place: (k: number) -> (),
	setBase: (cf: CFrame) -> (),
	tip: () -> Vector3,
	glow: (strength: number, tint: Color3) -> (),
}

-- Meshes tried in turn when one is missing (new Blender meshes fall back to the Phase A crystals).
local FALLBACK = {
	IceLance = { "IceLance", "CrystalSpireB", "CrystalShardC" },
	IceChunk = { "IceChunk", "CrystalShardC" },
	IceShell = { "IceShell", "CrystalArm" },
}

local function cloneCrystal(name: string): (MeshPart?, string)
	for _, n in ipairs(FALLBACK[name] or { name, "CrystalShardC" }) do
		local p = Mesh.clone(n, {
			Material = Enum.Material.SmoothPlastic,
			Color = ICE,
			Transparency = 1,
		})
		if p then
			return p, n
		end
	end
	return nil, name
end

-- A crystal whose foot sits at baseCf (its Y axis = the way it points), `length` studs long, scaled about its
-- base (the mesh's PivotFrac). wide stretches its width. Starts hidden; Frost.grow shows it.
function Frost.crystal(name: string, baseCf: CFrame, length: number, wide: number?): Crystal?
	local p, used = cloneCrystal(name)
	if not p then
		return nil
	end
	local tpl = lookTemplate(used)
	local look: SurfaceAppearance? = nil
	if tpl then
		local l = tpl:Clone()
		if setEmissive(l, EMIT_HOT, WHITE, true) then
			look = l
		end
		l.Parent = p
	end
	local w = wide or 1
	local s0 = p.Size * Vector3.new(w, 1, w)
	local scale = length / s0.Y
	local frac: Vector3 = p:GetAttribute("PivotFrac") or Vector3.new(0, -0.5, 0)
	local cfBase = baseCf
	-- the white-hot shell over it (Neon, no texture): covers the pop, then cools and thins away
	local shell = p:Clone()
	shell:ClearAllChildren()
	shell.Material = Enum.Material.Neon
	shell.Color = WHITE
	shell.Transparency = 1
	pcall(function()
		shell.TextureID = ""
	end)
	shell.Parent = p -- destroyed with the crystal
	local c = {} :: any
	c.part = p
	c.shell = shell
	c.look = look
	c.length = length
	c.k = 0.05
	function c.place(k: number)
		c.k = k
		local size = s0 * scale * k
		p.Size = size
		p.CFrame = cfBase * CFrame.new(-size * frac)
		if shell.Transparency < 1 then
			local ss = size * 1.05
			shell.Size = ss
			shell.CFrame = cfBase * CFrame.new(-ss * frac) * CFrame.new(0, -size.Y * 0.01, 0)
		end
	end
	function c.setBase(cf: CFrame)
		cfBase = cf
		c.place(c.k)
	end
	function c.tip(): Vector3
		return (cfBase * CFrame.new(0, length * c.k, 0)).Position
	end
	function c.glow(strength: number, tint: Color3)
		if c.look and not setEmissive(c.look, strength, tint, false) then
			c.look = nil
		end
	end
	c.place(0.05)
	return c :: Crystal
end

-- Show a crystal: 70 % on frame one, overshoot to 112 % on frame two, settle by ~130 ms. The Neon shell is solid
-- white for 3 frames, then goes lavender and thins out; under it the glow cools from white to cyan by ~250 ms.
-- opts.settle: final size share (default 1); opts.lavender = false keeps the shell white -> cyan;
-- opts.hold: the emissive it settles at (default EMIT_HOLD).
function Frost.grow(c: Crystal, opts: any?)
	local o = opts or {}
	local final = o.settle or 1
	local holdGlow = o.hold or EMIT_HOLD
	local accent = if o.lavender == false then EDGE else LAVENDER
	c.part.Transparency = 0
	c.shell.Transparency = 0
	c.shell.Color = WHITE
	c.place(0.7 * final)
	local frames = 0
	local shellEnd = if c.look then 1 else 0.72
	Frost.everyFrame(function(_dt, t)
		if not c.part.Parent then
			return false
		end
		frames += 1
		local k
		if frames <= 1 then
			k = 0.7
		elseif t < 0.05 then
			k = 1.12
		else
			k = 1.12 - 0.12 * math.min((t - 0.05) / 0.09, 1)
		end
		c.place(k * final)
		if frames > 3 then
			local q = math.min((t - 0.05) / 0.16, 1)
			c.shell.Color = if q < 0.4 then WHITE:Lerp(accent, q / 0.4) else accent:Lerp(ICE, (q - 0.4) / 0.6)
			c.shell.Transparency = shellEnd * q ^ 0.6
			local e = math.min((t - 0.05) / 0.22, 1)
			c.glow(EMIT_HOT + (holdGlow - EMIT_HOT) * (1 - (1 - e) ^ 2), WHITE:Lerp(EMIT_TINT, e))
		end
		return t < 0.32
	end)
end

-- Show a crystal at once at full size (for things that are moved every frame, e.g. on a projectile): the shell
-- flash and cool-down only.
function Frost.flashIn(c: Crystal)
	c.part.Transparency = 0
	c.shell.Transparency = 0
	c.shell.Color = WHITE
	c.place(1)
	local frames = 0
	local shellEnd = if c.look then 1 else 0.72
	Frost.everyFrame(function(_dt, t)
		if not c.part.Parent then
			return false
		end
		frames += 1
		if frames > 2 then
			local q = math.min((t - 0.04) / 0.18, 1)
			c.shell.Color = if q < 0.4 then WHITE:Lerp(LAVENDER, q / 0.4) else LAVENDER:Lerp(ICE, (q - 0.4) / 0.6)
			c.shell.Transparency = shellEnd * q ^ 0.6
			c.glow(EMIT_HOT + (EMIT_HOLD - EMIT_HOT) * q, WHITE:Lerp(EMIT_TINT, q))
		end
		return t < 0.25
	end)
end

-- The exit beat: the glow ramps back up to white just before it pops.
function Frost.heatUp(c: Crystal, time: number)
	if not c.look then
		return
	end
	Frost.everyFrame(function(_dt, t)
		if not c.part.Parent then
			return false
		end
		local e = math.min(t / time, 1)
		c.glow(EMIT_HOLD + (EMIT_HOT * 0.7 - EMIT_HOLD) * e * e, EMIT_TINT:Lerp(WHITE, e))
		return e < 1
	end)
end

-- Heat up, then pop every crystal one by one in the order given (white for 2 frames, a mist puff and chips).
-- Returns the seconds until the last is gone.
function Frost.popInOrder(list: { Crystal }, gap: number, el, budget, heat: number?): number
	local h = heat or 0.16
	local parts = {}
	for i, c in ipairs(list) do
		table.insert(parts, c.part)
		task.delay((i - 1) * gap, function()
			Frost.heatUp(c, h)
		end)
	end
	return h + Kit.removeInOrder(parts, gap, "ice", { el = el, color = ICE, core = EDGE, budget = budget, delay = h })
end

-- ===== particles =====

-- The FrostMist flipbook as an emitter preset (white, soft, lit a little); props override.
function Frost.mist(props: any?)
	local base = {
		Color = ColorSequence.new(EDGE),
		LightEmission = 0.45,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.7, 1.1),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Kit.flip("FrostMist", base)
end

-- A puff of frost mist (the transition cover for pop-ins and pop-outs).
function Frost.puff(at: any, n: number, size: number, budget, props: any?)
	local p = {
		Size = Common.nseq({ { 0, size * 0.6 }, { 1, size * 1.4 } }),
		Speed = NumberRange.new(size * 0.4, size * 1.2),
		Drag = 3,
		Lifetime = NumberRange.new(0.6, 0.9),
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return Kit.flipBurst(at, "FrostMist", n, Frost.mist(p), { budget = budget })
end

-- Lavender speed streaks: white at birth, the frost reel's accent on fast things.
function Frost.streaks(at: any, n: number, opts: any?)
	local o = table.clone(opts or {})
	o.core = o.core or WHITE
	o.color = o.color or LAVENDER
	o.size = o.size or 0.18
	return Kit.sparks(at, n, o)
end

-- Small cyan ice flakes thrown off (slow, a little gravity, tumbling).
function Frost.chips(att: Attachment, n: number, props: any?)
	local base = {
		Texture = Common.Tex.Shard,
		Color = Common.seq(EDGE, ICE),
		LightEmission = 0.6,
		LightInfluence = 0.3,
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0.1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		Speed = NumberRange.new(6, 14),
		Drag = 1.5,
		Acceleration = Vector3.new(0, -16, 0),
		SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Front,
		Lifetime = NumberRange.new(0.6, 1.1),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Common.burst(att, n, base)
end

-- Snow glitter hanging in the air (4-point glints).
function Frost.glitterProps(props: any?)
	local base = {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, EDGE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.4 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 2),
		Acceleration = Vector3.new(0, -1.5, 0),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 20),
		Lifetime = NumberRange.new(0.4, 0.9),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- A thin white trail on an attachment pair (charge ribbons, rising wisps, speed lines).
function Frost.trail(holder: BasePart, width: number, life: number, alpha: number?): Trail
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -width / 2, 0)
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, width / 2, 0)
	a1.Parent = holder
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.FaceCamera = true
	tr.Lifetime = life
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE),
		ColorSequenceKeypoint.new(0.45, EDGE),
		ColorSequenceKeypoint.new(1, LAVENDER),
	})
	tr.Transparency = Common.nseq({ { 0, alpha or 0 }, { 0.6, 0.4 }, { 1, 1 } })
	tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	tr.Parent = holder
	return tr
end

-- A glow sheath for a flying piece of ice: a white-hot core line with a cyan rim and a soft halo (Kit.beam, faces
-- the camera) laid along the holder's look axis (-Z forward), `len` studs long. Reads as a bright streak at any
-- distance, with flipbooks off too. Returns its Beams (pass them to Kit.fade).
function Frost.sheath(holder: BasePart, len: number, width: number, el, alpha: number?): { Beam }
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0, len * 0.5)
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 0, -len * 0.5)
	a1.Parent = holder
	return Kit.beam(a0, a1, {
		el = el,
		core = WHITE,
		color = EDGE:Lerp(el.Primary, 0.5),
		width = width,
		halo = 2.6,
		alpha = alpha or 0.15,
		taper = 0.55,
	})
end

-- A shatter: n solid ice chunks (IceChunk, else CrystalShardC) flung out from `at` round `dir`, tumbling under
-- gravity, cooling from frost white to ice and fading. size = chunk scale (about 1 = a stud across).
function Frost.shatter(at: Vector3, dir: Vector3, n: number, size: number, speed: number?)
	local name = if Mesh.has("IceChunk") then "IceChunk" else "CrystalShardC"
	local sp = speed or 22
	for i = 1, n do
		local o = (dir + Frost.outDir(dir, i / n * math.pi * 2 + math.random() * 0.6) * 1.3).Unit
		Mesh.play(name, {
			cf = CFrame.new(at) * Mesh.randomTurn(),
			scale = size * (0.6 + math.random() * 0.6),
			grow = 0.35,
			growEase = "in",
			vel = o * sp * (0.6 + math.random() * 0.7) + Vector3.new(0, sp * 0.35, 0),
			gravity = 60,
			drag = 0.5,
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
			time = 0.55 + math.random() * 0.3,
			hold = 0.75,
			material = Enum.Material.SmoothPlastic,
			color = WHITE,
			colorTo = ICE,
			alpha = { 0, 1 },
		})
	end
end

-- ===== the ground =====

-- White frost glow over the ground plus a faint dark-blue stain under it (the reel's residue); both fade.
function Frost.frostSheet(center: Vector3, normal: Vector3, size: number, life: number, el)
	local sheet = Common.part({
		Size = Vector3.new(size, 0.05, size),
		CFrame = Mesh.up(center + normal * 0.06, normal),
		Transparency = 1,
	})
	local frost = Instance.new("Decal")
	frost.Face = Enum.NormalId.Top
	frost.Texture = Common.Tex.Glow
	frost.Color3 = EDGE
	frost.Transparency = 0.3
	frost.Parent = sheet
	local stain = Instance.new("Decal")
	stain.Face = Enum.NormalId.Top
	stain.Texture = Common.Tex.Scorch or ""
	stain.Color3 = el.Dark
	stain.Transparency = 0.6
	stain.Parent = sheet
	task.delay(math.max(life - 1.4, 0), function()
		Common.tween(frost, 1.4, { Transparency = 1 }, Enum.EasingStyle.Sine)
		Common.tween(stain, 1.4, { Transparency = 1 }, Enum.EasingStyle.Sine)
	end)
	Common.cleanup(sheet, life + 0.2)
	return sheet
end

-- A flat white disc flashing on the ground for 2 frames, then a paler bigger frame, then gone (the reel's
-- ground flash before a formation).
function Frost.groundFlash(pos: Vector3, normal: Vector3, diameter: number)
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, diameter, diameter),
		CFrame = Mesh.up(pos + normal * 0.08, normal, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = WHITE,
		Material = Enum.Material.Neon,
	})
	Frost.afterFrames(2, function()
		disc.Size = Vector3.new(0.06, diameter * 1.2, diameter * 1.2)
		disc.Color = EDGE
		disc.Transparency = 0.4
	end)
	Frost.afterFrames(4, function()
		disc:Destroy()
	end)
end

-- ===== the charge in the palm (bolt and beam spells from the right hand) =====

export type PalmPiece = { name: string, rel: CFrame, length: number, wide: number? }

-- The cold gathering in the open right palm while a Frost spell charges (low contrast on purpose, so the release
-- is the first big bright shape): sparkle motes pulled in, a cold breath sinking off the hand, a glint, and at
-- `formAt` of the charge the spell's own crystals pop in on the palm under a small star flash and mist, then ride
-- the hand. opts:
--   pieces       { PalmPiece }: crystals in the palm frame (Y = out of the palm, or along the aim with alongAim)
--   alongAim     true: the palm frame's Y points where the caster faces (a held spear), not out of the palm
--   formAt       share of the charge when the crystals form (default 0.35)
--   grow         function(k) -> size share while charging after they formed (default: 1)
--   motes        particles pulled in over the charge (default 26)
-- Returns { stop(cancelled), crystals } (Charge.luau calls stop; released = the projectile takes over).
function Frost.palmCharge(data, windUp: number, opts: any)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local pos0 = Frost.palm(char, data.spell)
	if not pos0 then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(pos0, mine)
	local holder, att = Common.anchor(CFrame.new(pos0), windUp + 2)
	local t0 = os.clock()
	local done = false
	local crystals: { Crystal } = {}
	local formed = false

	local function frame(): CFrame?
		if not char.Parent then
			return nil
		end
		local p, out = Frost.palm(char, data.spell)
		if not p then
			return nil
		end
		if opts.alongAim then
			local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local aim = if root then root.CFrame.LookVector else out
			return Mesh.along(p, aim, 0)
		end
		return Mesh.along(p, out, 0)
	end

	-- sparkle motes pulled in to the palm, a cold breath sinking off it, a glint twinkling on it
	local motes = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, EDGE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.22 }, { 1, 0.06 } }),
		Speed = NumberRange.new(-9, -6),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.22, 0.26),
		Rate = math.max(budget:take("particles", opts.motes or 26) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local breath = Common.emitter(
		att,
		Frost.mist({
			LightEmission = 0.15,
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, 0.5 }, { 1, 1.6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -4, 0),
			Lifetime = NumberRange.new(0.5, 0.7),
			Rate = 8,
		})
	)
	local glint = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.3 }, { 0.5, 1.1 }, { 1, 0 } }),
		Rotation = NumberRange.new(0, 15),
		RotSpeed = NumberRange.new(60, 90),
		Lifetime = NumberRange.new(0.16, 0.2),
		Rate = 6,
		LockedToPart = true,
	})
	Common.sound("ShardCast", holder)

	local function form(cf: CFrame)
		formed = true
		Kit.starFlash(cf.Position, el.Primary, 1.6, 2, { pop = false })
		Frost.puff(cf.Position, 2, 0.6, budget)
		for _, pc in ipairs(opts.pieces or {}) do
			local c = Frost.crystal(pc.name, cf * pc.rel, pc.length, pc.wide)
			if c then
				Frost.grow(c, { settle = if opts.grow then opts.grow(0) else 1 })
				table.insert(crystals, c)
			end
		end
	end

	local formAt = (opts.formAt or 0.35) * windUp
	Frost.everyFrame(function(_dt, t)
		if done then
			return false
		end
		local cf = frame()
		if not cf then
			return true
		end
		holder.CFrame = cf
		if not formed and t >= formAt then
			form(cf)
		end
		if formed then
			local k = math.clamp((t - formAt) / math.max(windUp - formAt, 0.05), 0, 1)
			local share = if opts.grow then opts.grow(k) else 1
			for i, c in ipairs(crystals) do
				local pc = (opts.pieces :: { PalmPiece })[i]
				if pc and c.part.Parent then
					-- after the pop (~0.32 s) the charge growth takes over the size
					if os.clock() - t0 - formAt > 0.33 then
						c.place(share)
					end
					c.setBase(cf * pc.rel)
				end
			end
		end
		return true
	end)

	local handle = { crystals = crystals }
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		motes.Enabled = false
		breath.Enabled = false
		glint.Enabled = false
		local parts = {}
		for _, c in ipairs(crystals) do
			table.insert(parts, c.part)
		end
		if cancelled then
			-- the crystals crack off the hand one by one, a puff of cold, the fizzle
			Kit.removeInOrder(parts, 0.03, "ice", { el = el, color = ICE, core = EDGE, budget = budget })
			Frost.puff(holder.Position, 3, 0.8, budget)
			Common.sound("CastFizzle", holder)
		else
			-- released: gone on this frame; the projectile's muzzle flash covers the swap
			for _, p in ipairs(parts) do
				p:Destroy()
			end
		end
	end
	return handle
end

-- ===== bodies =====

-- The hit overlay on every body within r of center (area spells: the messages carry no victim list).
function Frost.hitNear(center: Vector3, r: number, caster: Instance?, el)
	for _, body in ipairs(Targets.all()) do
		if body ~= caster then
			local br = Targets.root(body)
			if br and (br.Position - center).Magnitude <= r then
				Kit.hitOverlay(body, el.Primary)
			end
		end
	end
end

-- The model a hit part belongs to, if it is a body.
function Frost.bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

return Frost
