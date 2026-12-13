-- Firestorm Dash look (Epic wave 1, Fire + Wind + Dash = a Dash made of Firestorm, Wizard Combo Spells §6; Knockback
-- + Burn). Server: Forms/Dash.luau ("DashCast", "DashTrail" Kind "Fire": the burning strip; option Carry ->
-- Forms/WindCarry.luau: a body it hits is swept up into the fire wind). Colours: Config Elements.Firestorm; shared
-- family pieces in Fx/FirestormKit.luau. Reads as Firestorm but is its own spell (W-038): not a ring or a wall, the
-- caster rides a spinning column of fire wind across the floor and leaves a burning strip behind.
--
-- In plain words, phase by phase:
--   charge   (pose "FirestormDash": a low lunge, both arms swung back) ash and small flames whirl up round the legs
--            from a scorched spot at the feet, a warm floor light growing.
--   kick-off a short orange star at the feet, a cone of flame and ash blasted back, a pale ring racing over the
--            floor, scorched ground.
--   flight   the caster is wrapped in a spinning column of fire wind (real flame corkscrewing up round it, ash smoke
--            spiralling up its outside, a thin flame ribbon; no mesh cage), flames streaming back off it, embers and ash sprayed behind, the floor scorched along the path.
--   victims  (BodyHit) a body it runs into flashes deep orange and is swallowed by a fire whirl of its own (flames
--            licking up the body) that lifts it, whirls it round (the server carries it, WindCarry) and throws it out.
--   stop     the column blows apart: a small skirt of flame and ash rolls out round the feet, crescents of wind.
--   trail    (DashTrail) a strip of burning ground along the path for Trail.Time seconds: low flames dancing on
--            glowing magma cracks, ash and heat smoke blown off it (standing in it burns), then it cools to dark.
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), cast(data) / trail(data) (Fx/Dash.luau OWN_NAMES),
-- hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FirestormKit)

local FirestormDash = {}

-- ===== charge: ash and flames whirling up round the legs =====

function FirestormDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, n = FR.ground(root.Position, 8)
	local w = FK.whirl(el, {
		where = function()
			return if root.Parent then root.Position - Vector3.new(0, 2.9, 0) else nil
		end,
		time = windUp + 0.3,
		height = 4,
		width = 3.4,
		grow = windUp,
		lod = lod,
		alpha = 0.7,
		flames = 0.7,
	})
	Ground.scorch(feet, n, 3, windUp + 1.5, 0.45)
	local light = Kit.floorLight(feet, el.Light, 10, 1.6, 0.35, { grow = windUp })
	Common.sound("CastCharge", root)
	Common.sound("GustCast", root)
	local done = false
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			w.stop(not cancelled)
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", root.Position)
			end
		end,
	}
end

-- ===== the dash =====

function FirestormDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local time = spell.DashTime or 0.32

	-- kick-off: a short orange star, flame and ash blasted back, a pale ring over the floor
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Primary, 4, 2, { core = el.Core, pop = false })
	Wind.ring(Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis, 0), 1.2, 7, 0.35, el.Secondary, 0.3)
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1.1, 0) - dir), 3)
	Kit.flipBurst(backAtt, "FireBurstHD", 6, {
		Color = Common.seq(el.Secondary, el.Primary),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(45, 20),
		Speed = NumberRange.new(14, 24),
		Drag = 4,
		Size = Common.nseq({ { 0, 1.8 }, { 1, 4 } }),
		Lifetime = NumberRange.new(0.3, 0.45),
	}, { budget = budget })
	Common.burst(
		backAtt,
		Kit.budget.count(6, lod),
		FK.ash({
			Size = Common.nseq({ { 0, 2 }, { 1, 5.5 } }),
			Speed = NumberRange.new(12, 22),
			Drag = 3,
			SpreadAngle = Vector2.new(50, 20),
			EmissionDirection = Enum.NormalId.Front,
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 1),
		})
	)
	if look then
		Ground.scorch(look.position, look.normal, 4, 2.5, 0.35)
	end
	Common.sound("DashCast", root)
	Common.sound("GustCast", root)
	Common.sound("FlameCast", root)

	-- the flight: riding a column of fire wind (see-through: the caster stays visible)
	local ended = false
	local col = FK.whirl(el, {
		where = function()
			return if root.Parent and not ended then root.Position - Vector3.new(0, 2.9, 0) else nil
		end,
		time = time + 0.2,
		height = 8,
		width = 5.5,
		grow = 0.08,
		lod = lod,
		alpha = 0.68,
		spin = 15,
		flames = 1.2,
	})
	local center = Instance.new("Attachment")
	center.Parent = root
	local stream = Common.emitter(
		center,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 60 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(35, 35),
			Speed = NumberRange.new(6, 12),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 2.4 }, { 1, 0.6 } }),
			Lifetime = NumberRange.new(0.25, 0.4),
			LightEmission = 0.45,
		})
	)
	local ash = Common.emitter(
		center,
		FK.ash({
			Rate = 22 * math.max(lod, 0.4),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(60, 30),
			Speed = NumberRange.new(4, 9),
			Size = Common.nseq({ { 0, 2.5 }, { 1, 5.5 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	local embers = Common.emitter(
		center,
		FR.embers(el, {
			Rate = 40 * lod,
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(60, 60),
			Speed = NumberRange.new(8, 16),
			Drag = 2,
			Lifetime = NumberRange.new(0.4, 0.7),
		})
	)
	budget:take("emitters", 3)
	local t0 = os.clock()
	local nextScorch = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			ended = true
			stream.Enabled = false
			ash.Enabled = false
			embers.Enabled = false
			Common.cleanup(center, 1)
			col.flare()
			FirestormDash.stop(root.Position, dir, el, budget)
			return
		end
		if t >= nextScorch then -- the floor scorched along the path
			nextScorch = t + 0.05
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Ground.scorch(g.position, g.normal, 2.6, 1.8, 0.6)
			end
		end
	end)
end

-- the stop: the column blows apart round the feet
function FirestormDash.stop(at: Vector3, _dir: Vector3, el, budget)
	local look = Ground.find(at, Vector3.yAxis, 6)
	local p = if look then look.position else at - Vector3.new(0, 3, 0)
	local n = if look then look.normal else Vector3.yAxis
	FK.blowOut(p, n, 5, el, budget, { time = 0.22, star = 4, crescents = 3, sound = false })
	Common.sound("BodyLand", at)
end

-- ===== the burning strip (DashTrail) =====

function FirestormDash.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local time: number = data.time or 3
	local width: number = data.width or 5
	local along = b - a
	local len = along.Magnitude
	if len < 1 then
		return
	end
	local budget = Kit.budget.new(a:Lerp(b, 0.5), Kit.isMine(data.caster))
	local cf = CFrame.lookAt(a:Lerp(b, 0.5) + Vector3.new(0, 0.5, 0), b + Vector3.new(0, 0.5, 0))
	local holder = Common.part({ Size = Vector3.new(width * 0.8, 0.4, len), CFrame = cf, Transparency = 1 })
	Common.cleanup(holder, time + 2)
	local flames = Common.emitter(
		holder,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = len * 1.6 * math.max(budget.lod, 0.4),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 1.8 }, { 1, 0.4 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.5),
			LightEmission = 0.45,
		})
	)
	local smoke = Common.emitter(
		holder,
		FK.ash({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = len * 0.4 * math.max(budget.lod, 0.4),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(30, 30),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 2, 0),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
		})
	)
	local embers = Common.emitter(
		holder,
		FR.embers(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = len * 0.8 * budget.lod,
			Speed = NumberRange.new(2, 5),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(0.6, 1),
		})
	)
	budget:take("emitters", 3)
	-- glowing magma cracks along the strip, cooling to dark at the end
	local marks = math.clamp(math.floor(len / 5), 2, 7)
	for i = 1, marks do
		local p = a:Lerp(b, (i - 0.5) / marks)
		Kit.groundMark("magma", p, Vector3.yAxis, width * 0.9, { el = el, budget = budget, coolTime = time })
	end
	Kit.floorLight(a:Lerp(b, 0.5), el.Light, math.min(len * 0.6, 18), 1.2, time, { budget = budget })
	Common.sound("FlameCast", a:Lerp(b, 0.5))
	task.delay(time, function()
		flames.Enabled = false
		smoke.Enabled = false
		embers.Enabled = false
	end)
end

-- ===== a struck body: swallowed by a fire whirl of its own =====

local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function FirestormDash.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
	local victim: Model? = data and data.victim
	if not victim or not data.down then
		return -- (a body that can't be knocked down isn't carried: it only gets the shove)
	end
	local now = os.clock()
	if now - (lastHit[victim] or -10) < 1 then
		return
	end
	lastHit[victim] = now
	local spell = Common.Config.Spells.List[data.spell] or {}
	local carry = spell.Carry or { Time = 0.8, Rise = 6 }
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local base = point.Y - 3
	FK.whirl(el, {
		where = function()
			if not root.Parent then
				return nil
			end
			return Vector3.new(root.Position.X, base, root.Position.Z)
		end,
		time = carry.Time or 0.8,
		height = (carry.Rise or 6) + 5,
		width = 4.5,
		lod = Kit.budget.lod(point, Kit.isMine(nil, victim)),
		alpha = 0.66,
		grow = 0.15,
		body = victim, -- flames licking up the body as it is carried
	})
end

return FirestormDash
