-- Shared pieces of the Light Epic looks (Epic batch 11, EPIC_BUILD_GUIDE). Light's effect Heal gives the CASTER a
-- small part of the damage dealt (StatusService), so it is not a status on the victim: Light twists copy the approved
-- Earth twin (no Crater). Light is the second priciest Element (owner 2026-12-12: cooler, bigger looks), so the kit
-- is built on the approved Heaven's Ray blast (Fx/LightSkyBeam): white-hot star, a column of light, white and gold
-- rings racing out, a flat flare of rays (Blender LightRays), a fountain of gold sparkles, the floor lit gold.
-- Same API as Fx/EarthEpic / WindEpic / WaterEpic / LightningEpic, so modules translate by renaming.
--   LightEpic.burst(at, normal, el, size, budget)   a burst of holy light (the Heaven's Ray blast, sized)
--   LightEpic.spikes(at, normal, fwd, n, scale, el, budget, hold)  a pillar of light from the sky on the spot,
--                                                   standing for `hold` s, a halo ring at its foot
--   LightEpic.row(data)                             SpellStep "spikes": pillars of light striking down in turn
--   LightEpic.shotMaker(el, size)                   a flying gold star for TechniqueFx.flyShots
--   LightEpic.onBody(model, time, el, size)         gold sparkles rising off a body, a gold glow; returns stop()
--   LightEpic.flash(victims, el) / LightEpic.hit(point, el, data)

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local LightEpic = {}

local WHITE = Color3.new(1, 1, 1)

local function ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 1, 0), Vector3.yAxis, 12)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end
LightEpic.ground = ground

-- a column of light from `at` along `normal`: white core in a gold glow; grows to `len`, stands `hold` s, thins out
local function column(at: Vector3, normal: Vector3, width: number, len: number, rise: number, hold: number, el)
	local base = CFrame.lookAt(at, at + normal) * CFrame.Angles(0, math.rad(90), 0)
	local col = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, width, width),
		CFrame = base,
		Color = WHITE,
	})
	local glow = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, width * 1.6, width * 1.6),
		CFrame = base,
		Color = el.Primary,
		Transparency = 0.35,
	})
	Kit.every(function(_dt, t)
		local fadeK = math.clamp((t - rise - hold) / 0.3, 0, 1)
		if fadeK >= 1 then
			col:Destroy()
			glow:Destroy()
			return false
		end
		local l = math.max(len * (1 - (1 - math.clamp(t / rise, 0, 1)) ^ 3), 0.5)
		local thin = 1 - fadeK
		col.Size = Vector3.new(l, width * thin + 0.05, width * thin + 0.05)
		col.CFrame = base * CFrame.new(l / 2, 0, 0)
		glow.Size = Vector3.new(l, width * 1.6 * thin + 0.1, width * 1.6 * thin + 0.1)
		glow.CFrame = base * CFrame.new(l / 2, 0, 0)
		col.Transparency = fadeK ^ 2
		glow.Transparency = 0.35 + 0.65 * fadeK
		return true
	end)
end
LightEpic.column = column

function LightEpic.burst(at: Vector3, normal: Vector3, el, size: number, budget)
	local r = 5 * size
	Kit.starFlash(at + normal * 1.5, el.Secondary, r * 1.4, 3)
	column(at, normal, r * 0.35, 20 + 30 * size, 0.2, 0, el)
	local flat = Mesh.up(at + normal * 0.2, normal)
	Arcane.ring(flat, 1, r * 1.05, 0.25, WHITE, { thick = 1.4 })
	task.delay(0.04, function()
		Arcane.ring(flat, 1.5, r * 1.2, 0.32, el.Primary, { thick = 2 })
	end)
	if Mesh.has("LightRays") then
		Mesh.play("LightRays", {
			cf = Mesh.up(at + normal * 0.3, normal, math.random() * 6.28),
			scale = r * 0.55,
			grow = 2.2,
			spin = Vector3.new(0, 1, 0),
			time = 0.35,
			hold = 0.08,
			color = WHITE,
			colorTo = el.Primary,
			alpha = { 0, 1 },
		})
	end
	Kit.flipBurst(
		at + normal,
		"EmberSpecks",
		math.floor((if budget and budget.lod >= 1 then 24 else 10) * math.min(size, 2)),
		Arcane.embers(el, {
			Speed = NumberRange.new(10 * size, 24 * size),
			SpreadAngle = Vector2.new(50, 50),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(0.7, 1.2),
		}),
		{ budget = budget }
	)
	Kit.sparks(
		at + normal,
		math.floor(16 * size),
		{ el = el, speed = { 20, 45 }, life = { 0.15, 0.35 }, budget = budget }
	)
	Kit.floorLight(at, el.Light or el.Secondary, r * 2.5, 3, 0.5, { budget = budget })
	if size >= 1.2 then
		Common.shake(0.25 * size, 0.3, at, 60)
	end
