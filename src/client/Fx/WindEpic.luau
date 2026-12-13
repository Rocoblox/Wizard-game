-- Shared pieces of the Wind Epic looks (Epic batch 9, EPIC_BUILD_GUIDE). Wind's effect Knockback shapes the hit
-- (StatusService.shapeHit: pushes 60% harder), it is not a status, so like Earth's Launch it can't ride a Crater.
-- Same shape as Fx/EarthEpic so each Wind look mirrors its approved Earth version; built from Fx/Wind (the
-- approved wind look: pale crescents, thin rings racing out, wind ribbons, leaves, dust, ground streaks).
--   WindEpic.burst(at, normal, el, size, budget)              a gust: white peak, ring racing out, crescents, dust, leaves
--   WindEpic.spikes(at, normal, fwd, n, scale, el, budget, hold)  a whirlwind standing on the spot for `hold` s
--   WindEpic.whirl(at, radius, height, time, el, budget)      the whirlwind itself; returns stop()
--   WindEpic.row(data)                                        SpellStep "spikes" (Forms/GlacierSpikes): a row of gusts
--   WindEpic.shotMaker(el, size)                              a flying wind blade for TechniqueFx.flyShots
--   WindEpic.onBody(model, time, el, size)                    wind ribbons whirling round a body + dust; returns stop()
--   WindEpic.flash(victims, el) / WindEpic.hit(point, el, data)

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Wind = require(script.Parent.Wind)

local WindEpic = {}

local function ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.new(0, 1, 0), Vector3.yAxis, 12)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end
WindEpic.ground = ground

-- a CFrame at pos lying flat on the surface with this normal (for Wind.ring)
local function flat(pos: Vector3, normal: Vector3): CFrame
	local side = normal:Cross(Vector3.zAxis)
	if side.Magnitude < 0.1 then
		side = normal:Cross(Vector3.xAxis)
	end
	return CFrame.fromMatrix(pos, side.Unit, normal)
end

function WindEpic.burst(at: Vector3, normal: Vector3, el, size: number, budget)
	local flatCf = flat(at + normal * 0.4, normal)
	Wind.peak(at + normal * 1.5, 3 * size, 2, budget)
	Wind.ring(flatCf, 1, 9 * size, 0.35, el.Secondary, 0.15)
	Wind.ring(flatCf * CFrame.new(0, 1.2 * size, 0), 0.6, 6 * size, 0.3, Wind.AIR, 0.35)
	Wind.crescentRing(at + normal * 1.2 * size, normal, 3, 3 * size, { size = 6 * size, time = 0.35, budget = budget })
	Wind.dust(at + normal * 0.5, math.floor(4 * size + 1), Wind.dustColor(at), {
		Size = Common.nseq({ { 0, 2 * size }, { 1, 6 * size } }),
		Speed = NumberRange.new(12 * size, 20 * size),
		SpreadAngle = Vector2.new(80, 10),
	}, { budget = budget })
	for _ = 1, 2 do
		local a = math.random() * math.pi * 2
		Wind.leaves(at + normal, Vector3.new(math.cos(a), 0, math.sin(a)) * 18 * size, 3, { up = 10, budget = budget })
	end
	Wind.streaks(at, Vector3.new(1, 0, 0.3), math.floor(5 * size), 4 * size, { spread = 3 * size, budget = budget })
end

-- A whirlwind of wind ribbons spinning on a spot, with dust drawn round its foot. Returns stop().
function WindEpic.whirl(at: Vector3, radius: number, height: number, time: number, _el, budget)
	local feet = ground(at)
	local lod = if budget then budget.lod else 1
	local v = Wind.vortex({ n = if lod >= 0.5 then 5 else 3, color = Wind.AIR, life = time + 1 })
	local holder =
		Common.part({ Size = Vector3.new(radius * 2, 0.2, radius * 2), Transparency = 1, CFrame = CFrame.new(feet) })
	local dust = Common.emitter(holder, {
		Texture = Common.Tex.Smoke,
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Color = ColorSequence.new(Wind.dustColor(feet)),
		LightInfluence = 0,
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
		Speed = NumberRange.new(1, 3),
		Lifetime = NumberRange.new(0.5, 0.8),
		Acceleration = Vector3.new(0, 6, 0),
		RotSpeed = NumberRange.new(-180, 180),
		Rate = 14 * lod + 4,
	})
	local done = false
	local t0 = os.clock()
	local function stop()
		done = true
	end
	Wind.animate(function()
		local t = os.clock() - t0
		local fade = if done then 1 else math.clamp((t - time + 0.3) / 0.3, 0, 1)
		local grow = math.clamp(t / 0.2, 0, 1)
		v.update(feet + Vector3.new(0, height * 0.5, 0), radius * grow, 9, height * grow, fade)
		if done or t > time then
			v.stop()
			dust.Enabled = false
			Common.cleanup(holder, 1)
			return false
		end
		return true
	end)
	return stop
end

