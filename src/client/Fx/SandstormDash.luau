-- Sandstorm Dash look (Epic pilot, Earth + Wind + Dash = a Dash made of Sandstorm, Wizard Combo Spells §6; Blind +
-- Knockback). Server: Forms/Dash.luau ("DashCast", "DashTrail"; option Carry -> Forms/WindCarry.luau). Look rules:
-- Phase C/E (Docs/VfxReference/KIT.md). Colours: Config Elements.Sandstorm (ochre sand, pale haze, dark dust). Reads
-- as Sandstorm (sand is the body of the spell, carried by particles; wind shows in thin ochre ribbons and pale
-- crescents; only short bright moments) but is its own spell (W-038): not a standing column of sand, but a sand
-- devil the caster rides, that swallows whoever it runs into.
--
-- In plain words, phase by phase:
--   charge   (pose "SandstormDash": a low sprinter's crouch, one hand trailing back) sand is torn off the ground
--            and whirls up round the legs: grit pulled in, ochre wind ribbons tightening (Sandstorm's charge).
--   kick-off a short warm star at the feet, a blast of sand and stones thrown back, a pale ring racing over the
--            floor, the ground cracked and combed.
--   flight   the caster is wrapped in a spinning sand devil: an ochre twister of sand round the body, ribbons of
--            wind coiling round it, a wall of churning sand dust rolling with it, grit spraying behind, the floor
--            combed with dust ripped up along the path.
--   victims  (BodyHit) a body it runs into flashes ochre and is swallowed by a little sand devil of its own that
--            whirls it up and round (the server carries it, WindCarry) and spits it out.
--   stop     a burst of sand rolling out to both sides, a fan of crescents, grit raining down; a short floor light.
--   trail    (DashTrail) a low sand haze hangs along the path for Trail.Time seconds, grit still blowing in it
--            (inside it you are Blinded), then it settles.
--
-- Interface: SandstormDash.charge(data, windUp) (Fx/Charge.luau OWN), cast(data) / trail(data) (Fx/Dash.luau
-- OWN_NAMES), SandstormDash.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Sandstorm = require(script.Parent.Sandstorm)
local Wind = require(script.Parent.Wind)

local SandstormDash = {}

local PLAIN = Enum.Material.SmoothPlastic

local function sandDust(el, props)
	local p = Kit.flip("DustBurst", {
		Color = Common.seq(el.Secondary, el.Primary),
		LightInfluence = 0,
		LightEmission = 0,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

local function grit(el, props)
	local p = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Primary, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.08 } }),
		Speed = NumberRange.new(14, 26),
		Drag = 1.5,
		Lifetime = NumberRange.new(0.4, 0.7),
		SpreadAngle = Vector2.new(180, 30),
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

-- a sand devil: two twister skins (ochre outer, pale inner) spinning round a moving point, with sand dust
-- churning in it. where(): the devil's foot (Vector3) or nil to end. height / width in studs.
local function devil(el, where: () -> Vector3?, time: number, height: number, width: number, lod: number)
	local name = if Mesh.has("TwisterFunnel") then "TwisterFunnel" else nil
	local skins = {}
	if name then
		for i, spec in ipairs({ { el.Primary, 0.55, 1, 9 }, { el.Secondary, 0.72, 0.7, -13 } }) do
			local p = Mesh.clone(name, { Material = PLAIN, Color = spec[1], Transparency = 1 })
			if p then
				local s = Vector3.new(width / 2.33 * spec[3], height / 3.83, width / 2.2 * spec[3])
				p.Size = p.Size * s
				Common.cleanup(p, time + 0.5)
				skins[i] = { part = p, a = spec[2], spin = spec[4], turn = math.random() * 6 }
			end
		end
	end
	local holder, att = Common.anchor(CFrame.new(), time + 2)
	holder.Size = Vector3.new(width * 0.7, height * 0.8, width * 0.7)
	local dust = Common.emitter(
		holder,
		sandDust(el, {
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Size = Common.nseq({ { 0, width * 0.35 }, { 1, width * 0.7 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 30),
			Lifetime = NumberRange.new(0.45, 0.7),
			Rate = 26 * math.max(lod, 0.4),
		})
	)
	local sand = Common.emitter(
		att,
		grit(el, {
			Rate = 40 * lod,
			Speed = NumberRange.new(10, 20),
			Acceleration = Vector3.new(0, -20, 0),
		})
	)
	local t0 = os.clock()
	Kit.every(function()
		local t = os.clock() - t0
		local foot = where()
		if t >= time or not foot then
			dust.Enabled = false
			sand.Enabled = false
			for _, s in pairs(skins) do
				Kit.fade(s.part, 0.25, { thin = "XZ" })
			end
			return false
		end
		holder.CFrame = CFrame.new(foot + Vector3.new(0, height * 0.45, 0))
		local fadeIn = math.min(t / 0.08, 1)
		local fadeOut = math.clamp((time - t) / 0.2, 0, 1)
		for _, s in pairs(skins) do
			s.turn += s.spin / 60
			s.part.CFrame = CFrame.new(foot + Vector3.new(0, height * 0.5, 0)) * CFrame.Angles(0, s.turn, 0)
			s.part.Transparency = 1 - (1 - s.a) * fadeIn * fadeOut
		end
		return true
	end)
end

-- ===== charge: Sandstorm's (sand whirling up round the feet) =====

function SandstormDash.charge(data, windUp: number)
	return Sandstorm.charge(data, windUp)
end

-- ===== the dash =====

function SandstormDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local lod = budget.lod
	local time = spell.DashTime

	-- kick-off: a short warm star, sand and stones blasted back, a pale ring racing over the floor
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Core, 3.5, 2, { pop = false, streak = false })
	Wind.ring(Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis, 0), 1.2, 7, 0.35, el.Secondary, 0.3, PLAIN)
	Mesh.play("ShockFront", {
		cf = Mesh.up(feet, Vector3.yAxis),
		scale = Vector3.new(0.8, 3, 0.8),
		grow = Vector3.new(4.5, 0.6, 4.5),
		time = 0.3,
		hold = 0,
		color = el.Secondary,
		material = PLAIN,
		alpha = { 0.55, 1 },
	})
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.6, 0), feet + Vector3.new(0, 0.9, 0) - dir), 3)
	Common.burst(
		backAtt,
		Kit.budget.count(10, lod),
		sandDust(el, {
			Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
			Speed = NumberRange.new(14, 26),
			Drag = 3,
			SpreadAngle = Vector2.new(55, 20),
			EmissionDirection = Enum.NormalId.Front,
			Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 1.1),
		})
	)
	Common.rocks(backAtt, 5, el.Dark, {
		Speed = NumberRange.new(14, 26),
		SpreadAngle = Vector2.new(40, 30),
		EmissionDirection = Enum.NormalId.Front,
	})
	if look then
		Ground.crack(look.position, look.normal, 3.5)
	end
	Common.sound("GustCast", root)
	Common.sound("DashCast", root)

	-- the flight: the caster rides a sand devil
	local ended = false
	devil(el, function()
		return if root.Parent and not ended then root.Position - Vector3.new(0, 2.8, 0) else nil
	end, time + 0.15, 7, 5.5, lod)
	for i = 0, 1 do
		local outer = i == 1
		local spin = 0
		Mesh.play("WindCoil", {
			follow = function(): CFrame?
				if not root.Parent then
					return nil
				end
				spin += if outer then -0.35 else 0.45
				return Mesh.up(root.Position + dir * (if outer then -0.6 else 0.3), Vector3.yAxis, spin)
			end,
			scale = if outer then Vector3.new(2.8, 2.4, 2.8) else Vector3.new(2.1, 2, 2.1),
			time = time + 0.18,
			hold = 0.6,
			color = if outer then el.Primary else el.Secondary,
			material = PLAIN,
			alpha = { if outer then 0.55 else 0.6, 1 },
		})
	end
	local center = Instance.new("Attachment")
	center.Parent = root
	local spray = Common.emitter(
		center,
		grit(el, {
			Rate = 70 * lod,
			Speed = NumberRange.new(8, 16),
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Back,
			Acceleration = Vector3.new(0, -14, 0),
		})
	)
	local wall = Common.emitter(
		center,
		sandDust(el, {
			Rate = 30 * math.max(lod, 0.4),
			Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(4, 8),
			SpreadAngle = Vector2.new(70, 30),
			EmissionDirection = Enum.NormalId.Back,
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	budget:take("emitters", 2)

	local t0 = os.clock()
	local nextDust = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			ended = true
			spray.Enabled = false
			wall.Enabled = false
			Common.cleanup(center, 1)
			SandstormDash.stop(data, root.Position, dir, el, budget)
			return
		end
		if t >= nextDust then -- the floor combed, dust ripped up along the path
			nextDust = t + 0.05
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Ground.scorch(g.position, g.normal, 2.2, 1.6, 0.75)
				Kit.sparks(g.position + Vector3.new(0, 0.3, 0), 2, {
					color = el.Primary,
					core = el.Secondary,
					dir = Vector3.yAxis - dir,
					spread = 40,
					speed = { 10, 20 },
					gravity = 40,
					size = 0.12,
					budget = budget,
				})
			end
		end
	end)
end

-- the stop: sand rolling out to both sides, a fan of crescents, grit raining down, a short floor light
function SandstormDash.stop(_data, at: Vector3, dir: Vector3, el, budget)
	local look = Ground.find(at, Vector3.yAxis, 6)
	local p = if look then look.position else at - Vector3.new(0, 3, 0)
	Kit.starFlash(at, el.Core, 4, 2, { pop = false, streak = false })
	local side = dir:Cross(Vector3.yAxis)
	for _, s in ipairs({ side, -side, dir }) do
		local _, att = Common.anchor(CFrame.lookAt(p + Vector3.new(0, 0.8, 0), p + Vector3.new(0, 1, 0) + s), 2.5)
		Common.burst(
			att,
			Kit.budget.count(5, budget.lod),
			sandDust(el, {
				Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
				Speed = NumberRange.new(10, 20),
				Drag = 3,
				SpreadAngle = Vector2.new(40, 15),
				EmissionDirection = Enum.NormalId.Front,
				Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 1),
			})
		)
	end
	Wind.crescentRing(p + Vector3.new(0, 1, 0), Vector3.yAxis, if budget.lod >= 0.5 then 4 else 2, 3.5, {
		el = el,
		color = el.Secondary,
		time = 0.28,
		sweep = 1.1,
		budget = budget,
		minor = true,
	})
	local _, att = Common.anchor(CFrame.new(at + Vector3.new(0, 1, 0)), 2)
	Common.burst(att, Kit.budget.count(18, budget.lod), grit(el, { Acceleration = Vector3.new(0, -30, 0) }))
	Kit.floorLight(p, el.Light, 10, 0.8, 0.4, { budget = budget })
	Common.sound("BodyLand", at)
end

-- ===== the sand trail (DashTrail): a low blinding haze along the path =====

function SandstormDash.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local time: number = data.time or 3
	local width: number = data.width or 6
	local along = b - a
	local len = along.Magnitude
	if len < 1 then
		return
	end
	local budget = Kit.budget.new(a:Lerp(b, 0.5), Kit.isMine(data.caster))
	local cf = CFrame.lookAt(a:Lerp(b, 0.5) + Vector3.new(0, 1.5, 0), b + Vector3.new(0, 1.5, 0))
	local holder = Common.part({ Size = Vector3.new(width, 2, len), CFrame = cf, Transparency = 1 })
	Common.cleanup(holder, time + 2)
	local haze = Common.emitter(
		holder,
		sandDust(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Size = Common.nseq({ { 0, 2.5 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.45 }, { 0.8, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 20),
			Acceleration = Vector3.new(0, 0.5, 0),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = len * 0.9 * math.max(budget.lod, 0.4),
		})
	)
	local blow = Common.emitter(
		holder,
		grit(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = len * 1.2 * budget.lod,
			Speed = NumberRange.new(3, 7),
			Acceleration = Vector3.new(0, -8, 0),
			Lifetime = NumberRange.new(0.6, 1),
		})
	)
	budget:take("emitters", 2)
	task.delay(time, function()
		haze.Enabled = false
		blow.Enabled = false
	end)
end

-- ===== a struck body: swallowed by a sand devil of its own =====

local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function SandstormDash.hit(point: Vector3, el, data)
	local victim: Model? = data and data.victim
	if not victim then
		return
	end
	local now = os.clock()
	if now - (lastHit[victim] or -10) < 1 then
		return
	end
	lastHit[victim] = now
	local spell = Common.Config.Spells.List[data.spell] or {}
	local carry = spell.Carry or { Time = 0.8 }
	local lod = Kit.budget.lod(point, Kit.isMine(nil, victim))
	Kit.hitOverlay(victim, el.Primary, 0.4)
	Kit.starFlash(point, el.Core, 2.5, 2, { pop = false, streak = false })
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Common.burst(att, Kit.budget.count(14, lod), grit(el))
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = point.Y - 3
	if root then -- (the server carries it limp: WindCarry; the devil only draws the wind round it)
		devil(el, function()
			if not root.Parent then
				return nil
			end
			return Vector3.new(root.Position.X, base, root.Position.Z)
		end, carry.Time or 0.8, (carry.Rise or 6) + 5, 5, lod)
	end
end

return SandstormDash
