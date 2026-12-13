-- Lava Slam look (Epic wave 1, Earth + Fire + Slam: "ground pound around you, made of Lava"; Strong Burn).
-- Server: Forms/Slam.luau with option Crater (the blow cracks the ground and a lava pool wells up round the caster
-- for Crater.Duration s; walking in it re-lights Strong Burn, Forms/Crater.luau). Lava's palette and pieces
-- (Fx/Lava.luau, Fx/LavaWall.luau, shared Fx/MoltenKit.luau), its own shape: Lava throws a pool far away; Lava Slam
-- splits the ground under the caster's own fists and the lava bursts up through the cracks in a ring.
--
-- In plain words, phase by phase:
--   charge   (pose "LavaSlam": both fists raised high, the body rising onto the toes, then a deep crouch driving
--            both fists down) both fists glow and drip molten rock, a rune marks the blast's edge, magma cracks
--            creep out from under the feet, the ground bubbles and smokes, embers rise; a red floor light grows.
--   impact   a hard star on the ground, a short world-only dim (0.12 s), molten cracks racing out to the edge;
--            along them lava bursts up in a ring of crowns, each as the shock reaches it, with fire rolling outward,
--            molten chunks and black crust plates flung up, streak sparks, a thin ring racing to the edge, dust;
--            each body flashes molten orange as the shock reaches it.
--   pool     (the server's Crater) lava wells up out of the cracks round the caster's feet into a pool for
--            Crater.Duration s (irregular crust plates of every size rising out of the melt, uneven molten gaps
--            and hotter patches, bubbles, smoke; not the LavaPool mesh, whose cells read as a honeycomb up close),
--            then cools to black and sinks.
--   hit      a splash of molten drops on the body; it flashes molten orange (once a second).
--
-- Interface: LavaSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the
-- same charge), LavaSlam.impact(data) (Fx/Slam.luau Own), LavaSlam.hit(point, el, data) (BodyHit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MoltenKit)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local LavaSlam = {}

local RACE = 0.3 -- seconds the shock takes to reach the edge (the server hits everyone at once; this only paces the look)
local WHITE_FIRE = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100))

local active: { [Model]: any } = {}

-- ===== charge =====

function LavaSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.55
	-- Slam.charge and Charge.luau both ask for it: draw it once
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	if old then
		old.stop(false)
	end
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local feet, normal = FR.ground(root.Position, 8)
	local radius: number = spell.Radius or 17
	local t0 = os.clock()

	-- the edge of the blast, and magma cracks creeping out under the feet
	Kit.groundMark("rune", feet, normal, radius * 2, { el = el, life = wu + 0.3 })
	Kit.groundMark("magma", feet + normal, normal, 6, { el = el, coolTime = wu + 1.5, budget = budget })
	-- both fists glow and drip molten rock
	local fists: { ParticleEmitter } = {}
	for _, name in ipairs({ "RightHand", "LeftHand" }) do
		local hand = char:FindFirstChild(name)
		if hand and hand:IsA("BasePart") then
			local a = Instance.new("Attachment")
			a.Parent = hand
			Common.cleanup(a, wu + 1)
			table.insert(fists, Common.emitter(a, MK.drops(el, { Rate = 22 * math.max(budget.lod, 0.5) })))
			table.insert(
				fists,
				Common.emitter(
					a,
					FR.flame({
						Color = Common.seq(el.Secondary, el.Primary),
						Rate = 16,
						EmissionDirection = Enum.NormalId.Top,
						SpreadAngle = Vector2.new(30, 30),
						Speed = NumberRange.new(1, 2.5),
						Acceleration = Vector3.new(0, 5, 0),
						Size = Common.nseq({ { 0, 0.8 }, { 1, 0.2 } }),
						Lifetime = NumberRange.new(0.2, 0.3),
						LightEmission = 0.4,
					})
				)
			)
		end
	end
	-- the ground round the feet bubbles and smokes, embers rise
	local pad =
		Common.part({ Size = Vector3.new(6, 0.3, 6), CFrame = CFrame.new(feet + normal * 0.3), Transparency = 1 })
	Common.cleanup(pad, wu + 2)
	local seep = Common.emitter(
		pad,
		FR.smoke(el.Dark, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = if budget.lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(12, 12),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 1),
		})
	)
	local rise = Common.emitter(
		pad,
		FR.embers(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 20 * budget.lod,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(3, 7),
			Lifetime = NumberRange.new(0.6, 1),
		})
	)
	local light = Kit.floorLight(feet, el.Light, 12, 1.8, 0.45, { budget = budget, grow = wu })
	Common.sound("SlamCharge", root)
	Common.sound("PillarWarn", feet)
	Common.shake(0.1, wu, feet, 25)

	local state = { t0 = t0 }
	local done = false
	task.spawn(function()
		while not done and os.clock() - t0 < wu do
			local a = math.random() * math.pi * 2
			local d = 1.5 + math.random() * 2.5
			MK.bubble(
				feet + Vector3.new(math.cos(a) * d, 0.2, math.sin(a) * d),
				0.4 + math.random() * 0.3,
				el,
				budget.lod
			)
			task.wait(0.09 + math.random() * 0.06)
		end
	end)

	function state.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == state then
			active[char] = nil
		end
		seep.Enabled = false
		rise.Enabled = false
		for _, e in ipairs(fists) do
			e.Enabled = false
		end
		if cancelled then
			Kit.popLight(light, true)
			Common.sound("CastFizzle", feet)
		else
			Kit.popLight(light)
		end
	end
	task.delay(wu + 1, function() -- safety: the slam's impact normally ends it
		state.stop(false)
	end)
	active[char] = state
	return state
end

-- ===== impact: the ground splits and lava bursts up in a ring =====

function LavaSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local caster: Model? = data.caster
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius or 17
	local budget = Kit.budget.new(center, Kit.isMine(caster))
	if caster and active[caster] then
		active[caster].stop(false)
	end

	-- f0: the blow: a hard star on the ground, a short world-only dim, molten cracks racing out
	Kit.starFlash(center + normal * 1.2, el.Secondary, 10, 3)
	Kit.stage({ from = center, hold = 0.12, worldOnly = true, world = 0.22, tint = el.Light })
	Kit.groundMark("magma", center + normal, normal, 7, { el = el, coolTime = 2.5, budget = budget })
	Earth.cracksOut(center, r, if budget.lod >= 0.5 then 8 else 5, el, RACE, { width = 0.24, cool = 1.8, life = 3 })
	Mesh.play("RingThin", {
		cf = Mesh.up(center + normal * 0.3, normal),
		scale = Vector3.new(2, 4, 2),
		grow = Vector3.new(r * 0.95, 0.15, r * 0.95),
		time = RACE,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	local _, att = Common.anchor(CFrame.lookAt(center + normal * 0.8, center + normal * 2), 3)
	Kit.flipBurst(att, "FireBurstHD", 8, {
		Color = WHITE_FIRE,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(80, 80),
		Speed = NumberRange.new(r * 0.8, r * 1.2),
		Drag = 6,
		Acceleration = Vector3.new(0, 4, 0),
		Size = Common.nseq({ { 0, 2.5 }, { 0.4, 4.5 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
		LightEmission = 0.5,
	}, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("WallBreak", center)
	Common.shake(0.55, 0.35, center, 60)
	task.delay(0.04, function()
		Earth.dustRoll(center, normal, r * 0.9, { budget = budget, jets = 10 })
		MK.chunks(center + normal, normal, 6, 26, el, budget)
	end)

	-- bodies flash molten orange as the shock reaches them
	for _, body in ipairs(Targets.all()) do
		local br = body ~= caster and Targets.root(body)
		if br then
			local o = br.Position - center
			local flat = Vector3.new(o.X, 0, o.Z).Magnitude
			if flat <= r + 1.5 and o.Y > -3 and o.Y < 10 then
				task.delay(RACE * flat / r, function()
					FR.overlay(body, el.Primary, 0.45)
				end)
			end
		end
	end

	-- the ring of lava bursting up out of the cracks, each crown as the shock reaches it
	local crowns = if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 6 else 4
	local turn = math.random() * math.pi * 2
	for i = 1, crowns do
		local a = turn + i / crowns * math.pi * 2
		local dist = r * (0.5 + math.random() * 0.15)
		task.delay(RACE * dist / r, function()
			local p, pn = FR.ground(center + Vector3.new(math.cos(a), 0, math.sin(a)) * dist + normal * 2, 6)
			Mesh.energy("SplashCrown", {
				cf = Mesh.up(p, pn, math.random() * 6),
				scale = Vector3.new(1.4, 1.6, 1.4),
				grow = Vector3.new(1.4, 1.4, 1.4),
				time = 0.4,
				hold = 0.25,
				alpha = { 0, 1 },
				dark = el.Dark,
			}, el)
			Kit.starFlash(p + pn, el.Secondary, 3, 2, { pop = false, streak = false })
			local _, ca = Common.anchor(CFrame.lookAt(p + pn * 0.5, p + pn * 2), 1.5)
			Common.burst(
				ca,
				Kit.budget.count(8, budget.lod),
				MK.drops(el, {
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(30, 30),
					Speed = NumberRange.new(14, 24),
				})
			)
		end)
	end
	-- +60 ms: streak sparks thrown out all round
	task.delay(0.06, function()
		Kit.sparks(center + normal, 36, {
			el = el,
			dir = normal,
			spread = 80,
			speed = { 30, 60 },
			life = { 0.25, 0.5 },
			gravity = 80,
			size = 0.26,
			budget = budget,
		})
	end)

	-- the pool wells up round the feet (the server's Crater)
	local c = spell.Crater
	if c and data.grounded ~= false then
		task.delay(0.15, function()
			MK.pool(center, normal, c.Radius, c.Duration, el, budget, { grow = 0.4, plates = true })
		end)
	end
end

-- ===== a struck body =====

function LavaSlam.hit(point: Vector3, el, data)
	MK.hit(point, el, data, 1.2)
end

return LavaSlam
