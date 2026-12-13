-- Frostbite Dash look (Epic wave 3, Frost + Shadow + Dash = a Dash made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Dash.luau ("DashCast") + Forms/FrostbiteMist.luau option Mist, Shape "strip" (SpellStep
-- "mist" = the path from start to end stays a strip of the Rare's cold mist; "bite" = it bites whoever stays in it,
-- harder the longer they stay). Colours: Config Elements.Frostbite; family pieces in Fx/FrostbiteKit.luau. Its own
-- shape (W-038): the caster slips through the air as a cold shadow wrapped in dark mist, and the mist stays behind.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteDash": a low lean forward, both arms swept back, head down) dark mist seeps out round the
--            feet, frost creeping over the floor, a cold floor light growing.
--   kick-off a cold star at the feet, a sheet of dark mist blasted back, a thin pale ring over the floor.
--   flight   the caster is wrapped in see-through navy mist streaming back off the whole body (the caster stays
--            visible), pale frost wisps and glints peeling off, frost left on the floor along the way.
--   stop     the mist falls off the body in a low cold puff, frost needles crack up at the feet.
--   strip    (Mist "strip") the path stays a strip of low dark mist for Mist.Duration s: a pale frost rim along its
--            edges, glints, wisps, frost needles crusting up along it more and more; whoever stays in it is bitten
--            (needles crust on them, more each bite). Then it drains away and the needles pop one by one.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), cast(data) (Fx/Dash.luau OWN_NAMES), mist / bite (SpellStep),
-- hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteDash = {}

-- ===== charge: dark mist seeping out round the feet =====

function FrostbiteDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local look = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	Frost.frostSheet(feet, if look then look.normal else Vector3.yAxis, 4, windUp + 1.2, el)
	local legs = Common.part({
		Size = Vector3.new(2.6, 0.6, 2.6),
		CFrame = CFrame.new(feet + Vector3.new(0, 0.4, 0)),
		Transparency = 1,
	})
	Common.cleanup(legs, windUp + 2)
	local seep = Common.emitter(
		legs,
		FK.mist(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 4,
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -0.5, 0),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 2.6 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local glint = Common.emitter(legs, FK.glints(el, { Shape = Enum.ParticleEmitterShape.Box, Rate = 8 * lod }))
	local light = Kit.floorLight(feet, el.Light, 10, 1.5, 0.35, { grow = windUp })
	Common.sound("CastCharge", root)
	Common.sound("CloudCast", root)
	local done = false
	Kit.every(function(_dt, t)
		if done or not root.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		legs.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.6, 0))
		seep.Rate = (4 + 20 * k) * math.max(lod, 0.4)
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			seep.Enabled = false
			glint.Enabled = false
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", root.Position)
			end
		end,
	}
end

-- ===== the dash =====

function FrostbiteDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local lod = budget.lod
	local time = spell.DashTime or 0.3

	-- kick-off: a cold star, a sheet of dark mist blasted back, a thin pale ring over the floor
	FK.star(feet + Vector3.new(0, 0.8, 0), el, 4, { pop = false })
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis),
		scale = Vector3.new(0.6, 3, 0.6),
		grow = Vector3.new(4, 0.2, 4),
		time = 0.3,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.2, 1 },
		dark = el.Dark,
	})
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1.1, 0) - dir), 3)
	Kit.flipBurst(
		backAtt,
		"SmokeRoll",
		5,
		FK.mist(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(45, 15),
			Speed = NumberRange.new(12, 20),
			Drag = 4,
			Size = Common.nseq({ { 0, 1.8 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.4, 0.55),
		}),
		{ budget = budget }
	)
	Frost.frostSheet(feet, if look then look.normal else Vector3.yAxis, 4, 2.5, el)
	Common.sound("DashCast", root)
	Common.sound("CloudCast", root)

	-- the flight: see-through navy mist streaming back off the whole body, pale wisps and glints peeling off
	local torso = (char:FindFirstChild("UpperTorso") or root) :: BasePart
	local wrap = Common.part({ Size = Vector3.new(2, 4.5, 1.4), CFrame = root.CFrame, Transparency = 1 })
	Common.cleanup(wrap, time + 2)
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			wrap,
			FK.mist(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 50 * math.max(lod, 0.5),
				Speed = NumberRange.new(0.5, 1.5),
				Size = Common.nseq({ { 0, 1.4 }, { 1, 2.8 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 0.7, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			wrap,
			FK.rim(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 30 * math.max(lod, 0.5),
				Speed = NumberRange.new(0.5, 1.5),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 1.8 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
			})
		)
	)
	table.insert(list, Common.emitter(wrap, FK.glints(el, { Shape = Enum.ParticleEmitterShape.Box, Rate = 40 * lod })))
	budget:take("emitters", #list)
	local t0 = os.clock()
	local nextFrost = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			FrostbiteDash.stop(root.Position, el, mine)
			return
		end
		wrap.CFrame = torso.CFrame * CFrame.new(0, -0.6, 0)
		if t >= nextFrost then
			nextFrost = t + 0.06
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Frost.frostSheet(g.position, g.normal, 2.6, 2.5, el)
			end
		end
	end)
end

-- the stop: the mist falls off the body in a low cold puff, needles crack up at the feet
function FrostbiteDash.stop(at: Vector3, el, mine: boolean)
	local look = Ground.find(at, Vector3.yAxis, 6)
	local p = if look then look.position else at - Vector3.new(0, 3, 0)
	local n = if look then look.normal else Vector3.yAxis
	local budget = Kit.budget.new(p, mine)
	FK.burst(p, n, el, budget, { size = 0.6, ring = false, chips = 1 })
	if budget.lod >= 0.5 then
		FK.needles(p, 3, el, { radius = 1.6, size = 0.8, normal = n, life = 1.2 })
	end
	Common.sound("BodyLand", at)
end

-- ===== the strip of mist left on the path (Forms/FrostbiteMist "strip", SpellStep) =====

function FrostbiteDash.mist(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.a, data.b
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	if flat.Magnitude < 1 then
		return
	end
	local mid = a:Lerp(b, 0.5)
	FK.cloud(el, {
		cf = CFrame.lookAt(mid, mid + flat),
		width = data.width or 5,
		length = flat.Magnitude + 2,
		height = data.height,
		duration = data.duration or 3.5,
		needles = 0.8,
		wisps = 5,
		mine = Kit.isMine(data.caster),
	})
end

FrostbiteDash.bite = FK.bite

function FrostbiteDash.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FrostbiteDash
