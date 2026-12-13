-- Thunder Slam look (Lightning + Slam, Source "RightFist"), staged like a finisher (VFX_OVERHAUL_PLAN.md section 1,
-- fighter_breakdown.md section 4 "Vortex gather + light pillar"). Two-colour language: gold = force and impact,
-- blue-white = the caster's electricity; white-hot at every core, the dark storm colour and dark rock next to it.
--
-- Charge (WindUp, ~0.5 s, the caster is hopping): the world dims and greys on this screen (Kit.stage). Energy
--   gathers on the raised fist: a white-hot glow, electric arcs crawling up the arm and snapping off the knuckles,
--   sparks pulled in. A ring of thin swirling ribbons (curved Beams) tightens round the caster, with thin jagged
--   rings spinning on the floor. Near the end a 4-point gold star glint at the fist warns of the release.
-- Release (~100 ms): a 3-frame star flash, a lightning pillar out of the sky onto the fist point (blinding for
--   4 frames, re-striking, then thinning to nothing), ground-hugging forked arcs racing out to the Radius, thin
--   shock rings, rising crescent slashes, an electric splash, streak sparks, gold embers, dark rocks and dust, a
--   gouge with glowing cracks cooling white -> gold -> dark, a short floor light, storm-yellow overlay on the
--   struck bodies.
-- Tail (1-2 s): crackles flickering over the ground and fading out, embers drifting, dust settling.
-- Meshes: ThunderChannel, LightningForkA/B/C, LanceShaft, RingThin, RingBand, StarSpike, EmberChunk, Gouge(+Cracks)
-- (Kit), Slash meshes (Kit). Everything falls back quietly when a mesh is missing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local ThunderSlam = {}

local WHITE = Color3.new(1, 1, 1)
-- the caster's own electricity (blue-white, fighter reel); the element's gold stays the force colour
local ARC = Color3.fromRGB(190, 220, 255)
local DUST = Color3.fromRGB(200, 190, 172)
local ROCK_DARK = Color3.fromRGB(22, 21, 26)
local EMBER = Color3.fromRGB(150, 60, 12)
local FORKS = { "LightningForkA", "LightningForkB", "LightningForkC" }

-- ===== small helpers =====

-- one per-frame loop for this module's own animations; a job returns true to keep running
local jobs: { (number, number) -> boolean } = {}
local function animate(fn: (number, number) -> boolean)
	table.insert(jobs, fn)
end
RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()
	for i = #jobs, 1, -1 do
		local ok, keep = pcall(jobs[i], now, dt)
		if not ok then
			warn("[Fx.ThunderSlam] " .. tostring(keep))
		end
		if not (ok and keep) then
			table.remove(jobs, i)
		end
	end
end)

local function neon(name: string, color: Color3, transparency: number?): MeshPart?
	return Mesh.clone(name, { Material = Enum.Material.Neon, Color = color, Transparency = transparency or 0 })
