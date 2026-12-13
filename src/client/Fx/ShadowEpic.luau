-- Shared pieces of the Shadow Epic looks (Epic batch 12, EPIC_BUILD_GUIDE). Shadow's effect Blind is a status, so
-- like Water (Soaked) and Frost (Slow) its twists leave ground that keeps giving it (Forms/Crater, TickEffect
-- Blind): pools of darkness. Shadow is the priciest Element (owner 2026-12-12: coolest looks). Same API as
-- Fx/WaterEpic (+ spikes like EarthEpic), so the approved Water family translates by renaming. Built from Fx/Void
-- (the approved Shadow look: navy-violet void and smoke with a thin cold rim, torn VoidRift rings, void shards).
--   ShadowEpic.burst(at, normal, el, size, budget)   a burst of darkness: cold star, void burst, shards, torn rift
--   ShadowEpic.patch(at, el, c)                      a pool of darkness for the Crater's life (c.Radius, c.Duration)
--   ShadowEpic.spikes(at, normal, fwd, n, scale, el, budget, hold)  a column of darkness erupting from a torn rift
--   ShadowEpic.row(data)                             SpellStep "spikes": eruptions of darkness in turn
--   ShadowEpic.trail(data)                           DashTrail: a line of dark pools along the path
--   ShadowEpic.shotMaker(el, size)                   a flying void knot for TechniqueFx.flyShots
--   ShadowEpic.onBody(model, time, el, size)         dark wisps streaming off a body; returns stop()
--   ShadowEpic.flash(victims, el) / ShadowEpic.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Void = require(script.Parent.Void)

local ShadowEpic = {}

local function ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 1, 0), Vector3.yAxis, 12)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end
ShadowEpic.ground = ground

function ShadowEpic.burst(at: Vector3, normal: Vector3, el, size: number, budget)
	Void.burst(at + normal * 0.5, { size = size, budget = budget, normal = normal })
	Void.shards(at, normal, math.floor(4 * size + 0.5), { budget = budget })
	Void.rift(at, normal, 4 * size, { life = 0.8 })
	Void.stain(at, normal, 5 * size, 2.5)
	Void.overlayAround(at, 5 * size)
	if size >= 1.2 then
		Kit.stage({ from = at, hold = 0.1, worldOnly = true, tint = el.Primary, world = 0.35, desaturate = 0.2 })
		Common.shake(0.25 * size, 0.3, at, 60)
	end
end

-- a pool of darkness that keeps blinding (Crater): a torn rift slowly turning over a dark stain, smoke rolling off
function ShadowEpic.patch(at: Vector3, _el, c)
	local feet, n = ground(at)
	local life = c.Duration or 3
	Void.rift(feet, n, c.Radius * 1.6, { life = life })
	Void.stain(feet, n, c.Radius * 2.2, life + 0.5)
	local lod = Kit.budget.lod(feet, true)
	local holder = Common.part({
		Size = Vector3.new(c.Radius * 1.6, 0.2, c.Radius * 1.6),
		Transparency = 1,
		CFrame = CFrame.new(feet + n * 0.2),
	})
	local smoke = Common.emitter(
		holder,
		Void.smoke({
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = 10 * lod + 3,
			Speed = NumberRange.new(0.5, 2),
			Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
			Lifetime = NumberRange.new(0.8, 1.3),
		})
	)
	task.delay(life, function()
		smoke.Enabled = false
		Common.cleanup(holder, 1.5)
	end)
end

-- Where Earth punches up stone spikes, Shadow tears a rift open and a column of darkness erupts out of it.
function ShadowEpic.spikes(
	at: Vector3,
	_normal: Vector3,
	_fwd: Vector3,
	n: number,
	scale: number,
	_el,
	budget,
	hold: number?
)
	local feet, nrm = ground(at)
	local s = math.max(0.7, 0.3 * n * scale)
	local life = hold or 1
	Void.rift(feet, nrm, 3 * s, { life = life + 0.3 })
	Void.burst(feet + nrm * 1.5 * s, { size = s * 0.8, budget = budget, normal = nrm })
	Void.shards(feet, nrm, math.floor(2 + n), { budget = budget })
	local lod = if budget then budget.lod else 1
	local holder =
		Common.part({ Size = Vector3.new(s * 2, 0.2, s * 2), Transparency = 1, CFrame = CFrame.new(feet + nrm * 0.2) })
	local column = Common.emitter(
		holder,
		Void.smoke({
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Rate = 24 * lod + 6,
			Speed = NumberRange.new(8 * s, 14 * s),
			SpreadAngle = Vector2.new(6, 6),
			Drag = 1.5,
			Size = Common.nseq({ { 0, 1.6 * s }, { 1, 3.5 * s } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	task.delay(life, function()
		column.Enabled = false
		Common.cleanup(holder, 1.2)
	end)
end

function ShadowEpic.row(data)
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
			ShadowEpic.spikes(spot, Vector3.yAxis, Vector3.zAxis, 3, reach / 3, el, budget, 0.4)
			Void.overlayAround(spot, reach + 1, data.caster)
		end)
	end
end

function ShadowEpic.trail(data)
	local a: Vector3, b: Vector3 = data.from, data.to
	local time: number = data.time or 3
	local width: number = data.width or 4
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / (width * 1.2)))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		task.delay(i * 0.02, function()
			local feet, nrm = ground(p)
			Void.stain(feet, nrm, width * 1.3, time)
		end)
	end
end

function ShadowEpic.shotMaker(_el, size: number?)
	local r = size or 0.5
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local knot = Void.knot(from, r * 1.6, { lod = budget.lod })
		local shot = {}
		function shot.place(_self, pos: Vector3, _d: Vector3, _dt: number)
			knot:set(pos, r * 1.6)
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, b)
			knot:stop(outcome == "fizzle")
			if outcome == "fizzle" then
				return
			end
			Void.burst(pos, { size = 0.45, budget = b, normal = normal })
			if body then
				Void.overlay(body)
			end
		end
		local _ = dir
		return shot
	end
end

function ShadowEpic.onBody(model: Instance?, time: number, _el, size: number?): () -> ()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return function() end
	end
	local s = size or 1
	local lod = Kit.budget.lod(root.Position, Kit.isMine(model))
	local att = Instance.new("Attachment")
	att.Parent = root
	local wisps = Common.emitter(
		att,
		Void.smoke({
			Shape = Enum.ParticleEmitterShape.Sphere,
			Rate = 22 * s * lod + 6,
			Speed = NumberRange.new(1, 3),
			Size = Common.nseq({ { 0, 1.2 * s }, { 1, 2.8 * s } }),
			Lifetime = NumberRange.new(0.4, 0.7),
		})
	)
	Void.overlay(model :: Model)
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		wisps.Enabled = false
		task.delay(1, function()
			att:Destroy()
		end)
	end
	task.delay(time, stop)
	return stop
end

function ShadowEpic.flash(victims: any, _el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			Void.overlay(v)
		end
	end
end

function ShadowEpic.hit(point: Vector3, el, data)
	if data and data.victim then
		Void.overlay(data.victim)
	end
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return ShadowEpic
