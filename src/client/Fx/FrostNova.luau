-- Frost Nova look (Frost + Slam, Source "Ground"; VFX overhaul trial, Docs/VfxReference/frost_breakdown.md
-- "Crystal star burst" + "Frost nova"). No wand: the caster draws cold wind in with both hands and slams the
-- palms on the ground (CastPose "FrostNova").
--
-- Charge (WindUp, low contrast on purpose so the release is the first big bright shape):
--   a thin frost rune (two hair-line circles + ticks, Beams) marks the nova's reach on the ground, thin white
--   wind ribbons (lavender tails) spiral up and in round the caster and tighten, sparkle motes are pulled in,
--   frost veins spread over the ground at the feet, a glint twinkles above the head.
-- Release (frame by frame):
--   f0  a flat white disc flashes on the ground + a star flash, the floor light, the rune goes
--   f1  6 tall spires burst up round the caster (70 % length on the first frame, then overshoot and settle)
--   f2  the sunburst: 5 long feathery arms out along the ground and 5 short ones between them
--   f3  a crown of needles at the end of each long arm
--   every crystal is a SOLID mesh (CrystalArm / CrystalSpireB / CrystalShardC with their *_Look texture,
--   lit from inside by the texture's emissive) under a white Neon shell; the shell goes lavender and thins
--   out while the crystal's own glow cools from overexposed white to cyan (~250 ms). Frost mist hides where
--   they meet the ground; lavender speed streaks fly off the arm tips.
--   Then frost on the ground, cold mist rolling out, chips thrown off, thin wisps rising from the middle.
-- Hold ~1.5 s, then the crystals pop ONE BY ONE in the order they appeared (Kit.removeInOrder "ice").
-- Struck bodies flash frost blue (Kit.hitOverlay; found here, the impact message has no victims).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local FrostNova = {}

-- the frost reel's palette (frost_breakdown.md "The global look")
local WHITE = Color3.new(1, 1, 1)
local ICE = Color3.fromRGB(108, 200, 230) -- mid cyan crystal body (#6CC8E6)
local EDGE = Color3.fromRGB(223, 248, 255) -- near-white edges and mist (#DFF8FF)
local LAVENDER = Color3.fromRGB(216, 184, 240) -- the one accent, only on fast-moving bits (#D8B8F0)

local HOLD = 1.5 -- seconds the crystals stand before they pop
local POP_GAP = 0.013 -- seconds between pops (reel: one or two per frame; ~0.4 s for the whole star)

local runes: { [Instance]: { stop: () -> () } } = {} -- caster -> rune telegraph handle (stopped on the slam)

-- Run fn(dt, t) every frame until it returns false.
local function everyFrame(fn: (number, number) -> boolean)
	local t = 0
	local c
	c = RunService.Heartbeat:Connect(function(dt)
		t += dt
		local ok, keep = pcall(fn, dt, t)
		if not ok or not keep then
			c:Disconnect()
		end
	end)
end

local function afterFrames(n: number, fn: () -> ())
	local count = 0
	everyFrame(function()
		count += 1
		if count >= n then
			fn()
			return false
		end
		return true
	end)
end

-- Roblox emits every particle of a frame at the emitter's last position, so one moving emitter can only emit at
-- one place per frame. This spreads the places over frames, `lanes` emitters at a time (jobs: { cf, n }).
local function emitAlong(props, jobs: { { cf: CFrame, n: number } }, lanes: number)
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
	everyFrame(function()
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

local function groundUnder(pos: Vector3, ignore: Instance?): (Vector3, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ignore or Common.Folder, Common.Folder }
	local hit = workspace:Raycast(pos, Vector3.new(0, -14, 0), params)
	if hit then
		return hit.Position, hit.Normal
	end
	return pos - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- A frame on the ground plane round `normal`: an outward direction at angle a.
local function outDir(normal: Vector3, a: number): Vector3
	local ref = if math.abs(normal.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local r = ref:Cross(normal).Unit
	local b = normal:Cross(r)
	return (r * math.cos(a) + b * math.sin(a)).Unit
end

-- ===== the solid crystal =====

local lookFolder: Instance? = nil
local function lookTemplate(name: string): SurfaceAppearance?
	if not lookFolder then
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		lookFolder = assets and assets:FindFirstChild("VfxMeshes")
	end
	local t = lookFolder and lookFolder:FindFirstChild(name .. "_Look")
	return if t and t:IsA("SurfaceAppearance") then t else nil
end

type Crystal = {
	part: MeshPart,
	shell: MeshPart,
	look: SurfaceAppearance?,
	place: (k: number) -> (),
	tip: () -> Vector3,
}

-- Emissive on the crystal texture (SurfaceAppearance.EmissiveMaskContent = its own colour map, so the white
-- facet edges glow most). This is what makes the ice read as the reel's lit-from-inside cyan with white edges in
-- a dark arena; it also drives the white-hot flash and the cool-down. Where it can't be set, a faint Neon shell
-- stays on instead.
local EMIT_HOT = 7 -- formation flash (overexposed white)
local EMIT_HOLD = 1.6 -- the hold
local EMIT_TINT = Color3.fromRGB(90, 195, 240)

local function setEmissive(look: SurfaceAppearance, mask: boolean): boolean
	return pcall(function()
		local l = look :: any
		if mask then
			l.EmissiveMaskContent = Content.fromUri(l.ColorMap)
		end
		l.EmissiveStrength = EMIT_HOT
		l.EmissiveTint = WHITE
	end)
end

-- A crystal standing on `base`, pointing along `dir`, `length` studs long, scaled about its base (the mesh's
-- PivotFrac). `wide` stretches its width (feathery arms). Starts hidden; grow() shows it.
local function crystal(name: string, base: Vector3, dir: Vector3, length: number, roll: number, wide: number?): Crystal?
	local p = Mesh.clone(name, {
		Material = Enum.Material.SmoothPlastic,
		Color = ICE,
		Transparency = 1,
	})
	if not p then
		return nil
	end
	local tpl = lookTemplate(name)
	local look: SurfaceAppearance? = nil
	if tpl then
		local l = tpl:Clone()
		if setEmissive(l, true) then
			look = l
		end
		l.Parent = p
	end
	local w = wide or 1
	local s0 = p.Size * Vector3.new(w, 1, w)
	local scale = length / s0.Y
	local frac: Vector3 = p:GetAttribute("PivotFrac") or Vector3.new(0, -0.5, 0)
	local baseCf = Mesh.along(base, dir, roll)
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
	local function place(k: number)
		local size = s0 * scale * k
		p.Size = size
		p.CFrame = baseCf * CFrame.new(-size * frac)
		local ss = size * 1.05
		shell.Size = ss
		shell.CFrame = baseCf * CFrame.new(-ss * frac) * CFrame.new(0, -size.Y * 0.01, 0)
	end
	place(0.05)
	return {
		part = p,
		shell = shell,
		look = look,
		place = place,
		tip = function()
			return base + dir * length
		end,
	}
end

-- Show a crystal: 70 % on frame one, overshoot to 112 % on frame two, settle to 100 % by ~130 ms.
-- The Neon shell is solid white for 3 frames, then goes lavender-white and thins out; under it the crystal's
-- own glow cools from overexposed white to cyan by ~250 ms.
local function grow(c: Crystal)
	c.part.Transparency = 0
	c.shell.Transparency = 0
	c.shell.Color = WHITE
	c.place(0.7)
	local frames = 0
	local look = c.look
	local shellEnd = if look then 1 else 0.72
	everyFrame(function(_dt, t)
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
		c.place(k)
		if frames > 3 then
			local q = math.min((t - 0.05) / 0.16, 1)
			c.shell.Color = if q < 0.4 then WHITE:Lerp(LAVENDER, q / 0.4) else LAVENDER:Lerp(ICE, (q - 0.4) / 0.6)
			c.shell.Transparency = shellEnd * q ^ 0.6
			if look then
				local e = math.min((t - 0.05) / 0.22, 1)
				local ok = pcall(function()
					local l = look :: any
					l.EmissiveStrength = EMIT_HOT + (EMIT_HOLD - EMIT_HOT) * (1 - (1 - e) ^ 2)
					l.EmissiveTint = WHITE:Lerp(EMIT_TINT, e)
				end)
				if not ok then
					look = nil
				end
			end
		end
		return t < 0.32
	end)
end

-- The reel's exit beat: the crystal's glow ramps back up to white just before it pops.
local function heatUp(c: Crystal, time: number)
	local look = c.look
	if not look then
		return
	end
	everyFrame(function(_dt, t)
		if not c.part.Parent then
			return false
		end
		local e = math.min(t / time, 1)
		pcall(function()
			local l = look :: any
			l.EmissiveStrength = EMIT_HOLD + (EMIT_HOT * 0.7 - EMIT_HOLD) * e * e
			l.EmissiveTint = EMIT_TINT:Lerp(WHITE, e)
		end)
		return e < 1
	end)
end

-- ===== the telegraph =====

-- A thin frost rune on the ground marking the nova's reach: two hair-thin circles and short ticks between
-- them, drawn with Beams (crisp at any size; the kit's ThinRing fallback gets studs thick at this radius).
-- Snaps in, turns slowly, and on .stop() the lines thin out in 0.15 s.
local function frostRune(center: Vector3, normal: Vector3, radius: number, el, life: number)
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = Mesh.up(center + normal * 0.08, normal) })
	Common.cleanup(holder, life + 0.5)
	local beams: { Beam } = {}
	local function line(a: Vector3, b: Vector3, width: number, color: Color3, alpha: number)
		local a0 = Instance.new("Attachment")
		a0.Position = a
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Position = b
		a1.Parent = holder
		local bm = Instance.new("Beam")
		bm.Attachment0 = a0
		bm.Attachment1 = a1
		bm.FaceCamera = true
		bm.Width0 = width
		bm.Width1 = width
		bm.Segments = 1
		bm.LightEmission = 1
		bm.LightInfluence = 0
		bm.Color = ColorSequence.new(color)
		bm.Transparency = NumberSequence.new(alpha)
		bm.Parent = holder
		table.insert(beams, bm)
	end
	local function circle(rad: number, n: number, width: number, color: Color3, alpha: number)
		for i = 0, n - 1 do
			local a, b = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
			line(
				Vector3.new(math.cos(a) * rad, 0, math.sin(a) * rad),
				Vector3.new(math.cos(b) * rad, 0, math.sin(b) * rad),
				width,
				color,
				alpha
			)
		end
	end
	circle(radius, 32, 0.22, EDGE:Lerp(el.Primary, 0.35), 0.15)
	circle(radius * 0.86, 28, 0.12, el.Primary, 0.4)
	for i = 0, 11 do -- rune ticks between the circles, every other one long
		local a = i / 12 * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local inner = if i % 2 == 0 then 0.76 else 0.86
		line(d * radius * inner, d * radius, 0.12, el.Primary, 0.35)
	end
	local t0 = os.clock()
	local stopping: number? = nil
	local cf0 = holder.CFrame
	everyFrame(function()
		if not holder.Parent then
			return false
		end
		local now = os.clock()
		if not stopping and now - t0 >= life then
			stopping = now
		end
		holder.CFrame = cf0 * CFrame.Angles(0, (now - t0) * 0.5, 0)
		if stopping then
			local k = math.min((now - stopping) / 0.15, 1)
			for _, bm in ipairs(beams) do
				bm.Width0 *= 1 - k * 0.5
				bm.Width1 = bm.Width0
			end
			if k >= 1 then
				holder:Destroy()
				return false
			end
		end
		return true
	end)
	return {
		stop = function()
			if not stopping then
				stopping = os.clock()
			end
		end,
	}
end

-- ===== charge =====

function FrostNova.charge(data)
	local char = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local el, spell = Common.element(data.spell)
	local windUp: number = data.windUp or spell.WindUp or 0.5
	local radius: number = spell.Radius or 18
	local t0 = os.clock()
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local feet, normal = groundUnder(root.Position, char)

	-- 1. the telegraph: a frost-rune circle the size of the nova (stopped by the slam)
	local old = runes[char]
	if old then
		old.stop()
	end
	runes[char] = frostRune(feet, normal, radius, el, windUp + 0.35)

	-- 2. frost creeping out over the ground at the feet (white frost veins growing, a faint cold sheen)
	local frostCf = Mesh.up(feet + normal * 0.05, normal)
	local plate = Common.part({ Size = Vector3.new(2, 0.05, 2), CFrame = frostCf, Transparency = 1 })
	local veins = Instance.new("Decal")
	veins.Face = Enum.NormalId.Top
	veins.Texture = Common.Tex.CrackAGlow or Common.Tex.CrackA or ""
	veins.Color3 = EDGE
	veins.Transparency = 0.35
	veins.Parent = plate
	local sheen = Instance.new("Decal")
	sheen.Face = Enum.NormalId.Top
	sheen.Texture = Common.Tex.Glow
	sheen.Color3 = el.Primary
	sheen.Transparency = 0.55
	sheen.Parent = plate
	Common.tween(plate, windUp, { Size = Vector3.new(9, 0.05, 9) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Common.cleanup(plate, windUp + 2.4) -- the slam's frost covers it; it fades under that

	-- 3. thin wind ribbons spiralling in round the body (vertical tornado that tightens to the slam)
	local ribbons = {}
	for i = 1, 3 do
		local holder, a0 = Common.anchor(CFrame.new(root.Position), windUp + 0.5)
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0.18 + i * 0.04, 0)
		a1.Parent = holder
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.FaceCamera = true
		tr.Lifetime = 0.2
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Brightness = 3
		tr.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.45, EDGE),
			ColorSequenceKeypoint.new(1, LAVENDER),
		})
		tr.Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.35 }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
		tr.Parent = holder
		table.insert(ribbons, { part = holder, trail = tr, phase = (i / 3) * math.pi * 2, tilt = (i - 2) * 0.45 })
	end
	everyFrame(function(_dt, t)
		if not root.Parent or Common.cancelledSince(char, t0) then
			for _, r in ipairs(ribbons) do
				r.trail.Enabled = false
			end
			return false
		end
		local k = math.min(t / windUp, 1)
		local c = root.Position
		for _, r in ipairs(ribbons) do
			local ang = r.phase + t * (9 + 10 * k) -- speeds up as it tightens
			local rad = 6.5 - 4.6 * k ^ 1.4
			local y = -2.3 + ((t * 1.7 + r.phase / (math.pi * 2)) % 1) * 5 * (1 - k * 0.5)
			local off = Vector3.new(math.cos(ang) * rad, y + math.sin(ang) * r.tilt * rad * 0.35, math.sin(ang) * rad)
			r.part.CFrame = CFrame.new(c + off)
		end
		if t >= windUp then
			for _, r in ipairs(ribbons) do
				r.trail.Enabled = false
			end
			return false
		end
		return true
	end)

	-- 4. sparkle motes pulled in to the body, and a glint above the head
	local att = Instance.new("Attachment")
	att.Parent = root
	Common.cleanup(att, windUp + 0.6)
	local motes = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, EDGE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.35 }, { 1, 0.1 } }),
		Speed = NumberRange.new(-14, -9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.3, 0.35),
		Rate = math.max(budget:take("particles", 30) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local head = Instance.new("Attachment")
	head.Position = Vector3.new(0, 4.6, 0)
	head.Parent = root
	Common.cleanup(head, windUp + 0.6)
	local glint = Common.emitter(head, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.6 }, { 0.5, 2.2 }, { 1, 0 } }),
		Rotation = NumberRange.new(0, 15),
		RotSpeed = NumberRange.new(60, 90),
		Lifetime = NumberRange.new(0.18, 0.22),
		Rate = 9,
		LockedToPart = true,
	})
	-- cold breath sinking off the body (low, soft, mostly lit so it stays dim)
	local mist = Common.emitter(
		att,
		Kit.flip("FrostMist", {
			Color = ColorSequence.new(EDGE),
			LightEmission = 0.15,
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			Acceleration = Vector3.new(0, -5, 0),
			Lifetime = NumberRange.new(0.7, 0.9),
			Rate = 10,
		})
	)
	Common.sound("ShardCast", root)

	local function stopAll()
		motes.Enabled = false
		glint.Enabled = false
		mist.Enabled = false
	end
	task.delay(windUp, stopAll)
	local conn
	conn = Common.Cancelled.Event:Connect(function(who)
		if who == char then
			conn:Disconnect()
			stopAll()
			local r = runes[char]
			if r then
				r.stop()
				runes[char] = nil
			end
			Common.tween(veins, 0.3, { Transparency = 1 })
			Common.tween(sheen, 0.3, { Transparency = 1 })
		end
	end)
	task.delay(windUp + 0.5, function()
		if conn.Connected then
			conn:Disconnect()
		end
		Common.tween(veins, 1.6, { Transparency = 1 }, Enum.EasingStyle.Sine)
		Common.tween(sheen, 0.6, { Transparency = 1 })
	end)
