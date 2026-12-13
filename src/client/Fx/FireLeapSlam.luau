-- Meteor Leap look (Epic batch 1, Element + Technique: Fire + Leap Slam = Fire + Push + Rain; Source "Ground", pose
-- "LeapSlam"). "Leap into the air wrapped in fire and crash down like a meteor. Leaves a burning crater." Server:
-- Forms/LeapSlam with the option Crater (Forms/Crater: the crater keeps burning whoever walks through it). Effect:
-- Burn. One shape word: METEOR.
--
-- Charge (Charge.luau finds it: OwnSteps): flames catch round the feet and climb the legs, embers are sucked down
--   into the floor, an orange floor light grows; a star glint just before the jump.
-- Leap (SpellStep "leap"): a fire burst and scorch where the feet left the ground; the body flies up wrapped in
--   fire (big flames off the body, a wide orange trail over a thin white-hot one, a black smoke tail and embers
--   raining from it). Where it will land: a heat circle glows with a thin ring closing in and the light growing
--   (the Rain warning: it can be dodged). Coming down, the fire round the body grows into a meteor head (a cone of
--   flame pointing at the ground) with streaks racing past it.
-- Slam (SpellStep "slam"): the Fire Mortar landing, which is already a meteor strike (fireball, flame column and
--   crown, molten chunks, soot mushroom, shock ring) at the leap's size, and the burning crater of the Crater option.

local Players = game:GetService("Players")

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local FireMortar = require(script.Parent.FireMortar)
local Kit = require(script.Parent.Kit)
local LeapSlam = require(script.Parent.LeapSlam)
local Mesh = require(script.Parent.Mesh)
local Arcane = require(script.Parent.Arcane)

local FireLeapSlam = {}
FireLeapSlam.OwnSteps = true -- Fx/init.luau routes this spell's steps, charge and body hits here

local SOOT = Color3.fromRGB(30, 24, 22)

local leaps: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function feetOf(char: Model): (Vector3?, Vector3)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil, Vector3.yAxis
	end
	local pos, n = FR.ground(root.Position, 8)
	return pos, n
end

-- ===== charge: fire catching round the feet =====

function FireLeapSlam.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local feet, n = feetOf(char)
	if not feet then
		return nil
	end
	local budget = Kit.budget.new(feet, Kit.isMine(char))
	local holder = Common.part({ Size = Vector3.new(4, 0.2, 4), Transparency = 1, CFrame = Mesh.up(feet + n * 0.2, n) })
	local flames = Common.emitter(
		holder,
		FR.flame({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Rate = 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 1.6 }, { 0.6, 1.1 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.35, 0.55),
			LightEmission = 0.5,
		})
	)
	local suck = Common.part({ Size = Vector3.one * 7, Transparency = 1, CFrame = CFrame.new(feet + n * 1.5) })
	local embers = Common.emitter(
		suck,
		FR.embers(el, {
			Rate = budget:take("particles", 30),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(6, 8),
			Lifetime = NumberRange.new(0.4, 0.5),
		})
	)
	embers.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local light =
		Kit.floorLight(feet, el.Light, 10, 1.4, windUp + 0.3, { budget = budget, grow = windUp, growTo = 0.6 })
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local f, n2 = feetOf(char)
		if f then
			holder.CFrame = Mesh.up(f + n2 * 0.2, n2)
			suck.CFrame = CFrame.new(f + n2 * 1.5)
		end
		flames.Rate = (10 + 40 * k) * budget.lod
		flames.Speed = NumberRange.new(3 + 5 * k, 6 + 8 * k)
		if not glinted and k >= 0.85 then
			glinted = true
			Kit.starFlash((f or feet) + Vector3.new(0, 1, 0), el.Secondary, 4, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			flames.Enabled = false
			embers.Enabled = false
			Common.cleanup(holder, 0.8)
			Common.cleanup(suck, 0.8)
			Kit.popLight(light, cancelled)
			if cancelled then
				Kit.flipBurst(feet + n, "SmokeRoll", 3, FR.smoke(SOOT, { Speed = NumberRange.new(2, 4) }))
			end
		end,
	}
end

-- ===== the leap: a body wrapped in fire, the landing marked =====