end

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- A jagged lightning channel (LightningFork mesh) from a to b: full width for `hold` seconds, then it gets
-- THINNER to nothing by `life` (look rule 3). width = X/Z multiplier of the ~1.2-stud-wide mesh.
-- flat = true: its branches spread sideways (ground arcs), not up and down.
local function forkBolt(
	a: Vector3,
	b: Vector3,
	width: number,
	color: Color3,
	alpha: number,
	life: number,
	flat: boolean?
)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then
		return
	end
	local p = neon(FORKS[math.random(1, #FORKS)], color, alpha)
	if not p then
		Common.arc(a, b, color, width * 0.12, life, nil, 4)
		return
	end
	local roll = if flat then (if math.random() < 0.5 then 0 else math.pi) else math.random() * math.pi * 2
	p.CFrame = Mesh.along((a + b) / 2, d.Unit, roll)
	local tpl = p.Size
	local full = Vector3.new(tpl.X * width, len, tpl.Z * width * (if flat then 0.35 else 1))
	p.Size = full
	local t0 = os.clock()
	local hold = life * 0.35
	animate(function(now: number)
		local t = now - t0
		if t >= life or not p.Parent then
			p:Destroy()
			return false
		end
		if t > hold then
			local k = (t - hold) / (life - hold)
			local thin = math.max(1 - k * k, 0.04)
			p.Size = Vector3.new(full.X * thin, len, full.Z * thin)
			p.Transparency = alpha + (1 - alpha) * k * k
		end
		return true
	end)
end

-- A bolt with a white core and a blue-white rim copy around it.
local function bolt(a: Vector3, b: Vector3, width: number, life: number, flat: boolean?)
	forkBolt(a, b, width, WHITE, 0, life, flat)
	forkBolt(a, b, width * 1.9, ARC, 0.55, life * 0.85, flat)
end

-- A flat ring mesh lying on the ground (Y = normal) that grows from r0 to r1 studs and fades.
local function groundRing(
	name: string,
	cf: CFrame,
	r0: number,
	r1: number,
	time: number,
	color: Color3,
	material: Enum.Material,
	a0: number,
	thick: number?
)
	local p = Mesh.clone(name, { Material = material, Color = color, Transparency = a0, CFrame = cf })
	if not p then
		return
	end
	local tpl = p.Size
	local h = tpl.Y * (thick or 1)
	local t0 = os.clock()
	local function size(r: number, hk: number): Vector3
		return Vector3.new(tpl.X * r, h * hk, tpl.Z * r)
	end
	p.Size = size(r0, 1)
	animate(function(now: number)
		local k = (now - t0) / time
		if k >= 1 or not p.Parent then
			p:Destroy()
			return false
		end
		local g = 1 - (1 - k) ^ 3 -- full speed on frame one
		p.Size = size(r0 + (r1 - r0) * g, math.max(1 - k, 0.05))
		p.Transparency = a0 + (1 - a0) * math.max(0, (k - 0.25) / 0.75) ^ 1.5
		return true
	end)
end

-- The arm's joints (R15 or R6), for arcs crawling over it.
local function armPoints(char: Model, fist: Vector3?): { Vector3 }
	local pts = {}
	for _, n in ipairs({ "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm" }) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			table.insert(pts, p.Position)
		end
	end
	if fist then
		table.insert(pts, fist)
	end
	return pts
end

-- ===== charge =====

-- a caster's running charge, so the impact can take over its world dim and close it
type ChargeState = { stage: any, finish: () -> () }
local active: { [Instance]: ChargeState } = {}

-- One swirling ribbon: two curved Beams (white core inside a coloured rim) between two attachments on a hub.
local function ribbon(hub: BasePart, color: Color3)
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	a0.Parent = hub
	a1.Parent = hub
	local beams = {}
	for i, spec in ipairs({ { color, 0.4, 0.15 }, { WHITE, 0.1, 0 } }) do
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Color = ColorSequence.new(spec[1])
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = if i == 2 then 4 else 2
		b.FaceCamera = true
		b.Segments = 16
		b.Width0 = spec[2] * 0.15 -- tail: needle thin
		b.Width1 = spec[2] -- head
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.4 + spec[3]),
			NumberSequenceKeypoint.new(0.9, spec[3]),
			NumberSequenceKeypoint.new(1, 0.6),
		})
		b.ZOffset = i
		b.Parent = hub
		table.insert(beams, b)
	end
	return a0, a1, beams
end

