-- Wave Slam look (Water + Slam, Source "Ground", Radius 17; Phase C reel bar). An area attack: telegraphed.
--
-- In plain words, phase by phase:
--   charge   (0.5 s, the caster hops; pose: the water heaved up over the right shoulder, body twisted back) a
--            thin broken foam ring on the ground marks the slam's reach (subtle: no filled circle); three ribbons
--            of water (white core, blue tails) spiral up round the body into a churning mass of water overhead:
--            two glossy splash-crown shells spinning against each other round a white foam core, water ribbons
--            whipping round it, spray thrown off it, drips falling; drops leap up off the ground into it, the
--            ground at the feet goes wet.
--   slam     (the ball hurled down) frame one: a big white glint and a flat white disc flash on the ground, a
--            tall glossy splash crown bursting up in the middle; +1 frame a circular breaking wave (WaveRing, the
--            crest curling outward) rushing out over the ground to the edge of the radius, a second smaller ring
--            behind it; spray bursting off the wave's crest all round as it runs (WaterSplash), streak drops flung
--            out, a cool floor light, the struck bodies flashing water blue.
--   tail     the spray rains back down over the area, mist rolls out low, foam rings dissolve, the whole area is
--            left dark and wet with glassy puddles soaking away over ~3 s.
-- Water only: no ground cracks (water does not break stone).
-- Interface: charge(data, windUp) via Fx/Charge.luau OWN (Slam.luau's own call, without windUp, does nothing),
-- impact(data) via Fx/Slam.luau Own.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)

local WaveSlam = {}

local active: { [Instance]: { stop: () -> () } } = {} -- caster -> charge leftovers to clear on the slam

local function groundUnder(pos: Vector3): (Vector3, Vector3)
	local g = Ground.find(pos, Vector3.yAxis, 12)
	if g then
		return g.position, g.normal
	end
	return pos - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- ===== charge =====