-- Same arguments as EarthEpic.spikes: where Earth punches up n stone spikes, Wind leaves a whirlwind (sized by n
-- and scale) standing for `hold` seconds.
function WindEpic.spikes(
	at: Vector3,
	normal: Vector3,
	_fwd: Vector3,
	n: number,
	scale: number,
	el,
	budget,
	hold: number?
)
	local r = 1.2 + 0.35 * n * scale
	WindEpic.whirl(at, r, r * 2.2, hold or 1.2, el, budget)
	Wind.ring(flat(at + normal * 0.3, normal), 0.5, r * 2, 0.3, Wind.AIR, 0.3)
end

function WindEpic.row(data)
	local el = Common.element(data.spell)
	local spots: { Vector3 } = data.spots or {}
	local times: { number } = data.times or {}
	local reach: number = data.reach or 3
	if #spots == 0 then
		return
	end
	local budget = Kit.budget.new(spots[1], Kit.isMine(data.caster))
	local dir: Vector3 = if typeof(data.dir) == "Vector3" then data.dir else Vector3.zAxis
	for i, spot in ipairs(spots) do
		task.delay(times[i] or 0, function()
			local feet = ground(spot)
			WindEpic.whirl(feet, reach * 0.8, reach * 2.4, 0.6, el, budget)
			Wind.peak(feet + Vector3.new(0, 1.5, 0), 2.5, 2, budget)
			Wind.dust(feet + Vector3.new(0, 0.5, 0), 2, Wind.dustColor(feet), nil, { budget = budget })
			Wind.leaves(feet, Wind.flat(dir) * 14, 2, { up = 14, budget = budget })
			for _, v in ipairs(Wind.victims(feet, reach + 1, data.caster)) do
				Wind.hitBody(v, dir, budget)
			end
		end)
	end
end

function WindEpic.shotMaker(_el, size: number?)
	local r = size or 0.5
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local core = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r * 0.8,
			CFrame = CFrame.new(from),
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.Neon,
			Transparency = 0.2,
		})
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, r * 0.6, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -r * 0.6, 0)
		a1.Parent = core
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = Common.seq(Color3.new(1, 1, 1), Wind.AIR)
		trail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
		trail.Lifetime = 0.25
		trail.LightEmission = 0.6
		trail.FaceCamera = true
		trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		trail.Parent = core
		local last = 0
		local shot = {}
		function shot.place(_self, pos: Vector3, d: Vector3, _dt: number)
			core.CFrame = CFrame.lookAt(pos, pos + d)
			if os.clock() - last > 0.12 and budget.lod >= 0.5 then
				last = os.clock()
				Wind.crescent(CFrame.lookAt(pos, pos + d), {
					size = r * 6,
					time = 0.18,
					sweep = 0.6,
					drift = d * 10,
					dark = false,
					minor = true,
					budget = budget,
				})
			end
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, b)
			core.Transparency = 1
			trail.Enabled = false
			Common.cleanup(core, 0.4)
			if outcome == "fizzle" then
				return
			end
			Wind.peak(pos, 2, 2, b)
			Wind.ring(flat(pos + normal * 0.2, normal), 0.4, 3.5, 0.22, Wind.AIR, 0.25)
			if body then
				Wind.hitBody(body, dir, b)
			end
		end
		return shot
	end
end

-- Wind ribbons whirling round a body, dust thrown off it. Returns stop().
function WindEpic.onBody(model: Instance?, time: number, _el, size: number?): () -> ()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return function() end
	end
	local s = size or 1
	local lod = Kit.budget.lod(root.Position, Kit.isMine(model))
	local v = Wind.vortex({ n = if lod >= 0.5 then 4 else 2, color = Wind.AIR, life = time + 1 })
	local att = Instance.new("Attachment")
	att.Parent = root
	local dust = Common.emitter(att, {
		Texture = Common.Tex.Smoke,
		Color = ColorSequence.new(Wind.DUST),
		LightInfluence = 0,
		Transparency = Common.nseq({ { 0, 0.65 }, { 1, 1 } }),
		Size = Common.nseq({ { 0, 1 * s }, { 1, 2.6 * s } }),
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.35, 0.6),
		Rate = 14 * s * lod + 4,
	})
	local done = false
	local t0 = os.clock()
	local function stop()
		done = true
	end
	Wind.animate(function()
		local t = os.clock() - t0
		if done or t > time or not root.Parent then
			v.stop()
			dust.Enabled = false
			task.delay(0.8, function()
				att:Destroy()
			end)
			return false
		end
		v.update(root.Position, 2.4 * s, 12, 4 * s, 0)
		return true
	end)
	return stop
end

function WindEpic.flash(victims: any, _el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			Wind.hitBody(v, nil, nil)
		end
	end
end

function WindEpic.hit(point: Vector3, _el, data)
	if data and data.victim then
		Wind.hitBody(data.victim, data.dir, nil)
	end
	Wind.peak(point, 2, 2)
end

return WindEpic