function ThunderSlam.charge(data)
	local char = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local el = Common.element(data.spell)
	local windUp: number = data.windUp or 0.5
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local lod = budget.lod
	local t0 = os.clock()

	-- the world dims and greys while the fist charges (released by the impact, a cancel, or the safety below)
	local stage = Kit.stage({ manual = true, from = root.Position })
	local old = active[char]
	if old then
		old.finish()
	end

	-- the fist: an invisible ball that follows it, carrying the glow, the pulled-in sparks and a small light
	local fistPos = Common.castPoint(char, data.spell) or root.Position
	local fistPart, fistAtt = Common.anchor(CFrame.new(fistPos), windUp + 1.5)
	fistPart.Size = Vector3.one * 3.2
	local emitters: { ParticleEmitter } = {}
	if budget:take("emitters", 3) >= 3 then
		table.insert(
			emitters,
			Common.emitter(fistAtt, { -- white-hot core
				Texture = Common.Tex.Core,
				Color = ColorSequence.new(WHITE),
				LightEmission = 1,
				Brightness = 3,
				Size = NumberSequence.new(0.8),
				Transparency = Common.nseq({ { 0, 0.1 }, { 1, 0.6 } }),
				Lifetime = NumberRange.new(0.08, 0.12),
				Rate = 40,
				LockedToPart = true,
				ZOffset = 1.2,
			})
		)
		table.insert(
			emitters,
			Common.emitter(fistAtt, { -- gold halo round it
				Texture = Common.Tex.Glow,
				Color = ColorSequence.new(el.Primary),
				LightEmission = 1,
				Size = NumberSequence.new(1.8),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 0.9 } }),
				Lifetime = NumberRange.new(0.1, 0.14),
				Rate = 24,
				LockedToPart = true,
				ZOffset = 1,
			})
		)
		local pull = Common.emitter(fistPart, { -- sparks drawn in from all round the fist
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 3 }, { 1, 1.5 } }),
			Color = Common.seq(ARC, WHITE),
			Size = Common.nseq({ { 0, 0.09 }, { 1, 0.16 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0 }, { 1, 0 } }),
			Speed = NumberRange.new(-13, -9), -- negative: inward
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.16, 0.2),
			Rate = math.floor(90 * lod),
			LockedToPart = true,
		})
		pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		table.insert(emitters, pull)
	end
	local fistLight = Common.light(fistPart, el.Light, 7, 0)
	Common.tween(fistLight, windUp, { Brightness = 1.4, Range = 9 })

	-- the vortex: a hub at the waist with 6 swirling ribbons, and thin jagged rings spinning on the floor
	local hub = Common.anchor(CFrame.new(root.Position), windUp + 1.5)
	local ribbons = {}
	local RIBBONS = if lod >= 1 then 6 else 3
	for i = 1, RIBBONS do
		local a0, a1, beams = ribbon(hub, if i % 2 == 0 then ARC else el.Primary)
		for _, b in ipairs(beams) do
			b.Enabled = false
		end
		ribbons[i] = {
			a0 = a0,
			a1 = a1,
			beams = beams,
			start = (i - 1) * 0.045, -- they appear one after another, each at full brightness
			phase = (i - 1) * math.pi * 2 / RIBBONS + (math.random() - 0.5) * 0.5,
			tilt = CFrame.Angles(math.rad(math.random(-14, 14)), 0, math.rad(math.random(-14, 14))),
			height = (i / RIBBONS - 0.5) * 2.6,
			span = math.rad(140 + math.random() * 60),
		}
	end
	local floorRings: { any } = {}
	local look0 = Ground.find(root.Position, Vector3.yAxis, 14)
	local floorY = if look0 then look0.position.Y else root.Position.Y - 3
	for i, spec in ipairs({ { 9.5, el.Primary, 0.15, 2.6 }, { 6.5, WHITE, 0.3, -3.8 }, { 11, ARC, 0.55, 1.6 } }) do
		local p = neon("RingThin", spec[2], spec[3])
		if p then
			local s = spec[1] / 2
			local size = Vector3.new(p.Size.X * s, p.Size.Y * (1 + i * 0.4), p.Size.Z * s)
			p.Size = size
			p.Transparency = 1 -- shown when the vortex forms
			table.insert(floorRings, { part = p, size = size, spin = spec[4], alpha = spec[3] })
		end
	end
	-- a warm glow pool on the floor under the vortex (a flat particle lying on the ground)
	local _, floorAtt =
		Common.anchor(CFrame.lookAt(Vector3.new(0, floorY + 0.1, 0), Vector3.new(0, floorY + 2, 0)), windUp + 1.5)
	local floorGlow = Common.emitter(floorAtt, {
		Texture = Common.Tex.Glow,
		Color = ColorSequence.new(el.Primary),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(0.01),
		Size = NumberSequence.new(8),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 0.8 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		Rate = 30,
		LockedToPart = true,
	})
	table.insert(emitters, floorGlow)
	Common.sound("ZapCharge", root)
	Common.sound("SlamCharge", root)

	local conn: RBXScriptConnection? = nil
	local cancelConn: RBXScriptConnection? = nil
	local done = false
	local state: ChargeState
	local function finish()
		if done then
			return
		end
		done = true
		if active[char] == state then
			active[char] = nil
		end
		if conn then
			conn:Disconnect()
		end
		if cancelConn then
			cancelConn:Disconnect()
		end
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		fistLight:Destroy()
		hub:Destroy()
		for _, r in ipairs(floorRings) do
			r.part:Destroy()
		end
		task.delay(0.3, function()
			fistPart:Destroy()
		end)
	end
	state = { stage = stage, finish = finish }
	active[char] = state
	cancelConn = Common.Cancelled.Event:Connect(function(who)
		if who == char then
			finish()
			stage:release()
		end
	end)
	-- safety: no impact came (lost event, caster died): put everything back
	task.delay(windUp + 0.9, function()
		if not done then
			finish()
			stage:release()
		end
	end)

	local nextArc, nextSnap = 0, 0
	local glinted = false
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		if not root.Parent then
			finish()
			stage:release()
			return
		end
		local k = math.clamp(t / windUp, 0, 1)
		local fist = Common.castPoint(char, data.spell) or root.Position
		fistPart.CFrame = CFrame.new(fist)
		-- the fist glow grows to white-hot
		if emitters[1] then
			emitters[1].Size = NumberSequence.new(0.7 + 1.1 * k)
			emitters[2].Size = NumberSequence.new(1.6 + 1.8 * k)
		end

		-- vortex ribbons tighten and speed up; they keep circling (fading) until the impact takes over
		local center = root.Position - Vector3.new(0, 0.8, 0)
		hub.CFrame = CFrame.new(center)
		local floorPart = floorAtt.Parent :: BasePart
		floorPart.CFrame =
			CFrame.lookAt(Vector3.new(center.X, floorY + 0.1, center.Z), Vector3.new(center.X, floorY + 2, center.Z))
		floorGlow.Size = NumberSequence.new(9 + 7 * k)
		local radius = 7.5 - 3 * k
		local spinAngle = t * (4.5 + 5 * k)
		local fade = math.clamp((t - windUp) / 0.25, 0, 1)
		for _, r in ipairs(ribbons) do
			if t >= r.start then
				local a = spinAngle + r.phase
				local b = a + r.span
				local function at(angle: number): CFrame
					local pos = Vector3.new(math.cos(angle) * radius, r.height, math.sin(angle) * radius)
					local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
					return r.tilt * CFrame.fromMatrix(pos, tangent, Vector3.yAxis)
				end
				r.a0.CFrame = at(a)
				r.a1.CFrame = at(b)
				local curve = 4 / 3 * math.tan(r.span / 4) * radius
				for j, beam in ipairs(r.beams) do
					beam.Enabled = true
					beam.CurveSize0 = curve
					beam.CurveSize1 = curve
					beam.Width1 = (if j == 1 then 0.4 else 0.1) * (1 - fade)
				end
			end
		end
		for i, fr in ipairs(floorRings) do
			if t >= 0.04 * i then
				fr.part.CFrame = CFrame.new(center.X, floorY + 0.06 + i * 0.02, center.Z)
					* CFrame.Angles(0, t * fr.spin, 0)
				local s = 1 - 0.25 * k
				fr.part.Size = Vector3.new(fr.size.X * s, fr.size.Y, fr.size.Z * s)
				fr.part.Transparency = fr.alpha + (1 - fr.alpha) * fade
			end
		end

		-- electricity crawling up the arm, and snapping off the knuckles
		nextArc -= dt
		if nextArc <= 0 then
			nextArc = 0.04
			local pts = armPoints(char, fist)
			if #pts >= 2 then
				local i = math.random(1, #pts - 1)
				local p0 = pts[i]:Lerp(pts[i + 1], math.random()) + randomUnit() * 0.25
				local p1 = pts[math.min(i + 1, #pts)] + randomUnit() * 0.35
				Common.arc(p0, p1, WHITE, 0.05, 0.06, nil, 4)
				Common.arc(p0, p1, ARC, 0.12, 0.05, nil, 4)
			end
		end
		nextSnap -= dt
		if nextSnap <= 0 then
			nextSnap = 0.05 - 0.02 * k
			local dir = randomUnit()
			forkBolt(fist, fist + dir * (0.8 + 1.6 * k + math.random()), 0.16 + 0.1 * k, WHITE, 0, 0.07)
			forkBolt(fist, fist + dir * (0.8 + 1.6 * k), 0.3, ARC, 0.5, 0.06)
		end

		-- the "about to release" glint: a gold 4-point star at the fist
		if not glinted and k >= 0.72 then
			glinted = true
			Kit.starFlash(fistAtt, el.Primary, 4.5, 3, { pop = false })
			local cam = workspace.CurrentCamera
			local star = neon("StarSpike", el.Primary, 0.1)
			local core = neon("StarSpike", WHITE, 0)
			if star and core and cam then
				local ss, cs = star.Size * 1.3, core.Size * 0.75
				local t1 = os.clock()
				animate(function(now: number)
					local u = now - t1
					if u > 0.12 or not fistPart.Parent then
						star:Destroy()
						core:Destroy()
						return false
					end
					local p = fistPart.Position
					local face = CFrame.lookAt(p, cam.CFrame.Position) * CFrame.Angles(0, 0, u * 3)
					local pulse = 1 + math.sin(u / 0.12 * math.pi) * 0.4
					star.CFrame, star.Size = face, ss * pulse
					core.CFrame, core.Size = face, cs * pulse
					return true
				end)
			end
		end
		if t > windUp + 0.6 then
			finish()
			stage:release()
		end
	end)
end

-- ===== impact =====

-- The pillar of light out of the sky: a white Neon shaft inside a blue-white glow column, plus the jagged
-- ThunderChannel re-striking. Blinding for 4 frames, then thinning to nothing.
local function pillar(p: Vector3)
	local H = 46
	local top = p + Vector3.new(0, H, 0)
	local mid = (p + top) / 2
	local shaft = neon("LanceShaft", WHITE, 0)
	local full = Vector3.new(0.9, H, 0.9)
	if shaft then
		shaft.CFrame = CFrame.new(mid)
		shaft.Size = full
	end
	-- the light round it: soft-edged camera-facing beams (white inner, blue-white outer)
	local holder = Common.anchor(CFrame.new(mid), 1)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, H / 2, 0)
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -H / 2, 0)
	a1.Parent = holder
	local beams: { { beam: Beam, w: number } } = {}
	for _, spec in ipairs({ { ARC, 3.2, 0.55 }, { WHITE, 1.4, 0.2 } }) do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Texture = Common.Tex.Glow
		b.TextureMode = Enum.TextureMode.Stretch
		b.Color = ColorSequence.new(spec[1])
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = 3
		b.FaceCamera = true
		b.Width0, b.Width1 = spec[2] * 0.6, spec[2] -- a little wider where it lands
		b.Transparency = Common.nseq({ { 0, 0.5 + spec[3] * 0.5 }, { 0.6, spec[3] }, { 1, spec[3] } })
		b.Parent = holder
		table.insert(beams, { beam = b, w = spec[2] })
	end
	local t0 = os.clock()
	local HOLD, THIN = 0.066, 0.24
	animate(function(now: number)
		local t = now - t0
		if t >= HOLD + THIN then
			if shaft then
				shaft:Destroy()
			end
			holder:Destroy()
			return false
		end
		if t > HOLD then
			local k = (t - HOLD) / THIN
			local thin = math.max((1 - k) ^ 2, 0.02)
			if shaft then
				shaft.Size = Vector3.new(full.X * thin, H, full.Z * thin)
			end
			for _, b in ipairs(beams) do
				b.beam.Width0, b.beam.Width1 = b.w * 0.6 * thin, b.w * thin
			end
		end
		return true
	end)
	-- the jagged channel re-strikes three times (new seed and turn each time), each a few frames
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			local cf = CFrame.new(mid) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
			local w = 1.5 - i * 0.35
			for j, spec in ipairs({ { WHITE, 0, 1 }, { ARC, 0.5, 1.8 } }) do
				local ch = neon("ThunderChannel", spec[1], spec[2])
				if ch then
					local tpl = ch.Size
					ch.Size = Vector3.new(tpl.X * w * spec[3], H, tpl.Z * w * spec[3])
					ch.CFrame = cf
					task.delay(if j == 1 then 0.05 else 0.04, function()
						ch:Destroy()
					end)
				end
			end
		end)
	end
	-- a few forks splitting off the pillar's lower half
	for _ = 1, 4 do
		local a = p + Vector3.new(0, 4 + math.random() * H * 0.4, 0)
		local out = Vector3.new(math.random() - 0.5, -0.6, math.random() - 0.5).Unit
		forkBolt(a, a + out * (4 + math.random() * 5), 0.35, WHITE, 0, 0.12)
	end
