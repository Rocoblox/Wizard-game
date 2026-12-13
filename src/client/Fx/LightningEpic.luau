-- Shared pieces of the Lightning Epic looks (Epic batch 10, EPIC_BUILD_GUIDE). Lightning's effect Shock is a status
-- with an immunity window (no stun-lock, owner rule), so its twists never leave ground that keeps shocking: the
-- configs copy the approved Earth twin (no Crater). Same API as Fx/EarthEpic / WindEpic / WaterEpic, built from
-- Fx/Shock (the approved lightning look: white-hot cores, blue-white current, gold force, jagged rings, scorch).
--   LightningEpic.burst(at, normal, el, size, budget)   a strike: spark, forks out over the ground, shock ring, scorch
--   LightningEpic.spikes(at, normal, fwd, n, scale, el, budget, hold)  a bolt from the sky onto the spot, then the
--                                                       ground crackles with arcs for `hold` seconds
--   LightningEpic.row(data)                             SpellStep "spikes": a row of bolts striking down in turn
--   LightningEpic.shotMaker(el, size)                   a flying spark ball for TechniqueFx.flyShots
--   LightningEpic.onBody(model, time, el, size)         current crawling over a body; returns stop()
--   LightningEpic.flash(victims, el) / LightningEpic.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)

local LightningEpic = {}

local function ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 1, 0), Vector3.yAxis, 12)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end
LightningEpic.ground = ground

local function flatDir(normal: Vector3): Vector3
	local a = math.random() * math.pi * 2
	local side = normal:Cross(Vector3.zAxis)
	if side.Magnitude < 0.1 then
		side = normal:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local fwd = side:Cross(normal).Unit
	return side * math.cos(a) + fwd * math.sin(a)
end

function LightningEpic.burst(at: Vector3, normal: Vector3, el, size: number, budget)
	Shock.spark(at + normal * 1.2 * size, 5 * size, 3)
	Shock.splash(at + normal * 0.8, 4 * size, budget, if budget and budget.lod < 0.5 then 1 else 2)
	Shock.ring(at + normal * 0.2, normal, 1, 7 * size, 0.3)
	local forks = if budget and budget.lod < 0.5 then 3 else 5
	for _ = 1, forks do
		local d = flatDir(normal)
		Shock.bolt(at + normal * 0.3, at + normal * 0.3 + d * (3 + math.random() * 3) * size, 0.25 * size, 0.18, true)
	end
	Shock.burn(at, normal, 4 * size, el)
	if size >= 1.2 then
		Common.shake(0.2 * size, 0.25, at, 60)
	end
end

-- Where Earth punches up stone spikes, Lightning strikes a bolt down onto the spot; the ground then crackles with
-- small arcs for `hold` seconds.
function LightningEpic.spikes(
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
	local s = math.max(0.6, 0.25 * n * scale)
	Shock.chain(feet + Vector3.new((math.random() - 0.5) * 6, 40, (math.random() - 0.5) * 6), feet, 0.5 * s, 0.22)
	LightningEpic.burst(feet, nrm, el, s, budget)
	local life = hold or 1
	if life < 0.8 or (budget and budget.lod < 0.5) then
		return
	end
	local t0 = os.clock()
	local nextArc = 0
	Shock.animate(function()
		local t = os.clock() - t0
		if t > life then
			return false
		end
		if t >= nextArc then
			nextArc = t + 0.12 + math.random() * 0.1
			local d = flatDir(nrm)
			local r = 1.5 * s + math.random() * 2 * s
			Shock.bolt(feet + nrm * 0.25, feet + nrm * 0.25 + d * r, 0.15 * s, 0.1, true)
		end
		return true
	end)
end

function LightningEpic.row(data)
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
			Shock.chain(feet + Vector3.new(0, 30, 0), feet, 0.4, 0.18)
			LightningEpic.burst(feet, n, el, reach / 3.5, budget)
			for _, v in ipairs(Shock.near(feet, reach + 1, data.caster)) do
				Shock.hit(v.model, el)
			end
		end)
	end
end

function LightningEpic.shotMaker(el, size: number?)
	local r = size or 0.5
	return function(from: Vector3, _dir: Vector3, _i: number, budget)
		local core = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r,
			CFrame = CFrame.new(from),
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.Neon,
		})
		local glow = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 2,
			CFrame = core.CFrame,
			Color = Shock.ARC,
			Material = Enum.Material.Neon,
			Transparency = 0.6,
			Parent = core,
		})
		local last = 0
		local prev = from
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, _dt: number)
			core.CFrame = CFrame.lookAt(pos, pos + d)
			glow.CFrame = core.CFrame
			if os.clock() - last > 0.06 and budget.lod >= 0.5 then
				last = os.clock()
				Shock.bolt(prev, pos, r * 0.5, 0.08)
				prev = pos
			end
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, _b)
			core.Transparency = 1
			glow.Transparency = 1
			Common.cleanup(core, 0.3)
			if outcome == "fizzle" then
				Shock.spark(pos, 1.2, 2)
				return
			end
			Shock.spark(pos, 2.4, 2)
			Shock.ring(pos + normal * 0.1, normal, 0.4, 3, 0.18)
			if body then
				Shock.hit(body, el)
			end
		end
		return shot
	end
end

function LightningEpic.onBody(model: Instance?, time: number, el, size: number?): () -> ()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return function() end
	end
	local s = size or 1
	local done = false
	local t0 = os.clock()
	local nextArc = 0
	Shock.animate(function()
		local t = os.clock() - t0
		if done or t > time or not root.Parent then
			return false
		end
		if t >= nextArc then
			nextArc = t + 0.08
			local p = root.Position
			local a = p + Shock.randomUnit() * 1.2 * s
			Shock.bolt(a, a + Shock.randomUnit() * 2.2 * s, 0.12 * s, 0.07)
		end
		return true
	end)
	Shock.hit(model :: Model, el, { time = math.min(time, 0.6) })
	return function()
		done = true
	end
end

function LightningEpic.flash(victims: any, el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			Shock.hit(v, el)
		end
	end
end

function LightningEpic.hit(point: Vector3, el, data)
	if data and data.victim then
		Shock.hit(data.victim, el)
	end
	Shock.spark(point, 2, 2)
end

return LightningEpic