function FireLeapSlam.leap(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local time: number = data.time
	local budget = Kit.budget.new(point, Kit.isMine(char))
	local lod = budget.lod
	local player = Players.LocalPlayer
	if root and player and char == player.Character then
		LeapSlam.moveOwnBody(root, data)
	end

	-- the take-off: a fire burst and a scorch where the feet were
	local from: Vector3 = data.from
	local feet, up0 = FR.ground(from, 8)
	Kit.impact(feet, {
		el = el,
		normal = up0,
		size = 0.7,
		budget = budget,
		sparks = 24,
		embers = 10,
		mark = "magma",
		markSize = 5,
		markOpts = { coolTime = 1.2 },
		shake = 0.25,
		sound = "DashCast",
	})
	Common.sound("FlameCast", feet)

	-- the warning where it lands: a heat circle, a thin ring closing in, the light growing
	local glow = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.12, r * 2, r * 2),
		CFrame = CFrame.lookAt(point + normal * 0.08, point + normal * 2) * CFrame.Angles(0, math.rad(90), 0),
		Color = el.Primary,
		Transparency = 0.85,
		Material = Enum.Material.Neon,
	})
	local edge = Arcane.neon("RingThin", el.Secondary, 0.5)
	local edgeTpl = edge and edge.Size
	local warnLight =
		Kit.floorLight(point, el.Light, r * 1.4, 2, time + 0.2, { budget = budget, grow = time, growTo = 0.9 })
	Common.sound("RainWarn", point)

	-- the body on fire: big flames, a white-hot trail inside a wide orange one, a smoke tail, embers
	local live: { Instance } = { glow }
	local emitters: { ParticleEmitter } = {}
	local trails: { Trail } = {}
	if root then
		local fire = Common.emitter(
			root,
			FR.flame({
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				Rate = 40 * lod + 10,
				Shape = Enum.ParticleEmitterShape.Box,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 3 }, { 0.6, 2 }, { 1, 0.4 } }),
				Lifetime = NumberRange.new(0.25, 0.4),
				LightEmission = 0.6,
			})
		)
		table.insert(emitters, fire)
		local smoke = Common.emitter(
			root,
			FR.smoke(SOOT, {
				Rate = 18 * lod,
				Speed = NumberRange.new(0.5, 1.5),
				Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
			})
		)
		table.insert(emitters, smoke)
		local ember = Common.emitter(root, FR.embers(el, { Rate = 25 * lod, Speed = NumberRange.new(2, 6) }))
		table.insert(emitters, ember)
		for i, w in ipairs({ { 0.35, 1.8, el.Core, 0.1 }, { 0.5, 3.2, el.Primary, 0.25 } }) do
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, w[2] / 2, 0)
			a0.Parent = root
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -w[2] / 2, 0)
			a1.Parent = root
			local tr = Instance.new("Trail")
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Lifetime = w[1]
			tr.LightEmission = 1
			tr.FaceCamera = true
			tr.Color = if i == 1 then Common.seq(el.Core, el.Secondary) else Common.seq(el.Secondary, el.Primary, SOOT)
			tr.Transparency = Common.nseq({ { 0, w[4] }, { 1, 1 } })
			tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
			tr.Parent = root
			table.insert(trails, tr)
			table.insert(live, a0)
			table.insert(live, a1)
		end
	end
	local head: MeshPart? = nil
	local headTpl: Vector3? = nil
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		for _, tr in ipairs(trails) do
			tr.Enabled = false
		end
		task.delay(1.3, function()
			for _, e in ipairs(emitters) do
				e:Destroy()
			end
			for _, tr in ipairs(trails) do
				tr:Destroy()
			end
			for _, p in ipairs(live) do
				p:Destroy()
			end
		end)
		glow.Transparency = 1
		if edge then
			edge:Destroy()
		end
		if head then
			head:Destroy()
		end
		Kit.popLight(warnLight, true)
	end
	leaps[key(data)] = stop
	local nextStreak = 0
	Kit.every(function(dt, t)
		if done then
			return false
		end
		if t > time + 0.8 then
			stop()
			return false
		end
		local k = math.clamp(t / time, 0, 1)
		glow.Transparency = 0.85 - 0.4 * k + 0.05 * math.sin(t * 30)
		if edge and edgeTpl then
			local rad = r * (1.5 - 0.5 * k)
			local s = rad / (edgeTpl.X / 2)
			edge.Size = Vector3.new(edgeTpl.X * s, edgeTpl.Y * 2, edgeTpl.Z * s)
			edge.CFrame = Mesh.up(point + normal * 0.1, normal, t)
			edge.Transparency = 0.55 - 0.4 * k
		end
		if root and root.Parent and k >= 0.45 then
			-- coming down: the fire round the body becomes a meteor head pointing at the ground
			if not head then
				head = Arcane.neon("PressureCone", el.Primary, 0.3)
				headTpl = head and head.Size
				Kit.starFlash(root.Position, el.Secondary, 6, 2, { pop = false })
			end
			if head and headTpl then
				local q = (k - 0.45) / 0.55
				local s = (2 + 2.2 * q) / (headTpl.X / 2)
				head.Size = headTpl * s
				head.Color = el.Primary:Lerp(el.Secondary, q * 0.6)
				head.CFrame = CFrame.new(root.Position - Vector3.new(0, 1 + head.Size.Y * 0.3, 0))
					* CFrame.Angles(math.pi, t * 6, 0)
				head.Transparency = 0.45 - 0.25 * q
			end
			nextStreak -= dt
			if nextStreak <= 0 and lod >= 0.5 then
				nextStreak = 0.05
				Kit.sparks(root.Position - Vector3.new(0, 2, 0), 3, {
					el = el,
					speed = { 18, 30 },
					dir = Vector3.yAxis,
					spread = 25,
					life = { 0.15, 0.25 },
					lod = lod,
				})
			end
		end
		return true
	end)
end

-- ===== the slam: a meteor strike and a burning crater =====

function FireLeapSlam.slam(data)
	local stop = leaps[key(data)]
	leaps[key(data)] = nil
	if stop then
		stop()
	end
	-- (Fire Mortar's landing is a molten meteor strike; it also draws the Crater option's burning crater)
	FireMortar.land({
		caster = data.caster,
		spell = data.spell,
		seq = data.seq,
		point = data.point,
		normal = data.normal,
		radius = data.radius,
		victims = data.victims,
	})
	Common.shake(0.5, 0.3, data.point, 45)
end

-- ===== bodies hit: the struck body flashes fire orange, sparks along the push =====

function FireLeapSlam.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireLeapSlam
