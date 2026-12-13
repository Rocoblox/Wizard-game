-- Firestorm look (Rare, Fire + Wind: "a spinning wall of fire wind that pushes outward", Wizard Combo Spells §4).
-- Server: Forms/Slam.luau with RingSpeed (the wall races outward; each body is hit when it gets there).
--
-- In plain words, phase by phase:
--   charge   the wizard spins up: a rune circle the size of the blast burns onto the ground (the telegraph),
--            dust and ash start whirling round the feet, a small whirl of fire (twisting flame ribbons, Blender
--            mesh) wraps the body and grows, flame tongues and embers spiral up it, a warm light grows.
--   release  a star at the feet, a burst of fire thrown out all round, the whirl bursts outward.
--   wall     a ring-shaped wall of spinning fire wind (16 twisting flame ribbons spinning on their own axes, a dark
--            ash copy behind each) races outward to the edge at the server's RingSpeed, rolling flames and grey
--            ash torn off its top, a thin air ring skimming the ground ahead of it, a spiral scorch left behind.
--   end      at the edge the wall flares up and blows apart into embers and a ring of ash smoke; the scorch and
--            the cooling cracks at the centre stay a moment.
--   hit      flames and wind streaks rip past the struck body; it flashes deep orange (once a second at most).
--
-- Interface: Firestorm.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns
-- the same charge), Firestorm.impact(data) (Fx/Slam.luau Own), Firestorm.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local Firestorm = {}

local ASH = Color3.fromRGB(120, 108, 98) -- ash and dust whirled up by the wind (mid grey: self-lit dust)
local WALL = 16 -- flame ribbons in the wall

type ChargeState = { t0: number, stop: (cancelled: boolean) -> () }
local active: { [Instance]: ChargeState } = {}

local function groundUnder(char: Model): (Vector3, Vector3)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = if root then root.Position else char:GetPivot().Position
	return FR.ground(pos, 10)
end

-- ===== charge: the fire whirl wraps the spinning wizard =====