end

-- Forked arcs racing out over the ground from p to the edge of the area, each arm a chain of flat bolts.
local function groundArcs(p: Vector3, n: Vector3, r: number, race: number)
	local arms = 9
	local steps = 5
	for i = 1, arms do
		local a = (i / arms) * math.pi * 2 + (math.random() - 0.5) * 0.5
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = out:Cross(n)
		local reach = r * (0.85 + math.random() * 0.2)
		task.spawn(function()
			local prev = p + n * 0.3
			for s = 1, steps do
				local d = reach * s / steps
				local q = p + out * d + side * (math.random() - 0.5) * r * 0.18
				local g = Ground.find(q - n * 1.5, n, 3)
				q = (if g then g.position else q) + n * 0.3
				bolt(prev, q, 0.7 - s * 0.07, 0.16, true)
				if math.random() < 0.45 then -- a twig off the side
					local tw = (out + side * (math.random() - 0.5) * 2.4).Unit
					forkBolt(q, q + tw * (1.5 + math.random() * 2.5), 0.16, WHITE, 0.1, 0.12, true)
				end
				prev = q
				task.wait(race / steps)
			end
		end)
	end
end

-- Crescent ribbons rising and curling up out of the impact (fighter reel f193-f210), gold and blue-white.
local function risingSlashes(p: Vector3, el)
	for i = 1, 5 do
		task.delay(0.02 + (i - 1) * 0.03, function()
			local a = math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local look = (Vector3.yAxis * 1.4 + out).Unit
			local faceN = out:Cross(Vector3.yAxis).Unit -- the blade's face normal is horizontal: the crescent stands up
			local base = p + out * (2 + math.random() * 3) + Vector3.new(0, 1 + math.random() * 2, 0)
			local cf = CFrame.fromMatrix(base, faceN:Cross(-look), faceN, -look)
			Kit.slash(cf, {
				el = el,
				color = if i % 2 == 0 then ARC else el.Primary,
				variant = "SlashThinB",
				-- Kit sizes a slash by the mesh's X, which is SlashThinB's short side (0.83 of 1.97): scale to studs
				size = (3.5 + math.random() * 2) * 0.42,
				time = 0.22,
				hold = 0.15,
				sweep = (if i % 2 == 0 then 1 else -1) * (0.9 + math.random() * 0.4),
				drift = Vector3.new(0, 16, 0) + out * 4,
			})
		end)
	end
end

function ThunderSlam.impact(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local RACE = 0.28

	-- the strike lands where the fist hits the ground (falls back to the point under the caster)
	local p = center
	local facing = Vector3.zAxis
	local root = caster and caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local lv = root.CFrame.LookVector
		facing = Vector3.new(lv.X, 0, lv.Z)
		facing = if facing.Magnitude > 1e-3 then facing.Unit else Vector3.zAxis
		local fist = Common.castPoint(caster :: Model, data.spell)
		local flatOff = fist and Vector3.new(fist.X - center.X, 0, fist.Z - center.Z)
		local want = if flatOff and flatOff.Magnitude < 4 then center + flatOff else center + facing * 1.2
		-- (rays start just above the floor: the caster's arm is right above this point)
		local g = Ground.find(want - normal * 1.5, normal, 3)
		if g then
			p = g.position
		end
	end
	local look = Ground.find(p - normal * 1.5, normal, 3)
	local n = if look then look.normal else normal
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(p, mine)

	-- 0. the charge hands over: its vortex goes, the stage kicks (FOV + blur) and comes back
	local st = caster and active[caster]
	if st then
		st.finish()
		st.stage:pulse()
		task.delay(0.22, function()
			st.stage:release()
		end)
	else
		Kit.stage({ from = p, hold = 0.22 })
	end

	-- 1. frame one: star flash, white ground flash, the pillar out of the sky
	local _, att = Common.anchor(CFrame.lookAt(p + n * 0.4, p + n * 2), 4)
	Kit.starFlash(p + n * 1.6, el.Primary, 18, 3)
	Common.disc(p + n * 0.08, n, WHITE, 4, 11, 0.07, 0.05)
	pillar(p)
	Kit.floorLight(p - n * 1.5, el.Light, 16, 2.6, 0.7, { budget = budget, reach = 3 })

	-- 2. shock: razor-thin upright band rings at full speed (white fast, gold slower with a dark edge outside
	-- it), and a small jagged electric rim close in
	local ringCf = Mesh.up(p + n * 0.15, n)
	groundRing("RingBand", ringCf, 2, r, 0.24, WHITE, Enum.Material.Neon, 0, 0.6)
	groundRing(
		"RingBand",
		ringCf * CFrame.Angles(0, 1.3, 0),
		1.5,
		r * 0.8,
		0.36,
		el.Primary,
		Enum.Material.Neon,
		0.05,
		0.9
	)
	groundRing(
		"RingBand",
		ringCf * CFrame.Angles(0, 1.3, 0),
		1.6,
		r * 0.84,
		0.36,
		el.Dark,
		Enum.Material.SmoothPlastic,
		0.3,
		0.9
	)
	groundRing("RingThin", ringCf, 1.5, 6, 0.18, el.Secondary, Enum.Material.Neon, 0, 1.5)

	-- 3. hand-off: electric splash (35 ms), streak sparks (60 ms), rising slashes
	task.delay(0.035, function()
		Kit.flipBurst(att, "ElectricSplash", 3, {
			Color = Common.seq(WHITE, ARC),
			Size = Common.nseq({ { 0, 6 }, { 1, 9 } }),
			Lifetime = NumberRange.new(0.1, 0.14),
			Speed = NumberRange.new(0),
			Brightness = 3,
			ZOffset = 1,
		}, { budget = budget })
	end)
	task.delay(0.06, function()
		Kit.sparks(att, 45, {
			el = el,
			dir = n,
			spread = 55,
			speed = { 50, 110 },
			life = { 0.18, 0.45 },
			gravity = 70,
			drag = 5,
			budget = budget,
		})
		Kit.sparks(p + n * 0.6, 25, { color = ARC, speed = { 40, 80 }, life = { 0.1, 0.25 }, budget = budget })
	end)
	risingSlashes(p, el)
	groundArcs(p, n, r, RACE)

	-- 4. the bodies in the area flash storm-yellow as the arcs reach them, with a jolt of current up from the ground
	for _, victim in ipairs(Targets.all()) do
		local vr = Targets.root(victim)
		if victim ~= caster and vr then
			local d = (vr.Position - center).Magnitude
			if d <= r then
				task.delay(0.03 + d / r * RACE, function()
					Kit.hitOverlay(victim, el.Primary, 0.45)
					local fp = vr.Position - Vector3.new(0, 2.6, 0)
					forkBolt(fp, vr.Position + Vector3.new(0, 1, 0), 0.25, WHITE, 0, 0.12)
				end)
			end
		end
	end

	-- 5. physical leftovers: a gouge with glowing cracks, dark rocks, gold embers, dust
	-- (the cracks cool to a deep ember orange, not near-black, so they still read on a dark floor)
	Kit.groundMark("gouge", p + facing * 4 - n * 1.5, n, 11, {
		el = el,
		dark = EMBER,
		dir = -facing,
		coolTime = 1.8,
		reach = 3,
	})
	-- the lightning burnt into the ground where it landed: a fulgurite tree cooling white -> gold -> ember, and
	-- glowing cracks round it (these read on a dark floor, where the dark gouge itself can't)
	Mesh.play("FulguriteCrack", {
		cf = Mesh.up(p + n * 0.04, n),
		scale = Vector3.new(r / 3.6 * 0.75, 0.2, r / 3.6 * 0.75),
		time = 1.7,
		hold = 0.25,
		color = el.Secondary,
		colorTo = EMBER:Lerp(Color3.new(0, 0, 0), 0.8), -- ends near-black, not a red line (Phase C review)
		alpha = { 0, 1 },
	})
	if look then
		Ground.crack(look.position, look.normal, r * 0.55, { glow = el.Primary, glowCore = WHITE, glowTime = 1.4 })
	end
	if look then
		local darkLook = table.clone(look)
		darkLook.color = look.color:Lerp(ROCK_DARK, 0.75)
		Mesh.throwRocks(p, n, 3, darkLook, math.max(3, math.floor(8 * budget.lod)), 1.1)
	end
	for _ = 1, math.max(2, math.floor(6 * budget.lod)) do
		local out = randomUnit()
		out = Vector3.new(out.X, 0, out.Z)
		Mesh.play("EmberChunk", {
			cf = CFrame.new(p + n * 0.6) * Mesh.randomTurn(),
			scale = 0.35 + math.random() * 0.3,
			vel = out * (10 + math.random() * 14) + n * (30 + math.random() * 20),
			gravity = 110,
			spin = randomUnit() * 12,
			time = 0.55 + math.random() * 0.3,
			hold = 0.6,
			color = el.Secondary,
			colorTo = el.Dark,
		})
	end
	local _, dustAtt = Common.anchor(CFrame.lookAt(p + n * 0.5, p + n * 2), 3)
	Kit.flipBurst(dustAtt, "DustBurst", 16, {
		Color = ColorSequence.new(DUST),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(88, 88),
		Speed = NumberRange.new(r * 0.6, r * 1.1),
		Drag = 3.5,
		Acceleration = Vector3.new(0, 1.5, 0),
		Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1.2, 1.8),
		-- self-lit: under the world dim on a dark floor, lit dust disappears completely (checked in Studio)
		LightInfluence = 0,
		LightEmission = 0,
	}, { budget = budget })
	if budget.lod >= 0.5 then
		Kit.flipBurst(att, "SmokeRoll", 4, { -- the dark neighbour right at the core
			Color = ColorSequence.new(el.Dark),
			Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
			Speed = NumberRange.new(3, 6),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.1),
		}, { budget = budget })
	end

	-- 6. the tail: crackles flickering over the ground (less and less often) and embers drifting up
	task.delay(0.3, function()
		Kit.flipBurst(dustAtt, "EmberSpecks", 16, {
			Color = Common.seq(el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(4, 10),
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.8, 1.6),
		}, { budget = budget })
	end)
	local tail0 = os.clock()
	local nextCrackle = 0.3
	animate(function(now: number)
		local t = now - tail0
		if t > 1.7 then
			return false
		end
		if t >= nextCrackle then
			nextCrackle = t + 0.04 + t * 0.09
			local a = math.random() * math.pi * 2
			local d = math.random() * r * 0.6
			local q = p + Vector3.new(math.cos(a), 0, math.sin(a)) * d + n * 0.2
			local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			if dir.Magnitude > 1e-3 then
				local len = 2 + math.random() * 2.5
				forkBolt(q, q + dir.Unit * len, 0.3, WHITE, 0, 0.08, true)
				forkBolt(q, q + dir.Unit * len, 0.6, ARC, 0.5, 0.07, true)
			end
		end
		return true
	end)

	Common.sound("ZapStrike", p)
	Common.sound("SlamImpact", p)
	Common.shake(0.7, 0.4, p, 60)
end

return ThunderSlam
