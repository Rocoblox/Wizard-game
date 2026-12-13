-- Inferno Vortex look (Epic batch 2, Fire + Vortex = Fire + Hook + Orb; Source "RightHand", pose "Vortex"). "Throw a
-- whirling ball of fire that pulls everyone in, then leaves a pool of fire behind." Server: Forms/Vortex with the
-- option Crater (the pool where it ends). Effects: Burn + Pull. Shape word: WHIRL.
-- Charge: the Fireball charge (a fireball forming in the palm).
-- Fire (SpellStep "fire"): a molten fireball (Fire Mortar shell) wrapped in three spinning ribbons of fire (Blender
--   FireVortex) flies slowly, trailing flame and soot.
-- Hold (SpellStep "hold"): it swells; the fire ribbons spin faster and a twisting funnel of fire reaches down to the
--   ground under it; flames, embers and streaks are dragged in from the edge of its reach; the floor glows orange.
-- End (SpellStep "end"): it bursts in a fire blast and the pool of fire (Crater option) burns on where it hung.

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local Fireball = require(script.Parent.Fireball)
local FireMortar = require(script.Parent.FireMortar)
local Kit = require(script.Parent.Kit)

local FireVortex = {}
FireVortex.OwnSteps = true

local SOOT = Color3.fromRGB(30, 24, 22)
local FLY = 1.1 -- shell radius in flight

type Orb = {
	shell: any,
	whirl: { BasePart },
	funnel: BasePart?,
	holder: BasePart,
	fire: ParticleEmitter,
	smoke: ParticleEmitter,
	pos: Vector3,
	r: number,
	spin: number,
	floor: Vector3?,
	alive: boolean,
	held: boolean,
}
local orbs: { [string]: Orb } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function makeOrb(at: Vector3, el): Orb
	local whirl = {}
	for i = 1, 3 do
		local mesh = require(script.Parent.Mesh).clone("FireVortex", {
			Material = Enum.Material.Neon,
			Color = if i == 2 then el.Primary else el.Secondary,
			Transparency = 0.4,
		})
		if mesh then
			table.insert(whirl, mesh)
		end
	end
	local holder = Common.anchor(CFrame.new(at), 30)
	holder.Size = Vector3.one * 2
	return {
		shell = FireMortar.makeShell(at, el, FLY),
		whirl = whirl,
		holder = holder,
		fire = Common.emitter(
			holder,
			FR.flame({
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				Shape = Enum.ParticleEmitterShape.Sphere,
				Rate = 30,
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 2.2 }, { 1, 0.4 } }),
				Lifetime = NumberRange.new(0.25, 0.4),
				LightEmission = 0.6,
			})
		),
		smoke = Common.emitter(
			holder,
			FR.smoke(SOOT, {
				Rate = 10,
				Speed = NumberRange.new(1, 2),
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 1),
			})
		),
		pos = at,
		r = FLY,
		spin = 0,
		alive = true,
		held = false,
	}
end

local function place(o: Orb, dt: number, fast: number)
	o.spin += dt * fast
	o.shell.place(CFrame.new(o.pos) * CFrame.Angles(o.spin * 0.3, o.spin, 0), o.r)
	o.holder.CFrame = CFrame.new(o.pos)
	for i, m in ipairs(o.whirl) do
		local s = o.r * (1.25 + 0.15 * (i - 2))
		m.Size = Vector3.new(1.95 * s, 2.82 * s * 0.9, 1.96 * s)
		m.CFrame = CFrame.new(o.pos) * CFrame.Angles(0, o.spin * (2 + i) * (if i == 2 then -1 else 1), 0)
	end
	if o.funnel and o.floor then
		local h = math.max(o.pos.Y - o.floor.Y, 1)
		o.funnel.Size = Vector3.new(1.95 * o.r * 0.9, h, 1.96 * o.r * 0.9)
		o.funnel.CFrame = CFrame.new(o.floor + Vector3.new(0, h / 2, 0)) * CFrame.Angles(math.pi, -o.spin * 3, 0)
	end
end

local function kill(o: Orb)
	if not o.alive then
		return
	end
	o.alive = false
	o.shell.heart:Destroy()
	for _, m in ipairs(o.whirl) do
		Kit.fade(m, 0.15, { thin = "Y" })
	end
	if o.funnel then
		Kit.fade(o.funnel, 0.2, { thin = "XZ" })
	end
	o.fire.Enabled = false
	o.smoke.Enabled = false
	Common.cleanup(o.holder, 1.5)