end

-- ===== the slam =====

-- Where every crystal goes, in the order they appear (frame 1 spires, frame 2 arms, frame 3 outer shards).
local function layout(r: number)
	local waves = { {}, {}, {} }
	local spin = math.random() * math.pi * 2
	-- f1: the inner cluster round the caster, tall and leaning out (the caster bursts out of the ice)
	local nSp = 6
	for i = 1, nSp do
		local a = spin + (i / nSp) * math.pi * 2 + (math.random() - 0.5) * 0.4
		table.insert(waves[1], {
			mesh = if i % 3 == 0 then "CrystalArm" else "CrystalSpireB",
			a = a,
			dist = 1.8 + math.random() * 1,
			elev = math.rad(58 + math.random() * 18),
			len = 6 + math.random() * 3,
			wide = 1.15,
		})
	end
	-- f2: the sunburst: 5 long feathery arms out along the ground, 5 shorter ones between them
	-- f3: a crown of needles where each long arm ends (the star's tips)
	local nArm = 5
	for i = 1, nArm do
		local a = spin + (i / nArm) * math.pi * 2 + 0.3 + (math.random() - 0.5) * 0.12
		local len = r * (0.6 + math.random() * 0.08)
		local elev = math.rad(16 + math.random() * 6)
		table.insert(waves[2], { mesh = "CrystalArm", a = a, dist = 2.2, elev = elev, len = len, wide = 1.55 })
		table.insert(waves[2], {
			mesh = "CrystalArm",
			a = a + math.pi / nArm + (math.random() - 0.5) * 0.15,
			dist = 2.6,
			elev = math.rad(28 + math.random() * 8),
			len = r * (0.32 + math.random() * 0.08),
			wide = 1.3,
		})
		local reach = 2.2 + len * math.cos(elev) * 0.9
		for j = -1, 1 do
			table.insert(waves[3], {
				mesh = if j == 0 then "CrystalSpireB" else "CrystalShardC",
				a = a + j * 0.07 + (math.random() - 0.5) * 0.04,
				dist = reach - math.abs(j) * 0.8,
				elev = math.rad(42 + math.random() * 16 - math.abs(j) * 6),
				len = if j == 0 then 2.6 + math.random() else 3 + math.random() * 1.2,
				wide = if j == 0 then 0.8 else 1.2,
			})
		end
	end
	return waves
end

function FrostNova.impact(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 18
	local caster = data.caster
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(center, mine)
	local lift = center + normal * 0.1

	local rune = caster and runes[caster]
	if rune then
		rune.stop()
		runes[caster] = nil
	end

	-- f0: the flat white disc on the ground (2 frames, then cut) + star flash + floor light
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.12, 13, 13),
		CFrame = Mesh.up(lift, normal, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = WHITE,
		Material = Enum.Material.Neon,
	})
	afterFrames(2, function()
		disc.Size = Vector3.new(0.08, 16, 16)
		disc.Color = EDGE
		disc.Transparency = 0.35
	end)
	afterFrames(4, function()
		disc:Destroy()
	end)
	Kit.starFlash(center + normal * 2.5, el.Primary, 16, 3)
	Kit.floorLight(center, el.Light, r * 1.1, 2.2, 0.9, { budget = budget, reach = 6 })
	Common.sound("ShardImpact", center)
	Common.shake(0.35, 0.25, center, 45)

	-- the crystals, frame by frame
	local order: { Instance } = {}
	local made: { Crystal } = {}
	local waves = layout(r)
	local mistProps = Kit.flip("FrostMist", {
		Color = ColorSequence.new(EDGE),
		LightEmission = 0.6,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 2 }, { 1, 4.2 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 0.6, 0.6 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 0.6, 0),
		Lifetime = NumberRange.new(1.2, 1.8),
	})
	local mistJobs: { { cf: CFrame, n: number } } = {}
	local mistLeft = budget:take("particles", 70)
	local tips: { { pos: Vector3, out: Vector3 } } = {}
	for w = 1, 3 do
		afterFrames(w, function()
			for _, s in ipairs(waves[w]) do
				local out = outDir(normal, s.a)
				local base = lift + out * s.dist - normal * 0.25
				local dir = (out * math.cos(s.elev) + normal * math.sin(s.elev)).Unit
				local c = crystal(s.mesh, base, dir, s.len, (math.random() - 0.5) * 0.5, s.wide)
				if c then
					grow(c)
					table.insert(order, c.part)
					table.insert(made, c)
					if w == 2 then
						table.insert(tips, { pos = c.tip(), out = out })
					end
					-- mist at the foot (one moving emitter: emit, move on)
					if mistLeft > 0 then
						local n = math.min(if w == 2 then 3 else 2, mistLeft)
						mistLeft -= n
						table.insert(mistJobs, { cf = CFrame.new(base + normal * 0.4), n = n })
						if w == 2 and mistLeft > 0 then -- along the arm too
							local m = math.min(2, mistLeft)
							mistLeft -= m
							table.insert(mistJobs, { cf = CFrame.new(base + out * s.len * 0.55 + normal * 0.6), n = m })
						end
					end
				end
			end
			if w == 1 then
				Kit.starFlash(center + normal * 3, EDGE, 10, 2, { pop = false })
			elseif w == 3 then
				emitAlong(mistProps, mistJobs, 3)
			end
		end)
	end

	-- f2-f4: lavender speed streaks off the arm tips, chips flung sideways
	afterFrames(3, function()
		local per = math.max(math.floor(budget:take("particles", 36) / math.max(#tips, 1)), 1)
		local sparkJobs = {}
		local chipJobs = {}
		for _, tp in ipairs(tips) do
			table.insert(sparkJobs, { cf = CFrame.lookAt(tp.pos, tp.pos + tp.out + normal * 0.25), n = per })
		end
		emitAlong({
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = Common.seq(WHITE, LAVENDER),
			LightEmission = 1,
			Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
			Speed = NumberRange.new(40, 75),
			Drag = 8,
			SpreadAngle = Vector2.new(14, 14),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.15, 0.3),
		}, sparkJobs, 3)
		-- ice chips thrown off the arms (cyan, slow, slight gravity)
		local perChip = math.max(math.floor(budget:take("particles", 30) / math.max(#tips, 1)), 1)
		for _, tp in ipairs(tips) do
			local mid = lift:Lerp(tp.pos, 0.6)
			table.insert(chipJobs, { cf = CFrame.lookAt(mid, mid + tp.out + normal * 0.9), n = perChip })
		end
		emitAlong({
			Texture = Common.Tex.Shard,
			Color = Common.seq(EDGE, ICE),
			LightEmission = 0.6,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 0.55 }, { 1, 0.1 } }),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
			Speed = NumberRange.new(6, 14),
			Drag = 1.5,
			Acceleration = Vector3.new(0, -14, 0),
			SpreadAngle = Vector2.new(40, 40),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.8, 1.4),
		}, chipJobs, 2)
	end)

	-- the ground: frost mark (cracks tinted ice, mist spilling out) + a frost sheen to the radius
	task.delay(0.04, function()
		Kit.groundMark("frost", center, normal, r * 1.5, { el = el, budget = budget, life = HOLD + 1.6 })
		local sheet = Common.part({
			Size = Vector3.new(r * 1.9, 0.05, r * 1.9),
			CFrame = Mesh.up(center + normal * 0.06, normal),
			Transparency = 1,
		})
		local frost = Instance.new("Decal")
		frost.Face = Enum.NormalId.Top
		frost.Texture = Common.Tex.Glow
		frost.Color3 = EDGE
		frost.Transparency = 0.25
		frost.Parent = sheet
		task.delay(HOLD + 0.8, function()
			Common.tween(frost, 1.4, { Transparency = 1 }, Enum.EasingStyle.Sine)
		end)
		Common.cleanup(sheet, HOLD + 2.4)
		-- the residue: a faint dark-blue stain under it all
		local stain = Instance.new("Decal")
		stain.Face = Enum.NormalId.Top
		stain.Texture = Common.Tex.Scorch or ""
		stain.Color3 = el.Dark
		stain.Transparency = 0.55
		stain.Parent = sheet
		task.delay(HOLD + 0.8, function()
			Common.tween(stain, 1.4, { Transparency = 1 }, Enum.EasingStyle.Sine)
		end)
	end)

	-- cold mist rolling out low along the ground (one emitter, aimed round the circle)
	task.delay(0.06, function()
		-- Front + SpreadAngle (0, 180) = a flat full circle round the frame's up axis
		local _, jet = Common.anchor(Mesh.up(lift + normal * 0.5, normal, 0), 3)
		local roll = Common.emitter(
			jet,
			Kit.flip("FrostMist", {
				Color = ColorSequence.new(EDGE),
				LightEmission = 0.45,
				LightInfluence = 0,
				Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 } }),
				Speed = NumberRange.new(r * 1.2, r * 1.8),
				Drag = 3,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(0, 180),
				Lifetime = NumberRange.new(1, 1.4),
			})
		)
		roll:Emit(math.max(budget:take("particles", 24), 0))
	end)

	-- the hold: thin white wisps rising and curling from the middle, a little snow glitter
	task.delay(0.12, function()
		for i = 1, 5 do
			task.delay(i * 0.14, function()
				local holder, a0 = Common.anchor(CFrame.new(lift + normal * 1.5), 1.6)
				local a1 = Instance.new("Attachment")
				a1.Position = Vector3.new(0.12, 0, 0)
				a1.Parent = holder
				local tr = Instance.new("Trail")
				tr.Attachment0 = a0
				tr.Attachment1 = a1
				tr.FaceCamera = true
				tr.Lifetime = 0.45
				tr.LightEmission = 1
				tr.LightInfluence = 0
				tr.Color = ColorSequence.new(WHITE, EDGE)
				tr.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
				tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
				tr.Parent = holder
				local a = math.random() * math.pi * 2
				local side = outDir(normal, a)
				local curl = (math.random() - 0.5) * 6
				everyFrame(function(_dt, t)
					if not holder.Parent then
						return false
					end
					local up = normal * (t * 9 - t * t * 1.5)
					local sway = side * (math.sin(t * 3) * 1.2 + t * 1.5)
						+ outDir(normal, a + math.pi / 2) * curl * t * t
					holder.CFrame = CFrame.new(lift + normal * 1.5 + up + sway)
					if t > 1.0 then
						tr.Enabled = false
						return false
					end
					return true
				end)
			end)
		end
		local glitter = Common.anchor(CFrame.new(lift + normal * 3), HOLD + 1)
		glitter.Size = Vector3.new(r * 1.3, 4, r * 1.3)
		Common.burst(glitter, budget:take("particles", 40), {
			Texture = Common.Tex.Spark4,
			Color = Common.seq(WHITE, EDGE),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0 }, { 0.3, 0.45 }, { 1, 0 } }),
			Speed = NumberRange.new(0.5, 2),
			Acceleration = Vector3.new(0, -1.5, 0),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.5, 1.2),
		})
	end)

	-- struck bodies flash frost blue (the server hits everyone in the radius; the message has no list)
	local reach = r + 2
	for _, body in ipairs(Targets.all()) do
		if body ~= caster then
			local br = Targets.root(body)
			if br and (br.Position - center).Magnitude <= reach then
				Kit.hitOverlay(body, el.Primary)
			end
		end
	end

	-- the end: every crystal pops in the order it appeared (white for 2 frames, then a mist puff + chips)
	task.delay(HOLD - 0.16, function()
		for i, c in ipairs(made) do
			task.delay((i - 1) * POP_GAP, function()
				heatUp(c, 0.16)
			end)
		end
	end)
	task.delay(HOLD, function()
		local endBudget = Kit.budget.new(center, mine)
		Kit.removeInOrder(order, POP_GAP, "ice", { el = el, color = ICE, core = EDGE, budget = endBudget })
		Common.sound("WallBreak", center)
	end)
	task.delay(HOLD + 3, function() -- safety: nothing left behind if a pop was skipped
		for _, p in ipairs(order) do
			if p.Parent then
				p:Destroy()
			end
		end
	end)
end

return FrostNova
