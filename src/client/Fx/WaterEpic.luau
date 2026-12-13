-- Shared pieces of the Water Epic looks (Epic batch 8, EPIC_BUILD_GUIDE). Water's effect is Soaked (a status), so
-- like Frost its twists can leave ground that keeps giving it (Forms/Crater, TickEffect "Soaked"): here puddles.
-- Same shape as Fx/FrostEpic so each Water look mirrors its approved Frost version. Built from Fx/Water (the
-- approved water look: glossy water meshes, splash flipbooks, falling drops, puddles, foam rings).
--   WaterEpic.burst(at, normal, el, size, budget)  a splash: glint, water crown, spray, drops, foam ring, wet ground
--   WaterEpic.patch(at, el, c)                     a puddle for the Crater's life (c.Radius, c.Duration)
--   WaterEpic.row(data)                            SpellStep "spikes" (Forms/GlacierSpikes) as a row of water spouts
--   WaterEpic.trail(data)                          DashTrail: a line of puddles along the path
--   WaterEpic.shotMaker(el, size)                  a flying water drop for TechniqueFx.flyShots
--   WaterEpic.onBody(model, time, el, size)        water dripping and spraying off a body; returns stop()
--   WaterEpic.flash(victims, el) / WaterEpic.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)

local WaterEpic = {}

local function ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 1, 0), Vector3.yAxis, 12)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

function WaterEpic.burst(at: Vector3, normal: Vector3, el, size: number, budget)
	Water.glint(at + normal * 0.6, el, 4 * size)
	Water.crown(at, normal, 3.2 * size, el)
	Water.splash(at + normal * size, math.max(1, math.floor(3 * size + 0.5)), el, {
		Size = Common.nseq({ { 0, 3.5 * size }, { 1, 4.5 * size } }),
	}, budget)
	Water.drops(at + normal * 0.5, math.floor(14 * size), el, { Speed = NumberRange.new(10 * size, 22 * size) }, budget)
	Water.foamRing(at, normal, 1, 5 * size, 0.6, el)
	Water.wetGround(at, normal, 6 * size, 3, el)
end

function WaterEpic.patch(at: Vector3, el, c)
	local feet, n = ground(at)
	Water.puddle(feet, n, c.Radius * 2, el, c.Duration)
	Water.foamRing(feet, n, c.Radius * 0.3, c.Radius, 0.8, el, 0.3)
end

-- SpellStep "spikes": a row of water spouts bursting up one after another (Forms/GlacierSpikes sends the spots and
-- when each bursts; the server's hits line up with them).
function WaterEpic.row(data)
	local el = Common.element(data.spell)
	local spots: { Vector3 } = data.spots or {}
	local times: { number } = data.times or {}
	local reach: number = data.reach or 3
	if #spots == 0 then
		return
	end
	local budget = Kit.budget.new(spots[1], Kit.isMine(data.caster))
	for i, spot in ipairs(spots) do
		task.delay(times[i] or 0, function()
			local feet, n = ground(spot)
			Water.glint(feet + n, el, 3)
			Water.crown(feet, n, reach * 1.1, el, { tall = 2.2, rise = 1.6 })
			Water.splash(
				feet + n * reach,
				2,
				el,
				{ Size = Common.nseq({ { 0, reach * 1.4 }, { 1, reach * 1.8 } }) },
				budget
			)
			Water.drops(feet + n * reach * 1.5, 10, el, { Speed = NumberRange.new(14, 26) }, budget)
			Water.wetGround(feet, n, reach * 2.2, 2.5, el)
			Water.overlayNear(feet, reach, el, data.caster)
		end)
	end
end

-- DashTrail: puddles every few studs along the path for the trail's life.
function WaterEpic.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local time: number = data.time or 3
	local width: number = data.width or 4
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / (width * 0.9)))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		task.delay(i * 0.02, function()
			local feet, nrm = ground(p)
			Water.puddle(feet, nrm, width * 1.1, el, time)
		end)
	end
end