end

FireVortex.charge = Fireball.charge

function FireVortex.fire(data)
	local el = Common.element(data.spell)
	local origin: Vector3 = data.origin
	local dir: Vector3 = data.dir
	local speed: number = math.max(data.speed or 35, 1)
	local dist: number = data.dist or 30
	Kit.starFlash(origin, el.Secondary, 4, 2)
	Common.sound("FlameCast", origin)
	Common.sound("OrbCast", origin)
	local old = orbs[key(data)]
	if old then
		kill(old)
	end
	local o = makeOrb(origin, el)
	orbs[key(data)] = o
	Kit.every(function(dt, t)
		if not o.alive or o.held then
			return false
		end
		if t > dist / speed + 1.5 then
			orbs[key(data)] = nil
			kill(o)
			return false
		end
		o.pos = origin + dir * math.min(speed * t, dist)
		place(o, dt, 4)
		return true
	end)
end

function FireVortex.hold(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local time: number = data.time or 2.5
	local radius: number = data.radius or 16
	local coreR: number = data.core or 3.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local o = orbs[key(data)]
	if not o or not o.alive then
		o = makeOrb(point, el)
		orbs[key(data)] = o
	end
	local orb = o :: Orb
	orb.held = true
	local from = orb.pos
	local feet = FR.ground(point, 20)
	orb.floor = feet
	orb.funnel = require(script.Parent.Mesh).clone("FireVortex", {
		Material = Enum.Material.Neon,
		Color = el.Primary,
		Transparency = 0.5,
	})
	orb.fire.Rate = 60 * lod + 15
	Kit.starFlash(point, el.Secondary, 6, 2)
	Common.sound("HookGrab", point)
	Common.sound("FlameCast", point)
	-- flames and streaks dragged in from the edge of its reach
	local shell = Common.part({ Size = Vector3.one * radius * 1.2, CFrame = CFrame.new(point), Transparency = 1 })
	local streaks = Common.emitter(shell, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 4 }, { 1, 2 } }),
		Color = ColorSequence.new(el.Secondary, el.Core),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.16 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.3 }, { 1, 0.1 } }),
		Speed = NumberRange.new(radius * 1.3, radius * 1.5),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.38, 0.42),
		Rate = math.floor(budget:take("particles", 50)),
	})
	streaks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	local disc = Common.part({
		Size = Vector3.new(radius * 1.6, 0.2, radius * 1.6),
		CFrame = CFrame.new(feet + Vector3.new(0, 0.4, 0)),
		Transparency = 1,
	})
	local floorFire = Common.emitter(
		disc,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Shape = Enum.ParticleEmitterShape.Disc,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(radius * 0.7, radius * 0.9),
			Size = Common.nseq({ { 0, 1.6 }, { 1, 0.4 } }),
			Lifetime = NumberRange.new(0.8, 1),
			Rate = 20 * lod + 4,
			LightEmission = 0.5,
		})
	)
	floorFire.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	Kit.floorLight(feet, el.Light, math.min(radius, 16), 1.6, time + 0.3, { budget = budget })
	local full = coreR * 0.8
	Kit.every(function(dt, t)
		if not orb.alive then
			streaks.Enabled = false
			floorFire.Enabled = false
			Common.cleanup(shell, 1)
			Common.cleanup(disc, 1.2)
			return false
		end
		if t > time + 1.5 then
			FireVortex["end"](data)
			return false
		end
		local k = math.clamp(t / 0.3, 0, 1)
		local e = 1 - (1 - k) ^ 3
		orb.r = FLY + (full - FLY) * e
		orb.pos = from:Lerp(point, e)
		place(orb, dt, 9)
		return true
	end)
end

FireVortex["end"] = function(data)
	local el, spell = Common.element(data.spell)
	local o = orbs[key(data)]
	orbs[key(data)] = nil
	local at: Vector3 = if o and o.alive then o.pos else data.point
	if o then
		kill(o)
	end
	if data.blocked then
		Kit.impact(at, { el = el, size = 0.5, sparks = 10, smoke = false, sound = "CastFizzle" })
		return
	end
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	Kit.impact(
		at,
		{ el = el, size = 1.2, sparks = 30, embers = 16, budget = budget, shake = 0.4, sound = "SlamImpact" }
	)
	local feet, n = FR.ground(at, 20)
	FireMortar.crater(feet, n, el, spell, budget)
end

function FireVortex.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireVortex
