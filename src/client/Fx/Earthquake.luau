-- Earthquake look (Earth + Slam, Source Ground; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
--
--   charge   (WindUp, the caster hops) a wide squat with both fists raised: molten gold gathers in both fists,
--            cracks creep out from under the feet, stones lift off the floor and hang trembling, dust curls along
--            the ground, and a thin amber ring on the floor marks the whole Radius before it lands.
--   impact   both fists hammer the ground. Frame one: the world dims for a moment (Kit.stage, FOV kick), a hard
--            gold star, a white ground flash, a short floor light. Then glowing crack lines race out to the
--            Radius and a wave of fractured slabs (Blender "FracturedSlab" with molten seams, "SlabCore") juts up
--            behind them from the middle to the edge, leaning outward; a razor-thin shock ring and a dust wall run
--            out, streak sparks, real rocks (some molten) fly, bounce and settle, dust rolls out along the ground,
--            a gouge with glowing cracks and a crater rim under the fists, the bodies flash gold as the wave
--            reaches them.
--   tail     the slabs sink back one after another (edge first), embers drift, the ground rumbles for a second.
-- Interface: Fx/Slam.luau (charge(data), impact(data)).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Earthquake = {}

local WHITE = Color3.new(1, 1, 1)
local RACE = 0.32 -- seconds the cracks take to reach the edge

-- ===== charge =====

function Earthquake.charge(data)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local el, spell = Common.element(data.spell)
	local windUp: number = data.windUp or spell.WindUp or 0.5
	local t0 = os.clock()
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))

	-- the ground answers under the feet (cracks, lifted stones, dust, specks, floor glow)
	local ground = Earth.groundCharge(data, windUp, { stones = 8, ring = 3, reach = 4.5 })
	-- the Radius marked on the floor
	local g = Earth.ground(root.Position, 10)
	if g then
		Mesh.play("RingThin", {
			cf = Mesh.up(g.position + g.normal * 0.08, g.normal),
			scale = Vector3.new(spell.Radius, 3, spell.Radius),
			grow = Vector3.new(0.97, 1, 0.97),
			time = windUp + 0.15,
			hold = 0.85,
			color = el.Light,
			alpha = { 0.35, 1 },
			spin = Vector3.new(0, 0.6, 0),
		})
	end
	-- molten gold gathering in both fists
	local glows = {}
	for _, name in ipairs({ "RightHand", "LeftHand" }) do
		local hand = char:FindFirstChild(name) :: BasePart?
		if hand and hand:IsA("BasePart") then
			local glow = Common.part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 0.3,
				CFrame = hand.CFrame,
				Color = el.Secondary,
				Transparency = 0.15,
			})
			local att = Instance.new("Attachment")
			att.Parent = glow
			local pull = Common.emitter(att, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
				Rate = 26 * lod,
				Color = Common.seq(el.Core, el.Secondary),
				Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
				Speed = NumberRange.new(-10, -7),
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Lifetime = NumberRange.new(0.16),
				LockedToPart = true,
			})
			pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			table.insert(glows, { part = glow, hand = hand, pull = pull })
		end
	end
	Common.sound("SlamCharge", root)

	local done = false
	local cancelConn: RBXScriptConnection? = nil
	local function finish(cancelled: boolean)
		if done then
			return
		end
		done = true
		if cancelConn then
			cancelConn:Disconnect()
		end
		if ground then
			ground.stop(cancelled)
		end
		for _, gl in ipairs(glows) do
			gl.pull.Enabled = false
			gl.part:Destroy()
		end
	end
	cancelConn = Common.Cancelled.Event:Connect(function(who)
		if who == char then
			finish(true)
		end
	end)
	Kit.every(function()
		if done then
			return false
		end
		local t = os.clock() - t0
		local k = math.clamp(t / windUp, 0, 1)
		for _, gl in ipairs(glows) do
			if gl.hand.Parent then
				gl.part.CFrame = gl.hand.CFrame * CFrame.new(0, -0.3, 0)
				gl.part.Size = Vector3.one * (0.3 + 0.55 * k)
				gl.part.Color = el.Secondary:Lerp(WHITE, k * 0.5)
			end
		end
		if t >= windUp then
			finish(false)
			return false
		end
		return true
	end)
	task.delay(windUp + 1, function()
		finish(true)
	end)
end

-- ===== impact =====

-- one fractured slab jutting up out of the ground, leaning away from the middle, then sinking back
local function slab(look, out: Vector3, size: Vector3, el, life: number, budget)
	local n: Vector3 = look.normal
	local lean = math.rad(20 + math.random() * 22)
	local side = out:Cross(n)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	-- stands across the crack (its face toward the middle), leaning outward about its foot
	local base = CFrame.fromMatrix(look.position - n * 0.4, side, n, -out)
		* CFrame.Angles(-lean, 0, math.rad((math.random() - 0.5) * 20))
	local standing = base * CFrame.new(0, size.Y * 0.42, 0)
	local buried = base * CFrame.new(0, -size.Y * 0.6, 0)
	local rock = Earth.rockWithCore("FracturedSlab", "SlabCore", buried, size, look, el, { cool = 1.3 })
	Common.tween(rock, 0.07, { CFrame = standing }, Enum.EasingStyle.Back)
	task.delay(life, function()
		if rock.Parent then
			Common.tween(rock, 0.45, { CFrame = buried }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Common.cleanup(rock, life + 0.5)
	if budget.lod >= 0.5 then
		Kit.flipBurst(
			look.position + n * 0.4,
			"DustBurst",
			2,
			Earth.dustProps({
				Size = Common.nseq({ { 0, 1.4 }, { 1, 4 } }),
				Speed = NumberRange.new(2, 5),
				Transparency = Common.nseq({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
			}),
			{ budget = budget }
		)
	end
end

function Earthquake.impact(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local look = Ground.find(center, normal, 4)
		or { position = center, normal = normal, color = Earth.ROCK, material = Enum.Material.Slate }
	local p: Vector3 = look.position
	local n: Vector3 = look.normal
	local budget = Kit.budget.new(p, Kit.isMine(caster))
	local facing = Vector3.zAxis
	local root = caster and caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		facing = Earth.flat(root.CFrame.LookVector)
	end

	-- 1. frame one: the world dims a moment, a hard star, a white ground flash, the floor light
	Kit.stage({ from = p, hold = 0.18 })
	Kit.starFlash(p + n * 1.6, el.Primary, 18, 3)
	Common.disc(p + n * 0.08, n, el.Core, 4, r * 0.9, 0.08, 0.1)
	Kit.floorLight(p, el.Light, 16, 2.6, 0.75, { budget = budget, reach = 3 })

	-- 2. crack lines racing out to the Radius, and the slab wave behind them
	Earth.cracksOut(
		p,
		r,
		if budget.lod >= 1 then 10 else 6,
		el,
		RACE,
		{ width = 0.26, cool = 1.8, life = 3.4, start = 1.2 }
	)
	local rings = if budget.lod >= 1 then { { 0.3, 4 }, { 0.55, 6 }, { 0.82, 8 } } else { { 0.4, 3 }, { 0.75, 5 } }
	for ri, ring in ipairs(rings) do
		local k, count = ring[1], ring[2]
		for i = 1, count do
			local a = (i / count) * math.pi * 2 + ri * 0.7 + math.random() * 0.35
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local at = p + out * r * k
			task.delay(RACE * k, function()
				local gg = Ground.find(at, n, 6)
				if gg then
					local sz = Vector3.new(2.2 + math.random() * 1.4, 1.6 + (1 - k) * 1.4 + math.random() * 0.6, 0.55)
					slab(gg, out, sz, el, 1.25 - k * 0.45 + math.random() * 0.15, budget)
				end
			end)
		end
	end

	-- 3. shock: a razor-thin white ring at full speed, a gold one slower, a wall of dust behind them
	Mesh.play("RingThin", {
		cf = Mesh.up(p + n * 0.15, n),
		scale = Vector3.new(2, 4, 2),
		grow = Vector3.new(r / 2, 0.15, r / 2),
		time = 0.26,
		hold = 0.15,
		color = WHITE,
		alpha = { 0, 1 },
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(p + n * 0.12, n),
		scale = Vector3.new(1.6, 5, 1.6),
		grow = Vector3.new(r / 1.8, 0.2, r / 1.8),
		time = 0.4,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Mesh.play("ShockWall", {
		cf = Mesh.up(p + n * 0.3, n),
		scale = Vector3.new(r * 0.12, 1.8, r * 0.12),
		grow = Vector3.new(8, 1.2, 8),
		time = 0.55,
		hold = 0.1,
		material = Enum.Material.SmoothPlastic,
		color = Earth.DUST:Lerp(look.color, 0.4),
		alpha = { 0.35, 1 },
	})

	-- 4. hand-off: sparks (+35 ms), rocks (+60 ms), dust rolling out
	local _, att = Common.anchor(CFrame.lookAt(p + n * 0.6, p + n * 3), 4)
	task.delay(0.035, function()
		Kit.sparks(att, 45, {
			el = el,
			dir = n,
			spread = 60,
			speed = { 50, 110 },
			life = { 0.2, 0.45 },
			gravity = 80,
			drag = 4,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		Earth.debris(p, n, 10, {
			look = look,
			size = { 0.6, 1.4 },
			speed = { 10, 26 },
			up = { 30, 55 },
			hot = 3,
			el = el,
			dust = true,
			budget = budget,
		})
	end)
	Earth.dustRoll(p, n, r, { jets = 14, budget = budget, life = 1.6 })
	Earth.dustColumn(p, n, 2.2, { count = 8, spread = 50, budget = budget })

	-- 5. under the fists: a gouge with glowing cracks and a crater rim
	Kit.groundMark(
		"gouge",
		p + facing * 2.5,
		n,
		9,
		{ el = el, dark = Earth.ASH, dir = facing, coolTime = 2.2, reach = 3, budget = budget }
	)
	Mesh.rock("Crater", {
		cf = Mesh.up(p + n * 0.05, n),
		scale = Vector3.new(2.6, 1.3, 2.6),
		time = 3,
		hold = 0.85,
	}, look)

	-- 6. bodies flash gold as the wave reaches them
	Earth.struck(p, r, caster, el, RACE)

	-- 7. tail: embers drifting up, a rumble
	task.delay(0.25, function()
		local e = Kit.flip("EmberSpecks", {
			Color = Common.seq(el.Core, el.Secondary, el.Light),
			Size = Common.nseq({ { 0, 0.24 }, { 1, 0 } }),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(4, 10),
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.8, 1.6),
		})
		if not Kit.hasFlip("EmberSpecks") then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
			e.FlipbookMode = nil
		end
		Kit.flipBurst(att, "EmberSpecks", 18, e, { budget = budget })
	end)
	Common.sound("SlamImpact", p)
	Common.sound("PillarRise", p)
	Common.shake(0.9, 0.4, p, 60)
	task.delay(0.3, function()
		Common.shake(0.25, 1, p, 50) -- the long low rumble after the hit
	end)
end

return Earthquake