end

-- Where Earth punches up stone spikes, Light drops a pillar of light from the sky onto the spot.
function LightEpic.spikes(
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
	local w = math.max(1.2, 0.45 * n * scale)
	column(feet + nrm * 45, -nrm, w, 45, 0.12, hold or 1, el)
	Arcane.ring(Mesh.up(feet + nrm * 0.15, nrm), w * 0.6, w * 1.6, 0.4, el.Primary, { thick = 1.4 })
	Kit.starFlash(feet + nrm, el.Secondary, w * 2.5, 2, { pop = false })
	Kit.flipBurst(
		feet + nrm * 0.5,
		"EmberSpecks",
		if budget and budget.lod >= 1 then 10 else 4,
		Arcane.embers(el, {
			Speed = NumberRange.new(3, 9),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(0.8, 1.3),
		}),
		{ budget = budget }
	)
end

function LightEpic.row(data)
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
			column(feet + n * 35, -n, reach * 0.7, 35, 0.08, 0.15, el)
			LightEpic.burst(feet, n, el, reach / 5, budget)
		end)
	end
end

function LightEpic.shotMaker(el, size: number?)
	local r = size or 0.5
	return function(from: Vector3, _dir: Vector3, _i: number, _budget)
		local core = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r,
			CFrame = CFrame.new(from),
			Color = WHITE,
			Material = Enum.Material.Neon,
		})
		local glow = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 2.2,
			CFrame = core.CFrame,
			Color = el.Primary,
			Material = Enum.Material.Neon,
			Transparency = 0.55,
			Parent = core,
		})
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, r * 0.5, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -r * 0.5, 0)
		a1.Parent = core
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = Common.seq(WHITE, el.Primary)
		trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
		trail.Lifetime = 0.25
		trail.LightEmission = 1
		trail.FaceCamera = true
		trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		trail.Parent = core
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, _dt: number)
			core.CFrame = CFrame.lookAt(pos, pos + d)
			glow.CFrame = core.CFrame
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, b)
			core.Transparency = 1
			glow.Transparency = 1
			trail.Enabled = false
			Common.cleanup(core, 0.4)
			if outcome == "fizzle" then
				Kit.starFlash(pos, el.Secondary, 1.5, 2, { pop = false })
				return
			end
			Kit.starFlash(pos, el.Secondary, 3, 2)
			Arcane.ring(Mesh.up(pos + normal * 0.1, normal), 0.3, 2.5, 0.2, el.Primary, { thick = 1 })
			Kit.sparks(pos, 6, { el = el, budget = b })
			if body then
				Kit.hitOverlay(body, el.Primary, 0.3)
			end
		end
		return shot
	end
end

function LightEpic.onBody(model: Instance?, time: number, el, size: number?): () -> ()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return function() end
	end
	local s = size or 1
	local lod = Kit.budget.lod(root.Position, Kit.isMine(model))
	local att = Instance.new("Attachment")
	att.Parent = root
	local motes = Common.emitter(
		att,
		Arcane.embers(el, {
			Shape = Enum.ParticleEmitterShape.Sphere,
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 8, 0),
			Lifetime = NumberRange.new(0.5, 0.9),
			Rate = 30 * s * lod + 8,
		})
	)
	Kit.hitOverlay(model :: Model, el.Primary, math.min(time, 0.5))
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		motes.Enabled = false
		task.delay(1, function()
			att:Destroy()
		end)
	end
	task.delay(time, stop)
	return stop
end

function LightEpic.flash(victims: any, el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			Kit.hitOverlay(v, el.Primary, 0.35)
		end
	end
end

function LightEpic.hit(point: Vector3, el, data)
	if data and data.victim then
		Kit.hitOverlay(data.victim, el.Primary, 0.35)
	end
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return LightEpic
