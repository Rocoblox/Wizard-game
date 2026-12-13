-- Shared pieces of the Earth Epic looks (Epic batch 7, EPIC_BUILD_GUIDE). Earth's effect is Launch (every hit
-- throws the body up), so its twists are extra hits drawn as rock: bursts of stone, rows of stone spikes, rock
-- shots. Same shape as Fx/FrostEpic so each Earth look mirrors its approved Frost / Fire version.
--   EarthEpic.burst(at, normal, el, size, budget)  a star, real rocks flying and bouncing, dust rolling out, cracks
--   EarthEpic.spikes(at, normal, fwd, n, scale, el, budget, hold?)  stone spikes punching up round a spot, sinking
--                                                  back after `hold` s
--   EarthEpic.row(data)                            SpellStep "spikes" (Forms/GlacierSpikes): a row of stone spikes
--   EarthEpic.shotMaker(el, size)                  a tumbling rock for TechniqueFx.flyShots
--   EarthEpic.onBody(model, time, el, size)        dust and grit streaming off a body; returns stop()
--   EarthEpic.flash(victims, el) / EarthEpic.hit(point, el, data)

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local SpikeLine = require(script.Parent.SpikeLine)

local EarthEpic = {}

local SPIKE = 1.8 -- spike size multiplier (Showcase check 2026-12-13)

local function look(at: Vector3, normal: Vector3)
	return Ground.find(at, normal, 5)
		or { position = at, normal = normal, color = Earth.ROCK, material = Enum.Material.Slate }
end

function EarthEpic.burst(at: Vector3, normal: Vector3, el, size: number, budget)
	local g = look(at, normal)
	local p, n = g.position, g.normal
	Kit.starFlash(p + n * 0.5, el.Primary, 4 * size, 3)
	Earth.debris(p, n, math.floor(5 * size + 0.5), { look = g, budget = budget })
	Earth.dustRoll(p, n, 4.5 * size, { budget = budget })
	Earth.dustColumn(p, n, 1.4 * size, { count = math.floor(5 * size + 1), spread = 45, budget = budget })
	Earth.cracksOut(p, 3.5 * size, if budget.lod >= 1 then 6 else 3, el, 1.2)
	if size >= 1.2 then
		Common.shake(0.25 * size, 0.3, p, 60)
	end
end

-- Stone spikes punching up round a spot, leaning out from it, sinking back after `hold` s.
function EarthEpic.spikes(
	at: Vector3,
	normal: Vector3,
	fwd: Vector3,
	n: number,
	scale: number,
	el,
	budget,
	hold: number?
)
	local count = math.max(1, math.floor(n * math.max(budget.lod, 0.5) + 0.5))
	scale *= SPIKE -- the kit spikes are ~3 studs: at 1x they barely clear the ground
	local turn = math.random() * math.pi * 2
	for i = 1, count do
		local a = turn + i / count * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local g = look(at + out * (0.8 + math.random() * 0.8) * scale, normal)
		local s =
			SpikeLine.spike(g, if i == 1 then fwd else out, scale * (0.8 + math.random() * 0.5), i == 1 and n >= 4)
		if s then
			SpikeLine.erupt(s, el, budget, i, i == 1)
			Earth.sink(s.part, (hold or 1.2) + math.random() * 0.2, 0.5, s.h * 1.1)
		end
	end
end

-- SpellStep "spikes": the row Forms/GlacierSpikes.row sends (the spots and when each bursts).
function EarthEpic.row(data)
	local el = Common.element(data.spell)
	local spots: { Vector3 } = data.spots or {}
	local times: { number } = data.times or {}
	local dir: Vector3 = data.dir or Vector3.zAxis
	local reach: number = data.reach or 3
	if #spots == 0 then
		return
	end
	local budget = Kit.budget.new(spots[1], Kit.isMine(data.caster))
	for i, spot in ipairs(spots) do
		task.delay(times[i] or 0, function()
			local g = look(spot + Vector3.new(0, 1, 0), Vector3.yAxis)
			EarthEpic.spikes(g.position, g.normal, dir, if i == #spots then 4 else 3, reach / 2.6, el, budget, 1.1)
			Earth.debris(g.position, g.normal, 2, { look = g, budget = budget })
			Earth.struck(g.position, reach, data.caster, el)
		end)
	end
end

function EarthEpic.shotMaker(el, size: number?)
	local r = size or 0.5
	return function(from: Vector3, dir: Vector3, _i: number, budget)
		local mat, col = Earth.rockLook(nil)
		local core = Common.part({
			Size = Vector3.one * r * 1.6,
			CFrame = CFrame.lookAt(from, from + dir),
			Color = col,
			Material = mat,
		})
		core.CastShadow = true
		local grit = Common.emitter(
			core,
			Earth.dustProps({
				Rate = if budget.lod >= 0.5 then 16 else 6,
				Size = Common.nseq({ { 0, r * 1.2 }, { 1, r * 3 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Lifetime = NumberRange.new(0.3, 0.5),
			})
		)
		local spin = Vector3.new(math.random() * 9, math.random() * 9, math.random() * 9)
		local rot = CFrame.identity
		local shot = {}
		function shot.place(_self, pos: Vector3, _d: Vector3, dt: number)
			rot *= CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
			core.CFrame = CFrame.new(pos) * rot
		end
		function shot.stop(_self, pos: Vector3, normal: Vector3, body, outcome, b)
			grit.Enabled = false
			core.Transparency = 1
			Common.cleanup(core, 0.6)
			if outcome == "fizzle" then
				return
			end
			Kit.starFlash(pos, el.Primary, 2.5, 2, { pop = false })
			Earth.debris(
				pos,
				normal,
				2,
				{ budget = b, size = { 0.3, 0.6 }, up = { 8, 14 }, speed = { 4, 8 }, rest = 0.4 }
			)
			if body then
				Kit.hitOverlay(body, el.Secondary)
			end
		end
		return shot
	end
end

function EarthEpic.onBody(model: Instance?, time: number, _el, size: number?): () -> ()
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return function() end
	end
	local s = size or 1
	local att = Instance.new("Attachment")
	att.Parent = root
	local fx = {
		Common.emitter(
			att,
			Earth.dustProps({
				Rate = 20 * s,
				Speed = NumberRange.new(0.5, 2),
				Size = Common.nseq({ { 0, 1.2 * s }, { 1, 3 * s } }),
				Lifetime = NumberRange.new(0.5, 0.9),
			})
		),
		Common.emitter(att, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(Earth.SOIL, Earth.ROCK),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.3 * s }, { 1, 0.2 * s } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -50, 0),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 18 * s,
		}),
	}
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

function EarthEpic.flash(victims: any, el)
	if type(victims) ~= "table" then
		return
	end
	for _, v in ipairs(victims) do
		if typeof(v) == "Instance" and v:IsA("Model") then
			Kit.hitOverlay(v, el.Secondary, 0.45)
		end
	end
end

function EarthEpic.hit(point: Vector3, el, data)
	Kit.hitOverlay(data and data.victim, el.Secondary, 0.45)
	Kit.starFlash(point, el.Primary, 3, 2, { pop = false })
end

return EarthEpic
