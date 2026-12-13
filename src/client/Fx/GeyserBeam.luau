-- Geyser Beam look (Epic wave 2, Fire + Water + Beam: "straight beam held ~1.5 s, made of Geyser"; Launch, Burn).
-- Server: Forms/Beam.luau with option AfterBurst (new): when the beam ends, the boiling water pooled under where it
-- last struck boils for AfterBurst.Delay s, then bursts up as a geyser (Forms/AfterBurst.luau, SpellStep "dark" /
-- "burst"). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe
-- (Fx/GeyserKit.luau), its own shape: not a column, a roaring jet of boiling water blasted from between the palms
-- like a burst main, steaming as it goes, splashing where it lands and pooling there.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserBeam": both palms facing each other in front of the chest) a ball of boiling water forming
--            between the hands, drawn up off the floor, steam curling off, the heat glowing orange in it.
--   fire     frame one: a star and a burst of spray at the hands, the full-length jet at once. The jet is a white
--            core inside a bright water-blue rim and a wide soft halo (readable on the dark floor), with water
--            streaks racing along it, droplets falling off it, thin steam peeling off. Where it lands: splashes
--            thrown out every few frames, a pool of hot water spreading and boiling (bubbles, orange heat), a held
--            body flashes hot-water blue (once a second).
--   stop     the jet thins and is gone, a last spit of water at the hands. Then (the new behaviour) the pool boils
--            hard for AfterBurst.Delay s and bursts up as a geyser: a column of real water particles flying up and
--            raining back down, a crown and foam ring at its foot; bodies on it are launched.
--   hit      scalding water and steam off the body; it flashes hot-water blue.
--
-- Built on BeamRig (Fx/Beam.luau Own). Interface: charge (Charge.luau OWN), cast (Beam.luau Own), dark / burst
-- (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Ground = require(script.Parent.Ground)
local Water = require(script.Parent.Water)
local GK = require(script.Parent.GeyserKit)

local GeyserBeam = {}

local WHITE = Color3.new(1, 1, 1)

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

-- the point between both palms
local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.3)
	local l = FR.leftPalm(char, 0.3)
	if r and l then
		return (r + l) * 0.5
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge: a ball of boiling water between the palms =====

function GeyserBeam.charge(data, windUp: number)
	return GK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return between(ch, data.spell)
		end,
		r1 = 1.3,
		wet = 4,
	})
end

-- ===== the jet =====

function GeyserBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, jetAtt, endAtt, endLight, pool
	local emitters: { ParticleEmitter } = {}
	local nextSplash, nextPool = 0, 0
	local lastPool: Vector3? = nil
	local budget

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(e, e + n) })
			local a0 = Instance.new("Attachment")
			a0.Parent = startPart
			local a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			-- the white core, the bright water-blue rim, the wide soft halo (visible on the dark floor)
			for _, w in ipairs({
				{ 0.35, WHITE, 0, 1, nil },
				{ 1.1, el.Primary, 0.45, 0.8, nil },
				{ 3.6, el.Light, 0.78, 0.5, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.8, w[1] * 1.3 -- the jet widens a little as it goes
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			jetAtt = Instance.new("Attachment")
			jetAtt.Parent = startPart
			local len = (e - s).Magnitude
			-- water streaks racing along it (thin bright streaks: the water itself)
			table.insert(
				emitters,
				Common.emitter(
					jetAtt,
					GK.waterStreak(el, {
						Acceleration = Vector3.zero,
						Rate = 70 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(2, 2),
						Speed = NumberRange.new(90, 110),
						Thick = 0.22,
						Lifetime = NumberRange.new(math.clamp(len / 100, 0.08, 0.55)),
					})
				)
			)
			table.insert( -- spray rolling along the outside of the jet
				emitters,
				Common.emitter(
					jetAtt,
					Kit.flip("WaterSplash", {
						Color = Common.seq(el.Core, el.Secondary),
						LightEmission = 0.25,
						LightInfluence = 0.45,
						Rate = 26 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(4, 4),
						Speed = NumberRange.new(60, 75),
						Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
						Transparency = Common.nseq({ { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } }),
						Lifetime = NumberRange.new(math.clamp(len / 70, 0.1, 0.8)),
						Rotation = NumberRange.new(0, 360),
						RotSpeed = NumberRange.new(-60, 60),
					})
				)
			)
			table.insert( -- droplets falling off it
				emitters,
				Common.emitter(jetAtt, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.5,
					LightInfluence = 0.4,
					Rate = 40 * budget.lod,
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(6, 6),
					Speed = NumberRange.new(30, 60),
					Acceleration = Vector3.new(0, -GK.G, 0),
					Size = Common.nseq({ { 0, 0.2 }, { 1, 0.12 } }),
					Lifetime = NumberRange.new(0.4, 0.8),
				})
			)
			table.insert( -- thin steam peeling off the jet (see-through)
				emitters,
				Common.emitter(
					jetAtt,
					GK.steam(el, {
						Rate = 10 * math.max(budget.lod, 0.5),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(5, 5),
						Speed = NumberRange.new(25, 45),
						Drag = 2,
						Acceleration = Vector3.new(0, 4, 0),
						Size = Common.nseq({ { 0, 0.8 }, { 1, 3 } }),
						Lifetime = NumberRange.new(0.6, 0.9),
					})
				)
			)
			-- where it lands: the orange heat glowing in the splash, and the pool boiling (grows while held)
			table.insert(emitters, Common.emitter(endAtt, GK.heatGlow({ Rate = 14, Size = NumberSequence.new(3.5) })))
			pool = Common.emitter(endAtt, {
				Texture = Common.Tex.Specs,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 0.6,
				Rate = 0,
				Shape = Enum.ParticleEmitterShape.Disc,
				EmissionDirection = Enum.NormalId.Front,
				Size = Common.nseq({ { 0, 0.15 }, { 0.8, 0.35 }, { 1, 0 } }),
				Speed = NumberRange.new(1, 3),
				Lifetime = NumberRange.new(0.3, 0.5),
			})
			table.insert(emitters, pool)
			budget:take("emitters", #emitters)
			endLight = if budget:take("lights", 1) > 0 then Common.light(endPart, el.Light, 10, 1) else nil
			Kit.starFlash(s, el.Core, 4, 2)
			local _, sAtt = Common.anchor(CFrame.lookAt(s, e), 1.5)
			Water.drops(sAtt, Kit.budget.count(14, budget.lod), el, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(16, 30),
			})
			Kit.floorLight(s, el.Light, 9, 1.3, 0.4, { budget = budget })
			if hit then
				Kit.starFlash(e + n * 0.5, el.Core, 3, 2, { pop = false })
			end
			Common.sound("BeamFire", s)
			Common.sound("SplashCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local flick = 0.88 + math.random() * 0.24
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.8 * flick
				b.beam.Width1 = b.width * 1.3 * flick
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			pool.Rate = if hit then 12 + t * 30 else 0
			-- splashes thrown out along the surface where it lands
			nextSplash -= dt
			if hit and nextSplash <= 0 then
				nextSplash = 0.09
				Water.splash(e + n * 0.8, 1, el, {
					Size = NumberSequence.new(2.6 + math.random() * 1.2),
					Lifetime = NumberRange.new(0.3, 0.4),
					SpreadAngle = Vector2.new(30, 30),
				})
				local _, att = Common.anchor(GK.upFrame(e + n * 0.4, n), 1.5)
				Water.drops(att, Kit.budget.count(5, budget.lod), el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(60, 60),
					Speed = NumberRange.new(10, 20),
				})
			end
			-- a held body flashes hot-water blue (once a second: FR.overlay); on the ground the hot pool spreads
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, el.Primary)
			elseif hit then
				nextPool -= dt
				if nextPool <= 0 and (not lastPool or (e - lastPool).Magnitude > 2) then
					nextPool = 0.2
					lastPool = e
					Water.sheen(e, n, 3 + math.random(), 3.5, el)
					Water.wetGround(e, n, 3.5, 3.5, el)
				end
			end
			if t < 0.05 then
				Common.shake(0.15, 0.1, s, 30)
			end
		end,
		stop = function(s, _e, _n, fired)
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			for _, b in ipairs(beams) do
				Kit.fade(b.beam, 0.15)
			end
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 2)
			Common.cleanup(endPart, 2)
			-- a last spit of water at the hands
			Water.drops(s, Kit.budget.count(10, budget.lod), el, {
				SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(3, 8),
			})
			-- (the geyser comes from the server: dark / burst below)
		end,
	})
end

-- ===== the pool boils, then the geyser (Forms/AfterBurst.luau via Forms/Beam.luau, SpellStep) =====

local pending: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function floorOf(point: Vector3): (Vector3, Vector3)
	local look = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 8)
	if look then
		return look.position, look.normal
	end
	return FR.ground(point, 8)
end

function GeyserBeam.dark(data)
	local el = Common.element(data.spell)
	local floor, up = floorOf(data.point)
	local budget = Kit.budget.new(floor, Kit.isMine(data.caster))
	local delay: number = data.delay or 0.5
	local r: number = data.radius or 6
	local boil = GK.boil(floor, up, el, r, delay, budget)
	local light = Kit.floorLight(floor, el.Light, r * 1.6, 2, 0.6, { grow = delay, budget = budget })
	local p = { boil = boil, light = light }
	if data.caster then
		pending[data.caster] = p
	end
	task.delay(delay + 1, function() -- safety: the burst never came
		if data.caster and pending[data.caster] == p then
			pending[data.caster] = nil
			boil.stop()
			Kit.popLight(light, true)
		end
	end)
end

function GeyserBeam.burst(data)
	local el = Common.element(data.spell)
	local floor, up = floorOf(data.point)
	local r: number = data.radius or 6
	local mine = Kit.isMine(data.caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(floor, mine)
	local p = data.caster and pending[data.caster]
	if p then
		pending[data.caster] = nil
		p.boil.stop()
		Kit.popLight(p.light)
	end
	GK.column(floor, up, el, { height = 17, width = 3, time = 1, budget = budget, light = p == nil })
	Water.foamRing(floor, up, 1, r, 0.5, el, 0.15)
	Water.puddle(floor, up, r * 0.8, el, 3)
	Kit.groundMark("magma", floor, up, r * 0.7, {
		color = GK.HEAT.Primary,
		core = GK.HEAT.Core,
		dark = GK.WET,
		budget = budget,
		coolTime = 1.6,
	})
	Common.shake(if mine then 0.4 else 0.15, 0.25, floor, 40)
end

-- ===== a struck body =====

function GeyserBeam.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserBeam
