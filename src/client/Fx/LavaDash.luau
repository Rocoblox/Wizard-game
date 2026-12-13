-- Lava Dash look (Epic wave 1, Earth + Fire + Dash: "zip forward, hitting anyone in the path, made of Lava"; Strong
-- Burn). Server: Forms/Dash.luau with Trail { Kind = "Lava", Effect = "StrongBurn" } (the path is left as a river of
-- lava for Trail.Time s that burns whoever stands in it; "DashTrail" -> LavaDash.trail). Lava's palette and pieces
-- (Fx/Lava.luau, Fx/LavaWall.luau, shared Fx/MoltenKit.luau), its own shape: Blaze Dash leaves a line of flame;
-- Lava Dash is the caster bursting out of the ground in a surge of molten rock that ploughs forward with them.
--
-- In plain words, phase by phase:
--   charge   (pose "LavaDash": a low sprinter's crouch, one hand touching the ground) the ground under the feet
--            splits in magma cracks and bubbles, heat smoke and embers rise round the legs, molten drops spit up;
--            a red floor light grows.
--   kick-off a hard star at the feet, the ground bursts: a crown of lava and fire blasted back, molten chunks and
--            crust plates thrown, a magma crack torn forward.
--   dash     the caster rides a low surge of molten rock: fire rolling off the legs, a bow wave of molten drops
--            sprayed forward and to the sides, dark smoke and embers torn off behind, magma scars burnt into the
--            ground every few frames.
--   stop     a molten splash where they stop, sparks and a ring.
--   trail    (the server's Trail) the path cools into a river of lava under drifting crust for Trail.Time s,
--            bubbling and smoking, then crusts black and sinks.
--   hit      a splash of molten drops on the body; it flashes molten orange (once a second).
--
-- Interface: charge (Fx/Charge.luau OWN), cast / trail (Fx/Dash.luau Own), hit (BodyHit).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MoltenKit)

local LavaDash = {}

local WHITE_FIRE = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100))

-- ===== charge: the ground splits under the feet =====

function LavaDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char, nil))
	local feet, normal = FR.ground(root.Position, 8)
	local t0 = os.clock()
	local done = false
	Kit.groundMark("magma", feet + normal, normal, 4.5, { el = el, coolTime = windUp + 1.4 })
	local pad =
		Common.part({ Size = Vector3.new(3.5, 0.3, 3.5), CFrame = CFrame.new(feet + normal * 0.3), Transparency = 1 })
	Common.cleanup(pad, windUp + 2)
	local seep = Common.emitter(
		pad,
		FR.smoke(el.Dark, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(2, 3.5),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local embers = Common.emitter(
		pad,
		FR.embers(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 18 * lod,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(3, 7),
			Lifetime = NumberRange.new(0.6, 1),
		})
	)
	local spit = Common.emitter(
		pad,
		MK.drops(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 20 * lod,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(6, 12),
		})
	)
	local light = Kit.floorLight(feet, el.Light, 10, 1.6, 0.35, { grow = windUp })
	Common.sound("PillarWarn", feet)
	task.spawn(function()
		while not done and os.clock() - t0 < windUp do
			local a = math.random() * math.pi * 2
			local d = 0.8 + math.random() * 1.4
			MK.bubble(feet + Vector3.new(math.cos(a) * d, 0.2, math.sin(a) * d), 0.35 + math.random() * 0.25, el, lod)
			task.wait(0.08 + math.random() * 0.05)
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		seep.Enabled = false
		embers.Enabled = false
		spit.Enabled = false
		if cancelled then
			Kit.popLight(light, true)
			Common.sound("CastFizzle", feet)
		end
	end
	return handle
end

-- ===== the dash =====

function LavaDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local feet, normal = FR.ground(root.Position, 6)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local time: number = spell.DashTime

	-- kick-off: the ground bursts behind the caster
	Kit.starFlash(feet + normal * 0.8, el.Secondary, 5, 2)
	Mesh.energy("SplashCrown", {
		cf = Mesh.up(feet, normal, math.random() * 6),
		scale = Vector3.new(1.6, 1.3, 1.6),
		grow = Vector3.new(1.5, 1.2, 1.5),
		time = 0.4,
		hold = 0.25,
		alpha = { 0, 1 },
		dark = el.Dark,
	}, el)
	local _, backAtt = Common.anchor(CFrame.lookAt(feet + normal * 0.6, feet + normal * 1.2 - dir), 2)
	Kit.flipBurst(backAtt, "FireBurstHD", 5, {
		Color = WHITE_FIRE,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(40, 25),
		Speed = NumberRange.new(10, 18),
		Drag = 5,
		Size = Common.nseq({ { 0, 2 }, { 0.4, 3.5 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.35, 0.5),
		LightEmission = 0.5,
	}, { budget = budget })
	MK.chunks(feet + normal, (normal - dir).Unit, 5, 22, el, budget)
	Earth.crackRun(
		feet,
		dir,
		math.min(spell.Distance or 28, 30),
		el,
		{ width = 0.22, time = time, cool = 1.6, life = 3 }
	)
	Common.sound("DashCast", root)
	Common.sound("FlameCast", root)
	Common.shake(0.2, 0.15, feet, 30)

	-- the surge: emitters riding at the caster's feet for the whole dash
	local rider =
		Common.part({ Size = Vector3.new(2.4, 0.6, 2.4), Transparency = 1, CFrame = CFrame.lookAt(feet, feet + dir) })
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			rider,
			FR.flame({
				Shape = Enum.ParticleEmitterShape.Box,
				Color = Common.seq(el.Secondary, el.Primary),
				Rate = 70,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(20, 20),
				Speed = NumberRange.new(2, 5),
				Acceleration = Vector3.new(0, 6, 0),
				Size = Common.nseq({ { 0, 1.6 }, { 0.5, 2.6 }, { 1, 0.4 } }),
				Lifetime = NumberRange.new(0.2, 0.35),
				LightEmission = 0.45,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			rider,
			MK.drops(el, { -- the bow wave: molten drops sprayed forward and to the sides
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 90 * math.max(budget.lod, 0.4),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(60, 35),
				Speed = NumberRange.new(14, 26),
				Size = Common.nseq({ { 0, 0.35 }, { 1, 0.16 } }),
			})
		)
	)
	if budget.lod > 0.3 then
		table.insert(
			list,
			Common.emitter(
				rider,
				FR.smoke(el.Dark, {
					Shape = Enum.ParticleEmitterShape.Box,
					Rate = 26,
					Speed = NumberRange.new(0.5, 2),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, 1.6 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			)
		)
	end
	table.insert(
		list,
		Common.emitter(
			rider,
			FR.embers(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 30 * budget.lod,
				Speed = NumberRange.new(2, 6),
				Lifetime = NumberRange.new(0.5, 0.9),
			})
		)
	)
	local light = if budget:take("lights", 1) > 0 then Common.light(rider, el.Light, 12, 1.6) else nil
	Common.cleanup(rider, time + 2)

	local t0 = os.clock()
	local nextScar = 0
	local stopped = false
	Kit.every(function(dt)
		local age = os.clock() - t0
		if not root.Parent or age > time + 0.12 then
			if not stopped then
				stopped = true
				for _, e in ipairs(list) do
					e.Enabled = false
				end
				if light then
					Kit.fade(light, 0.4)
				end
				if root.Parent then -- a molten splash where they stop
					local g, gn = FR.ground(root.Position, 6)
					MK.splash(g, gn, 0.9, el, budget)
				end
			end
			return false
		end
		local g, gn = FR.ground(root.Position, 6)
		rider.CFrame = CFrame.lookAt(g + gn * 0.4, g + gn * 0.4 + dir)
		nextScar -= dt
		if nextScar <= 0 then -- magma scars burnt into the ground behind
			nextScar = 0.06
			Kit.groundMark("magma", g + gn, gn, 3, { el = el, budget = budget, coolTime = 1.5 })
		end
		return true
	end)
end

-- ===== DashTrail: the river of lava left on the path (server Dash Trail, Kind "Lava") =====

function LavaDash.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local budget = Kit.budget.new(a:Lerp(b, 0.5), Kit.isMine(data.caster))
	MK.strip(a, b, data.width or 4.5, data.time or 3, 0.15, el, budget)
end

-- ===== a struck body =====

function LavaDash.hit(point: Vector3, el, data)
	MK.hit(point, el, data, 1.2)
end

return LavaDash