function WaveSlam.charge(data, windUp: number?)
	if not windUp then
		return nil -- Slam.luau calls this too (without windUp); the charge is drawn once, from Fx/Charge.luau
	end
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local c = Water.colors(el)
	local radius: number = spell.Radius or 17
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local feet, normal = groundUnder(root.Position)
	local t0 = os.clock()

	-- 1. the telegraph: only a thin broken foam line on the ground at the slam's reach (fix 2026-12-10: the
	-- filled rune circle read as a cartoon floor decal)
	local edge = Mesh.play(if Mesh.has("FoamRing") then "FoamRing" else "ThinRing", {
		cf = Mesh.up(feet + normal * 0.05, normal),
		scale = Vector3.new(radius / 1.06, 0.6, radius / 1.06),
		time = windUp + 0.4,
		hold = 0.9,
		color = c.foam,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.45, 1 },
		spin = Vector3.new(0, 0.4, 0),
	})
	Water.wetGround(feet, normal, 7, windUp + 2.5, el)

	-- 2. churning water overhead (fix 2026-12-10: not a solid sphere): an invisible holder, a white foam core,
	-- two glossy splash-crown shells spinning against each other, ribbons whipping round, spray thrown off
	local ball = Common.part({ Size = Vector3.one * 0.5, CFrame = root.CFrame, Transparency = 1 })
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.3,
		Color = c.foam,
		Transparency = 0.2,
		Parent = ball,
	})
	local shells: { { part: BasePart, s0: Vector3 } } = {}
	for i = 1, 2 do
		local sh = Mesh.clone(if Mesh.has("WaterCrown") then "WaterCrown" else "SplashCrown", {
			Color = if i == 1 then c.water else c.deep,
			Material = Enum.Material.Glass,
			Transparency = if i == 1 then 0.3 else 0.5,
			Reflectance = 0.5,
			Parent = ball,
		})
		if sh then
			table.insert(shells, { part = sh, s0 = sh.Size / math.max(sh.Size.X, sh.Size.Y, sh.Size.Z) })
		end
	end
	local orbits = {}
	for i = 1, 3 do -- thin water ribbons whipping round the mass
		local holder, o0 = Common.anchor(CFrame.new(root.Position), windUp + 0.6)
		local o1 = Instance.new("Attachment")
		o1.Position = Vector3.new(0, 0.22, 0)
		o1.Parent = holder
		local tr = Instance.new("Trail")
		tr.Attachment0 = o0
		tr.Attachment1 = o1
		tr.FaceCamera = true
		tr.Lifetime = 0.16
		tr.LightEmission = 0.5
		tr.LightInfluence = 0.4
		tr.Color = Common.seq(c.foam, el.Secondary)
		tr.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
		tr.Parent = holder
		table.insert(orbits, { part = holder, trail = tr, tilt = CFrame.Angles(i * 1.1, i * 2.1, 0) })
	end
	local batt = Instance.new("Attachment")
	batt.Parent = ball
	local sprayOff = Common.emitter(
		batt,
		Kit.flip("WaterSplash", { -- spray thrown off the churning mass
			Color = ColorSequence.new(c.foam, c.foam:Lerp(el.Secondary, 0.5)),
			LightEmission = 0.2,
			LightInfluence = 0.55,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.8, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(-10, 10),
			RotSpeed = NumberRange.new(0),
			Lifetime = NumberRange.new(0.5, 0.6),
			Rate = 10 * budget.lod,
		})
	)
	local drip = Common.emitter(batt, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.2,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.14 } }),
		Rate = 26 * budget.lod,
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.35, 0.55),
	})

	-- 3. three ribbons of water spiralling up round the body into the ball
	local ribbons = {}
	for i = 1, 3 do
		local holder, a0 = Common.anchor(CFrame.new(root.Position), windUp + 0.6)
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0.32, 0)
		a1.Parent = holder
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.FaceCamera = true
		tr.Lifetime = 0.22
		tr.LightEmission = 0.55
		tr.LightInfluence = 0.4
		tr.Color = Common.seq(c.foam, el.Secondary, el.Primary)
		tr.Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
		tr.Parent = holder
		local da = Instance.new("Attachment")
		da.Parent = holder
		Common.emitter(da, { -- drops thrown off the ribbon
			Texture = Common.Tex.Specs,
			Color = Common.seq(c.foam, el.Secondary),
			LightEmission = 0.2,
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, 0.16 }, { 1, 0.1 } }),
			Rate = 18 * budget.lod,
			Speed = NumberRange.new(1, 4),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -50, 0),
			Lifetime = NumberRange.new(0.3, 0.5),
		})
		table.insert(ribbons, { part = holder, trail = tr, phase = (i / 3) * math.pi * 2 })
	end
	-- drops leaping up off the ground round the feet
	local pad = Common.part({
		Size = Vector3.new(6, 6, 0.2),
		CFrame = CFrame.lookAt(feet + normal * 0.2, feet + normal * 2),
		Transparency = 1,
	})
	Common.cleanup(pad, windUp + 1)
	local leap = Common.emitter(pad, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.35,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.06 } }),
		Rate = 70 * budget.lod,
		Speed = NumberRange.new(10, 16),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(15, 15),
		Acceleration = Vector3.new(0, -20, 0),
		Lifetime = NumberRange.new(0.3, 0.45),
	})
	Water.glint(root.Position + Vector3.yAxis * 4, el, 2, 2)
	Common.sound("SplashCast", root)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not root.Parent then
			return
		end
		local t = os.clock() - t0
		local k = math.clamp(t / windUp, 0, 1)
		local e = 1 - (1 - k) ^ 2
		local top = root.Position + Vector3.new(0, 4.2 + 0.6 * e, 0) + root.CFrame.RightVector * 0.8
		local d = 0.6 + 3.4 * e
		local wob = Vector3.new(1 + math.sin(t * 17) * 0.07, 1 + math.sin(t * 13 + 1) * 0.07, 1)
		local cf = CFrame.new(top) * CFrame.Angles(t * 5, t * 4, 0)
		ball.CFrame = cf
		ball.Size = Vector3.one * d
		heart.CFrame = cf
		heart.Size = Vector3.one * d * 0.45 * wob
		for i, sh in ipairs(shells) do
			local sign = if i == 1 then 1 else -1
			sh.part.Size = sh.s0 * d * (if i == 1 then 1 else 0.85) * wob
			sh.part.CFrame = CFrame.new(top) * CFrame.Angles(t * 3 * sign, t * 7 * sign, (i - 1) * math.pi)
		end
		for i, o in ipairs(orbits) do
			local a = t * (14 + i * 3) + i * 2
			o.part.CFrame = CFrame.new(top) * o.tilt * CFrame.new(math.cos(a) * d * 0.62, 0, math.sin(a) * d * 0.62)
		end
		for _, r in ipairs(ribbons) do
			local ang = r.phase + t * (8 + 8 * k)
			local rad = 2.8 - 1.2 * k
			local y = -2.6 + ((t * 2.2 + r.phase / (math.pi * 2)) % 1) * 7
			r.part.CFrame = CFrame.new(root.Position + Vector3.new(math.cos(ang) * rad, y, math.sin(ang) * rad))
		end
	end)

	local done = false
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		leap.Enabled = false
		drip.Enabled = false
		for _, r in ipairs(ribbons) do
			r.trail.Enabled = false
			for _, e in ipairs(r.part:GetDescendants()) do
				if e:IsA("ParticleEmitter") then
					e.Enabled = false
				end
			end
		end
		local p = ball.Position
		local d = ball.Size.X
		for _, part in ipairs(ball:GetChildren()) do
			if part:IsA("BasePart") then
				part.Transparency = 1
			end
		end
		sprayOff.Enabled = false
		for _, o in ipairs(orbits) do
			o.trail.Enabled = false
		end
		Common.cleanup(ball, 0.6)
		if cancelled then
			if edge then
				edge:Destroy()
			end
			-- the ball bursts and rains down on the caster
			Water.drops(p, 40, el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(4, 10) })
			Water.splash(p, 1, el, { Size = NumberSequence.new(d * 1.6) })
			Common.sound("CastFizzle", p)
		else
			-- released: the ball is hurled down; the slam (impact) takes over and clears the telegraph
			active[char] = {
				stop = function()
					if edge then
						edge:Destroy()
					end
				end,
			}
			Water.body(if Mesh.has("WaterCrown") then "WaterCrown" else "Blob", {
				cf = CFrame.new(p) * CFrame.Angles(math.pi, 0, 0),
				scale = d / 2.4,
				vel = Vector3.new(0, -55, 0),
				time = 0.12,
				hold = 0.8,
				alpha = { 0, 0.4 },
			}, el)
			task.delay(1.2, function()
				local a = active[char]
				if a then
					a.stop()
					active[char] = nil
				end
			end)
		end
	end
	return handle
end

-- ===== the slam =====

function WaveSlam.impact(data)
	local el = Common.element(data.spell)
	local c = Water.colors(el)
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local caster = data.caster
	local budget = Kit.budget.new(center, Kit.isMine(caster))
	local lift = center + normal * 0.1

	local a = caster and active[caster]
	if a then
		a.stop()
		active[caster] = nil
	end

	-- frame one: a big glint, a flat white disc flash for 2 frames, a tall crown bursting up in the middle
	Water.glint(lift + normal * 2.5, el, 13, 3)
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, 9, 9),
		CFrame = Mesh.up(lift, normal, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = c.foam,
	})
	task.delay(0.05, function()
		disc:Destroy()
	end)
	Water.crown(center, normal, 7, el, { time = 0.65, tall = 1.8, rise = 1.5 })
	Water.splash(lift + normal * 2.5, 2, el, {
		Size = Common.nseq({ { 0, 8 }, { 1, 10 } }),
		Lifetime = NumberRange.new(0.65, 0.75),
	}, budget)
	Kit.floorLight(center, el.Light, r * 0.9, 1.6, 0.6, { budget = budget, reach = 6 })
	Common.sound("SplashCast", center)
	Common.sound("BodyLand", center)
	Common.shake(0.4, 0.3, center, 45)
	Water.overlayNear(center, r + 2, el, caster)

	-- +1 frame: the circular breaking wave rushing out to the edge, a second smaller one behind it
	local ringMesh = if Mesh.has("WaveRing") then "WaveRing" else "ShockRing"
	local R0 = 1.08 -- WaveRing radius at scale 1 (kit size)
	task.delay(0.02, function()
		Water.body(ringMesh, {
			cf = Mesh.up(lift, normal),
			scale = Vector3.new(2.2 / R0, 2.6, 2.2 / R0),
			grow = Vector3.new(r / 2.2, 0.75, r / 2.2),
			time = 0.62,
			hold = 0.45,
			alpha = { 0, 1 },
			spin = Vector3.new(0, 0.5, 0),
		}, el)
	end)
	task.delay(0.1, function()
		Water.body(ringMesh, {
			cf = Mesh.up(lift, normal),
			scale = Vector3.new(1.5 / R0, 1.7, 1.5 / R0),
			grow = Vector3.new(r * 0.62 / 1.5, 0.6, r * 0.62 / 1.5),
			time = 0.55,
			hold = 0.35,
			alpha = { 0.1, 1 },
		}, el)
	end)

	-- spray bursting off the crest all round as it runs (one moving emitter per lane, emit, move on)
	local spray = Kit.flip("WaterSplash", {
		Color = ColorSequence.new(c.foam, c.foam:Lerp(el.Secondary, 0.5)),
		LightEmission = 0.2,
		LightInfluence = 0.55,
		Size = Common.nseq({ { 0, 3.5 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.75, 0.15 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.6),
		Speed = NumberRange.new(0, 1),
		SpreadAngle = Vector2.new(6, 6),
		EmissionDirection = Enum.NormalId.Top,
		Rotation = NumberRange.new(-10, 10),
		RotSpeed = NumberRange.new(0),
	})
	local nSpray = math.min(budget:take("particles", 30), 30)
	local lanes = 3 -- moving emitters (budget: few emitters per cast)
	local holders = {}
	for i = 1, lanes do
		local h, att = Common.anchor(CFrame.new(lift), 1.4)
		holders[i] = { part = h, e = Common.emitter(att, spray), a = (i / lanes) * math.pi * 2 }
	end
	local t0 = os.clock()
	local emitted, frame = 0, 0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		frame += 1
		local k = math.clamp((os.clock() - t0) / 0.5, 0, 1)
		local d = 2 + (r - 2) * (1 - (1 - k) ^ 3)
		for _, h in ipairs(holders) do
			h.a += 1.3 -- jump round the circle so the bursts spread all the way round
			local out = Vector3.new(math.cos(h.a), 0, math.sin(h.a))
			h.part.CFrame = CFrame.new(lift + out * d + normal * 1.6)
			if emitted < nSpray and frame % 2 == 0 then
				h.e:Emit(1)
				emitted += 1
			end
		end
		if k >= 1 then
			conn:Disconnect()
		end
	end)

	-- +35 ms: streak drops flung out low and wide, a few real drops
	task.delay(0.035, function()
		local _, jet = Common.anchor(Mesh.up(lift + normal * 0.8, normal, 0), 2)
		Water.drops(jet, 60, el, {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(r * 1.2, r * 2.2),
			Drag = 1.2,
		}, budget)
		Water.dropMeshes(lift + normal, if budget.lod >= 1 then 6 else 2, el, normal, 30)
	end)

	-- +150 ms: mist rolling out low, foam rings dissolving, the ground left wet with puddles
	task.delay(0.15, function()
		local _, roll = Common.anchor(Mesh.up(lift + normal * 0.5, normal, 0), 3)
		Water.mist(roll, 14, el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(0, 180),
			Speed = NumberRange.new(r * 1.1, r * 1.6),
			Drag = 3,
			Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
			Lifetime = NumberRange.new(1, 1.4),
		}, budget)
		Water.foamRing(center, normal, 2, r * 0.75, 1.1, el, 0.2)
		Water.wetGround(center, normal, r * 2, 3.5, el)
		Water.puddle(center, normal, 6, el, 3.2)
		for i = 1, if budget.lod >= 1 then 4 else 1 do
			local ang = math.random() * math.pi * 2
			local p = center + Vector3.new(math.cos(ang), 0, math.sin(ang)) * r * (0.35 + math.random() * 0.4)
			local g = Ground.find(p + Vector3.yAxis * 3, Vector3.yAxis, 8)
			if g then
				task.delay(i * 0.06, function()
					Water.puddle(g.position, g.normal, 2.5 + math.random() * 2, el, 2.6)
				end)
			end
		end
	end)

	-- +350 ms: the spray rains back down over the area
	task.delay(0.35, function()
		local sky = Common.anchor(CFrame.new(center + normal * 9), 2.5)
		sky.Size = Vector3.new(r * 1.3, 0.5, r * 1.3)
		local n = budget:take("particles", 60)
		if n > 0 then
			Common.burst(sky, n, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 2.4 }, { 1, 2 } }),
				Color = Common.seq(c.foam, el.Secondary),
				LightEmission = 0.3,
				LightInfluence = 0.55,
				Size = Common.nseq({ { 0, 0.1 }, { 1, 0.06 } }),
				Speed = NumberRange.new(4, 10),
				EmissionDirection = Enum.NormalId.Bottom,
				Acceleration = Vector3.new(0, -60, 0),
				Lifetime = NumberRange.new(0.45, 0.7),
			})
		end
	end)
end

return WaveSlam