-- Same arguments as EarthEpic.spikes: where Earth punches up n stone spikes, Water bursts up a spout of water (sized
-- by n and scale) that keeps fountaining for `hold` seconds, then a puddle is left.
function WaterEpic.spikes(
	at: Vector3,
	_normal: Vector3,
	_fwd: Vector3,
	n: number,
	scale: number,
	el,
	budget,
	hold: number?
)
	local feet, nrm = ground(at)
	local r = 1 + 0.3 * n * scale
	local life = hold or 1.2
	Water.glint(feet + nrm, el, 3 * scale)
	Water.crown(feet, nrm, r * 1.6, el, { tall = 2.2, rise = 1.6 })
	Water.splash(feet + nrm * r, 2, el, { Size = Common.nseq({ { 0, r * 1.6 }, { 1, r * 2 } }) }, budget)
	Water.drops(feet + nrm * r, math.floor(8 + 2 * n), el, { Speed = NumberRange.new(14, 26) }, budget)
	Water.puddle(feet, nrm, r * 2.2, el, life + 1)
	if life < 0.8 then
		return
	end
	local holder =
		Common.part({ Size = Vector3.new(r, 0.2, r), Transparency = 1, CFrame = CFrame.new(feet + nrm * 0.2) })
	local lod = if budget then budget.lod else 1
	local fountain = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Shape = Enum.ParticleEmitterShape.Box,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.3,
		EmissionDirection = Enum.NormalId.Top,
		Size = Common.nseq({ { 0, 0.4 }, { 1, 0.25 } }),
		Speed = NumberRange.new(r * 5, r * 7),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = 50 * lod + 12,
	})
	task.delay(life, function()
		fountain.Enabled = false
		Common.cleanup(holder, 1)
	end)
end

function WaterEpic.shotMaker(el, size: number?)
	local r = size or 0.5
	local c = Water.colors(el)
	return function(from: Vector3, _dir: Vector3, _i: number, budget)
		local core = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 1.1,
			CFrame = CFrame.new(from),
			Color = c.foam,
			Material = Enum.Material.Neon,
			Transparency = 0.35,
		})
		local shell = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 1.8,
			CFrame = core.CFrame,
			Color = c.water,
			Material = Enum.Material.Glass,
			Transparency = 0.3,
			Parent = core,
		})
		local drip = Common.emitter(core, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, r * 0.5 }, { 1, r * 0.3 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -50, 0),
			Lifetime = NumberRange.new(0.3, 0.5),
			Rate = if budget.lod >= 0.5 then 20 else 8,
		})
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, _dt: number)
			core.CFrame = CFrame.lookAt(pos, pos + d)
			shell.CFrame = core.CFrame
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, b)
			drip.Enabled = false
			core.Transparency = 1
			shell.Transparency = 1
			Common.cleanup(core, 0.6)
			if outcome == "fizzle" then
				Water.drops(pos, 4, el, nil, b)
				return
			end
			Water.glint(pos, el, 2.5)
			Water.splash(pos + normal * 0.6, 1, el, { Size = Common.nseq({ { 0, 1.6 }, { 1, 2.2 } }) }, b)
			Water.drops(pos, 6, el, nil, b)
			if body then
				Water.overlay(body, el)
			end
		end
		return shot
	end
end

function WaterEpic.onBody(model: Instance?, time: number, el, size: number?): () -> ()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return function() end
	end
	local s = size or 1
	local att = Instance.new("Attachment")
	att.Parent = root
	local fx = {
		Common.emitter(att, { -- water running and dripping off
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 0.3 * s }, { 1, 0.2 * s } }),
			Speed = NumberRange.new(1, 4),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -60, 0),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 30 * s,
		}),
		Common.emitter(att, { -- a fine spray
			Texture = Common.Tex.Smoke,
			Color = ColorSequence.new(Water.colors(el).mist),
			LightEmission = 0.2,
			Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
			Size = Common.nseq({ { 0, 1.2 * s }, { 1, 2.6 * s } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 12 * s,
		}),
	}
	Water.overlay(model :: Model, el, time)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		task.delay(1.2, function()
			att:Destroy()
		end)
	end
	task.delay(time, stop)
	return stop
end

function WaterEpic.flash(victims: any, el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			Water.overlay(v, el)
		end
	end
end

function WaterEpic.hit(point: Vector3, el, data)
	Water.overlay(data and data.victim, el)
	Water.glint(point, el, 3)
end

WaterEpic.ground = ground

return WaterEpic