function Firestorm.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.6
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	if old then
		old.stop(false)
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, normal = groundUnder(char)
	local t0 = os.clock()
	local done = false

	-- 1. the telegraph: a rune circle the size of the blast
	local rune = Kit.groundMark("rune", feet, normal, (spell.Radius or 20) * 2, { el = el, life = wu + 0.5 })
	-- 2. dust and ash whirling round the feet
	local _, footAtt = Common.anchor(CFrame.new(feet + normal * 0.5), wu + 2)
	local dust = Common.emitter(
		footAtt,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(ASH),
			Rate = 22 * math.max(lod, 0.5),
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(4, 7),
			SpreadAngle = Vector2.new(20, 20),
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			RotSpeed = NumberRange.new(200, 360),
		})
	)
	-- 3. the fire whirl: three twisting ribbon funnels round the body, spinning at different speeds
	local whirl: { BasePart } = {}
	for i = 1, 3 do
		local m = Mesh.clone("FireVortex", {
			Material = Enum.Material.Neon,
			Color = if i == 2 then el.Primary else el.Secondary,
			Transparency = 0.45,
			CFrame = CFrame.new(root.Position),
		})
		if m then
			table.insert(whirl, m)
		end
	end
	local _, orbit = Common.anchor(CFrame.new(root.Position), wu + 2)
	local tongues = Common.emitter(
		orbit,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 40,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(15, 15),
			Speed = NumberRange.new(5, 9),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.25, 0.35),
			LightEmission = 0.4,
		})
	)
	local embers = Common.emitter(
		orbit,
		FR.embers(el, {
			Rate = 30 * lod,
			Speed = NumberRange.new(6, 12),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			Drag = 1.5,
			Lifetime = NumberRange.new(0.5, 0.9),
		})
	)
	local light = Kit.floorLight(feet, el.Light, 14, 2.2, 0.5, { grow = wu })
	Common.sound("SlamCharge", root)
	Common.sound("GustCast", root)

	Kit.every(function()
		if done or not root.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(wu, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local base = root.Position - Vector3.new(0, 2.8, 0)
		local t = os.clock()
		for i, m in ipairs(whirl) do
			local s = (0.8 + 1.1 * e) * (1 + (i - 2) * 0.12)
			m.Size = Vector3.new(1.95 * s, 2.82 * (0.9 + 0.8 * e), 1.96 * s)
			local spin = t * (10 + i * 3) * (if i == 2 then -1 else 1)
			m.CFrame = CFrame.new(base + Vector3.new(0, m.Size.Y * 0.5, 0)) * CFrame.Angles(0, spin, 0)
			m.Transparency = 0.6 - 0.2 * e
		end
		local a = t * 14
		local r = 1.4 + 1.2 * e
		orbit.WorldPosition = base + Vector3.new(math.cos(a) * r, 0.5, math.sin(a) * r)
		tongues.Rate = 20 + 60 * e
		dust.Rate = (14 + 30 * e) * math.max(lod, 0.5)
		return true
	end)

	local state: ChargeState
	state = {
		t0 = t0,
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			if active[char] == state then
				active[char] = nil
			end
			dust.Enabled = false
			tongues.Enabled = false
			embers.Enabled = false
			if rune then
				rune:stop()
			end
			if cancelled then
				Kit.popLight(light, true)
				for _, m in ipairs(whirl) do
					Kit.fade(m, 0.2, { thin = "XZ" })
				end
				Kit.sparks(
					root.Position,
					14,
					{ el = el, speed = { 10, 20 }, gravity = 50, life = { 0.2, 0.4 }, lod = lod }
				)
				Common.sound("CastFizzle", root.Position)
			else
				for _, m in ipairs(whirl) do
					m:Destroy() -- the wall takes over on the release frame
				end
			end
		end,
	}
	active[char] = state
	local conn
	conn = Common.Cancelled.Event:Connect(function(caster)
		if caster == char then
			conn:Disconnect()
			state.stop(true)
		end
	end)
	task.delay(wu + 1, function()
		conn:Disconnect()
		state.stop(false)
	end)
	return state
end

-- ===== the release: a wall of fire wind racing outward =====

function Firestorm.impact(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local st = active[char]
	if st then
		st.stop(false)
	end
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or spell.Radius or 20
	local roll = radius / (spell.RingSpeed or 42) -- the same speed the server hits with
	local budget = Kit.budget.new(center, Kit.isMine(char))
	local lift = center + normal * 0.3
	local _, att = Common.anchor(CFrame.lookAt(lift, lift + normal), 3)

	-- frame 1: a star at the feet, fire thrown out all round
	Kit.starFlash(center + normal * 1.5, el.Primary, 10, 3)
	Kit.flipBurst(att, "FireBurstHD", 8, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 190, 150)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(85, 85),
		Speed = NumberRange.new(16, 26),
		Drag = 6,
		Size = Common.nseq({ { 0, 4 }, { 1, 8 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
		LightEmission = 0.5,
	}, { budget = budget })
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, tint = el.Light, world = 0.3 })
	Common.sound("SlamImpact", center)
	Common.sound("GustCast", center)
	Common.shake(0.35, 0.3, center, 45)
	task.delay(0.035, function()
		Kit.sparks(center + normal, 36, {
			el = el,
			dir = normal,
			spread = 88,
			speed = { 50, 90 },
			life = { 0.2, 0.4 },
			gravity = 30,
			budget = budget,
		})
	end)

	-- the ground: a spiral scorch (the wind's path) and cooling cracks at the centre
	Ground.scorch(center, normal, radius * 1.4, 3.5, 0.35)
	Mesh.play("Swirl", {
		cf = Mesh.up(center + normal * 0.08, normal, math.random() * 6),
		scale = Vector3.new(radius * 0.35, 0.3, radius * 0.35),
		time = 3,
		hold = 0.5,
		color = el.Dark,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.2, 1 },
	})
	Kit.groundMark("magma", center, normal, 7, { el = el, budget = budget, coolTime = 2 })

	-- a thin air ring skimming the ground just ahead of the wall
	Mesh.play("RingThin", {
		cf = Mesh.up(center + normal * 0.2, normal),
		scale = Vector3.new(1.2, 3, 1.2),
		grow = Vector3.new(radius * 0.95, 0.3, radius * 0.95),
		growEase = "linear",
		time = roll * 1.05,
		hold = 0.6,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})

	-- the wall: twisting flame ribbons on a ring, each spinning on its own axis, with a dark ash copy behind it
	local parts: { { m: BasePart, d: BasePart?, a: number, spin: number } } = {}
	for i = 1, WALL do
		local a = (i / WALL) * math.pi * 2
		local m = Mesh.clone("FireVortex", {
			Material = Enum.Material.Neon,
			Color = if i % 2 == 0 then el.Secondary else el.Primary,
			Transparency = 0.6, -- was 0.3: solid neon ribbons read as a lattice (review 2026-12-10)
		})
		if m then
			local d = if budget.lod >= 0.5
				then Mesh.clone("FireVortex", {
					Material = Enum.Material.SmoothPlastic,
					Color = el.Dark,
					Transparency = 0.55,
				})
				else nil
			table.insert(
				parts,
				{ m = m, d = d, a = a, spin = (8 + math.random() * 6) * (if i % 2 == 0 then 1 else -1) }
			)
		end
	end
	-- three lanes of flames (and one of ash) emitted along the moving ring every frame
	local lanes = {}
	local nLanes = if budget:take("emitters", 3) >= 3 then 3 else 1
	for i = 1, nLanes do
		local _, a = Common.anchor(CFrame.new(center), roll + 2)
		lanes[i] = Common.emitter(
			a,
			FR.burst({
				Color = Common.seq(el.Secondary, el.Primary),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(20, 20),
				Speed = NumberRange.new(6, 12),
				Acceleration = Vector3.new(0, 8, 0),
				Size = Common.nseq({ { 0, 3 }, { 1, 5.5 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.5),
				LightEmission = 0.45,
				RotSpeed = NumberRange.new(-200, 200),
			})
		)
	end
	local _, ashAtt = Common.anchor(CFrame.new(center), roll + 3)
	local ash = Common.emitter(
		ashAtt,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(ASH),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(35, 35),
			Speed = NumberRange.new(5, 10),
			Size = Common.nseq({ { 0, 3 }, { 1, 7 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
			RotSpeed = NumberRange.new(-120, 120),
		})
	)
	local light = Kit.floorLight(center, el.Light, math.min(radius, 20), 2.4, roll + 0.5, { budget = budget })

	local t0 = os.clock()
	local lastEmit = 0
	local lane = 1
	Kit.every(function()
		local t = os.clock() - t0
		local k = math.clamp(t / roll, 0, 1)
		local r = 2 + (radius - 2) * k
		local h = 2.4 + 0.6 * k -- the ribbons stretch a little as they spread
		local w = math.max(1.6, r * 0.42) -- wide enough to close the ring
		for _, p in ipairs(parts) do
			local pos = center + Vector3.new(math.cos(p.a + t * 0.8) * r, 0, math.sin(p.a + t * 0.8) * r)
			local cf = CFrame.new(pos + normal * (2.82 * h * 0.5)) * CFrame.Angles(0, t * p.spin, 0)
			p.m.Size = Vector3.new(w, 2.82 * h, w)
			p.m.CFrame = cf
			if p.d then
				p.d.Size = Vector3.new(w * 1.12, 2.82 * h * 0.95, w * 1.12)
				p.d.CFrame = cf * CFrame.new(0, -0.2, 0)
			end
		end
		if os.clock() - lastEmit > 1 / 40 then
			lastEmit = os.clock()
			local a = math.random() * math.pi * 2
			local pos = center + Vector3.new(math.cos(a) * r, 1, math.sin(a) * r)
			local em = lanes[lane]
			if em and em.Parent then
				(em.Parent :: Attachment).WorldPosition = pos
				em:Emit(if budget.lod >= 0.5 then 2 else 1)
			end
			lane = lane % #lanes + 1
			if math.random() < 0.5 then
				ashAtt.WorldPosition = pos + Vector3.new(0, 3, 0)
				ash:Emit(1)
			end
		end
		if k >= 1 then
			return false
		end
		return true
	end)
	if light then
		task.delay(roll, function()
			Kit.fade(light, 0.4)
		end)
	end

	-- at the edge: the wall flares up and blows apart into embers and ash
	task.delay(roll, function()
		for _, p in ipairs(parts) do
			local s = p.m.Size
			Common.tween(p.m, 0.25, {
				Size = Vector3.new(s.X * 1.3, s.Y * 1.5, s.Z * 1.3),
				CFrame = p.m.CFrame * CFrame.new(0, s.Y * 0.25, 0),
			})
			Kit.fade(p.m, 0.3, { thin = "XZ" })
			if p.d then
				Kit.fade(p.d, 0.4, { thin = "XZ" })
			end
		end
		local jobs = {}
		for i = 1, 12 do
			local a = (i / 12) * math.pi * 2
			jobs[i] = { at = center + Vector3.new(math.cos(a) * radius, 2.5, math.sin(a) * radius), n = 3 }
		end
		Kit.emitMany(
			FR.embers(el, {
				Speed = NumberRange.new(4, 10),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Top,
				Drag = 1,
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.9, 1.6),
			}),
			jobs,
			{ lanes = 2, budget = budget }
		)
		local smokeJobs = {}
		for i = 1, 8 do
			local a = (i / 8) * math.pi * 2 + 0.2
			smokeJobs[i] = { at = center + Vector3.new(math.cos(a) * radius, 3, math.sin(a) * radius), n = 1 }
		end
		Kit.emitMany(
			FR.smoke(el.Dark:Lerp(ASH, 0.4), {
				Speed = NumberRange.new(2, 5),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 4 }, { 1, 9 } }),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.2, 1.8),
			}),
			smokeJobs,
			{ lanes = 1, budget = budget }
		)
	end)
	task.delay(roll + 0.5, function()
		for _, p in ipairs(parts) do
			if p.m.Parent then
				p.m:Destroy()
			end
			if p.d and p.d.Parent then
				p.d:Destroy()
			end
		end
	end)
end

-- ===== a body caught by the wall =====

function Firestorm.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	local dir: Vector3 = (data and data.dir) or Vector3.zAxis
	Kit.starFlash(point, el.Primary, 2.6, 2, { pop = false })
	Kit.flipBurst(point, "FireBurstHD", 4, {
		Color = Common.seq(el.Secondary, el.Primary),
		Size = Common.nseq({ { 0, 1.4 }, { 1, 3.2 } }),
		Speed = NumberRange.new(4, 8),
		Acceleration = Vector3.new(0, 6, 0) + dir * 10,
		Lifetime = NumberRange.new(0.35, 0.5),
	}, { budget = budget })
	Kit.sparks(
		point,
		14,
		{ el = el, dir = dir, spread = 40, speed = { 30, 55 }, life = { 0.15, 0.3 }, budget = budget }
	)
	Kit.slash(CFrame.lookAt(point, point + dir) * CFrame.Angles(0, 0, math.rad(80)), {
		el = el,
		size = 5,
		time = 0.16,
		sweep = 1.2,
	})
	FR.overlay(data and data.victim, el.Primary)
end

return Firestorm
